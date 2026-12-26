locals {
  cloud_addons_enabled = var.enable_ccm || var.enable_csi || var.enable_cluster_autoscaler

  hcloud_network_name = var.hcloud_network_name != "" ? var.hcloud_network_name : hcloud_network.this.name

  # Cloud credentials live only in this Secret manifest, which cloud-init writes with mode 0600.
  hcloud_secret_manifest = yamlencode({
    apiVersion = "v1"
    kind       = "Secret"
    metadata = {
      name      = "hcloud"
      namespace = "kube-system"
    }
    type = "Opaque"
    stringData = merge(
      {
        token   = var.hcloud_token
        network = local.hcloud_network_name
      },
      var.enable_cluster_autoscaler ? {
        cloudInit = base64encode(module.bootstrap.worker_user_data)
      } : {}
    )
  })
}

locals {
  hcloud_ccm_docs = [
    {
      apiVersion = "v1"
      kind       = "ServiceAccount"
      metadata = {
        name      = "hcloud-cloud-controller-manager"
        namespace = "kube-system"
      }
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "ClusterRole"
      metadata = {
        name = "system:hcloud-cloud-controller-manager"
      }
      rules = [
        { apiGroups = [""], resources = ["events"], verbs = ["create", "patch", "update"] },
        { apiGroups = [""], resources = ["nodes"], verbs = ["*"] },
        { apiGroups = [""], resources = ["nodes/status"], verbs = ["patch"] },
        { apiGroups = [""], resources = ["services"], verbs = ["list", "watch"] },
        { apiGroups = [""], resources = ["services/status"], verbs = ["patch", "update"] },
        { apiGroups = [""], resources = ["serviceaccounts"], verbs = ["create"] },
        { apiGroups = ["coordination.k8s.io"], resources = ["leases"], verbs = ["create", "get", "list", "watch", "update"] },
      ]
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "ClusterRoleBinding"
      metadata = {
        name = "system:hcloud-cloud-controller-manager"
      }
      roleRef = {
        apiGroup = "rbac.authorization.k8s.io"
        kind     = "ClusterRole"
        name     = "system:hcloud-cloud-controller-manager"
      }
      subjects = [
        { kind = "ServiceAccount", name = "hcloud-cloud-controller-manager", namespace = "kube-system" },
      ]
    },
    {
      apiVersion = "apps/v1"
      kind       = "Deployment"
      metadata = {
        name      = "hcloud-cloud-controller-manager"
        namespace = "kube-system"
      }
      spec = {
        replicas = 1
        selector = {
          matchLabels = { app = "hcloud-cloud-controller-manager" }
        }
        template = {
          metadata = {
            labels = { app = "hcloud-cloud-controller-manager" }
          }
          spec = {
            serviceAccountName = "hcloud-cloud-controller-manager"
            hostNetwork        = true
            dnsPolicy          = "Default"
            priorityClassName  = "system-cluster-critical"
            securityContext = {
              runAsNonRoot = true
              runAsUser    = 65532
              runAsGroup   = 65532
              seccompProfile = {
                type = "RuntimeDefault"
              }
            }
            tolerations = [
              { key = "node.cloudprovider.kubernetes.io/uninitialized", value = "true", effect = "NoSchedule" },
              { key = "CriticalAddonsOnly", operator = "Exists" },
              { key = "node-role.kubernetes.io/control-plane", operator = "Exists", effect = "NoSchedule" },
              { key = "node.kubernetes.io/not-ready", effect = "NoExecute" },
            ]
            containers = [
              {
                name  = "hcloud-cloud-controller-manager"
                image = "docker.io/hetznercloud/hcloud-cloud-controller-manager:v1.21.0"
                args = [
                  "--cloud-provider=hcloud",
                  "--allow-untagged-cloud",
                  "--allocate-node-cidrs=true",
                  "--cluster-cidr=${var.cluster_cidr}",
                  "--leader-elect=false",
                ]
                env = [
                  {
                    name = "HCLOUD_TOKEN"
                    valueFrom = {
                      secretKeyRef = { name = "hcloud", key = "token" }
                    }
                  },
                  {
                    name = "HCLOUD_NETWORK"
                    valueFrom = {
                      secretKeyRef = { name = "hcloud", key = "network" }
                    }
                  },
                  {
                    name  = "HCLOUD_LOAD_BALANCERS_LOCATION"
                    value = var.location
                  },
                  {
                    name  = "HCLOUD_LOAD_BALANCERS_USE_PRIVATE_IP"
                    value = "true"
                  },
                ]
                securityContext = {
                  allowPrivilegeEscalation = false
                  readOnlyRootFilesystem   = true
                  capabilities = {
                    drop = ["ALL"]
                  }
                }
                resources = {
                  requests = { cpu = "100m", memory = "50Mi" }
                }
              },
            ]
          }
        }
      }
    },
  ]

  hcloud_ccm_manifest = join("---\n", [for doc in local.hcloud_ccm_docs : yamlencode(doc)])
}

locals {
  hcloud_csi_docs = [
    {
      apiVersion = "storage.k8s.io/v1"
      kind       = "CSIDriver"
      metadata = {
        name = "csi.hetzner.cloud"
      }
      spec = {
        attachRequired       = true
        podInfoOnMount       = true
        fsGroupPolicy        = "File"
        volumeLifecycleModes = ["Persistent"]
      }
    },
    {
      apiVersion = "storage.k8s.io/v1"
      kind       = "StorageClass"
      metadata = {
        name = "hcloud-volumes"
      }
      provisioner          = "csi.hetzner.cloud"
      reclaimPolicy        = "Delete"
      volumeBindingMode    = "WaitForFirstConsumer"
      allowVolumeExpansion = true
    },
    {
      apiVersion = "v1"
      kind       = "ServiceAccount"
      metadata = {
        name      = "hcloud-csi-controller"
        namespace = "kube-system"
      }
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "ClusterRole"
      metadata = {
        name = "hcloud-csi-controller"
      }
      rules = [
        { apiGroups = [""], resources = ["persistentvolumes"], verbs = ["get", "list", "watch", "create", "delete", "update", "patch"] },
        { apiGroups = [""], resources = ["persistentvolumeclaims"], verbs = ["get", "list", "watch", "update", "patch"] },
        { apiGroups = [""], resources = ["persistentvolumeclaims/status"], verbs = ["update", "patch"] },
        { apiGroups = [""], resources = ["nodes"], verbs = ["get", "list", "watch"] },
        { apiGroups = [""], resources = ["pods"], verbs = ["get", "list", "watch"] },
        { apiGroups = [""], resources = ["events"], verbs = ["get", "list", "watch", "create", "update", "patch"] },
        { apiGroups = ["storage.k8s.io"], resources = ["storageclasses"], verbs = ["get", "list", "watch"] },
        { apiGroups = ["storage.k8s.io"], resources = ["csinodes"], verbs = ["get", "list", "watch"] },
        { apiGroups = ["storage.k8s.io"], resources = ["volumeattachments"], verbs = ["get", "list", "watch", "update", "patch"] },
        { apiGroups = ["storage.k8s.io"], resources = ["volumeattachments/status"], verbs = ["patch"] },
      ]
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "ClusterRoleBinding"
      metadata = {
        name = "hcloud-csi-controller"
      }
      roleRef = {
        apiGroup = "rbac.authorization.k8s.io"
        kind     = "ClusterRole"
        name     = "hcloud-csi-controller"
      }
      subjects = [
        { kind = "ServiceAccount", name = "hcloud-csi-controller", namespace = "kube-system" },
      ]
    },
    {
      apiVersion = "apps/v1"
      kind       = "Deployment"
      metadata = {
        name      = "hcloud-csi-controller"
        namespace = "kube-system"
        labels    = { app = "hcloud-csi-controller" }
      }
      spec = {
        replicas = 1
        selector = {
          matchLabels = { app = "hcloud-csi-controller" }
        }
        template = {
          metadata = {
            labels = { app = "hcloud-csi-controller" }
          }
          spec = {
            serviceAccountName = "hcloud-csi-controller"
            priorityClassName  = "system-cluster-critical"
            containers = [
              {
                name    = "hcloud-csi-driver"
                image   = "docker.io/hetznercloud/hcloud-csi-driver:v2.11.0"
                command = ["/bin/hcloud-csi-driver-controller"]
                env = [
                  { name = "CSI_ENDPOINT", value = "unix:///run/csi/socket" },
                  {
                    name = "HCLOUD_TOKEN"
                    valueFrom = {
                      secretKeyRef = { name = "hcloud", key = "token" }
                    }
                  },
                ]
                volumeMounts = [
                  { name = "socket-dir", mountPath = "/run/csi" },
                ]
              },
              {
                name  = "csi-attacher"
                image = "registry.k8s.io/sig-storage/csi-attacher:v4.6.1"
                args  = ["--csi-address=/run/csi/socket", "--default-fstype=ext4", "--timeout=60s"]
                volumeMounts = [
                  { name = "socket-dir", mountPath = "/run/csi" },
                ]
              },
              {
                name  = "csi-provisioner"
                image = "registry.k8s.io/sig-storage/csi-provisioner:v4.0.1"
                args  = ["--csi-address=/run/csi/socket", "--feature-gates=Topology=true", "--default-fstype=ext4", "--strict-topology"]
                volumeMounts = [
                  { name = "socket-dir", mountPath = "/run/csi" },
                ]
              },
              {
                name  = "csi-resizer"
                image = "registry.k8s.io/sig-storage/csi-resizer:v1.11.1"
                args  = ["--csi-address=/run/csi/socket"]
                volumeMounts = [
                  { name = "socket-dir", mountPath = "/run/csi" },
                ]
              },
            ]
            volumes = [
              { name = "socket-dir", emptyDir = {} },
            ]
          }
        }
      }
    },
    {
      apiVersion = "apps/v1"
      kind       = "DaemonSet"
      metadata = {
        name      = "hcloud-csi-node"
        namespace = "kube-system"
        labels    = { app = "hcloud-csi-node" }
      }
      spec = {
        selector = {
          matchLabels = { app = "hcloud-csi-node" }
        }
        template = {
          metadata = {
            labels = { app = "hcloud-csi-node" }
          }
          spec = {
            priorityClassName = "system-node-critical"
            tolerations = [
              { operator = "Exists" },
            ]
            containers = [
              {
                name  = "csi-node-driver-registrar"
                image = "registry.k8s.io/sig-storage/csi-node-driver-registrar:v2.10.1"
                args  = ["--csi-address=/csi/socket", "--kubelet-registration-path=/var/lib/kubelet/plugins/csi.hetzner.cloud/socket"]
                volumeMounts = [
                  { name = "plugin-dir", mountPath = "/csi" },
                  { name = "registration-dir", mountPath = "/registration" },
                ]
              },
              {
                name    = "hcloud-csi-driver"
                image   = "docker.io/hetznercloud/hcloud-csi-driver:v2.11.0"
                command = ["/bin/hcloud-csi-driver-node"]
                env = [
                  { name = "CSI_ENDPOINT", value = "unix:///csi/socket" },
                ]
                securityContext = {
                  privileged = true
                }
                volumeMounts = [
                  { name = "kubelet-dir", mountPath = "/var/lib/kubelet", mountPropagation = "Bidirectional" },
                  { name = "plugin-dir", mountPath = "/csi" },
                  { name = "device-dir", mountPath = "/dev" },
                ]
              },
            ]
            volumes = [
              { name = "kubelet-dir", hostPath = { path = "/var/lib/kubelet", type = "Directory" } },
              { name = "plugin-dir", hostPath = { path = "/var/lib/kubelet/plugins/csi.hetzner.cloud/", type = "DirectoryOrCreate" } },
              { name = "registration-dir", hostPath = { path = "/var/lib/kubelet/plugins_registry/", type = "Directory" } },
              { name = "device-dir", hostPath = { path = "/dev", type = "Directory" } },
            ]
          }
        }
      }
    },
  ]

  hcloud_csi_manifest = join("---\n", [for doc in local.hcloud_csi_docs : yamlencode(doc)])
}

locals {
  cluster_autoscaler_rbac_docs = [
    {
      apiVersion = "v1"
      kind       = "ServiceAccount"
      metadata = {
        name      = "cluster-autoscaler"
        namespace = "kube-system"
      }
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "ClusterRole"
      metadata = {
        name = "cluster-autoscaler"
      }
      rules = [
        { apiGroups = [""], resources = ["events", "endpoints"], verbs = ["create", "patch"] },
        { apiGroups = [""], resources = ["pods/eviction"], verbs = ["create"] },
        { apiGroups = [""], resources = ["pods/status"], verbs = ["update"] },
        { apiGroups = [""], resources = ["endpoints"], resourceNames = ["cluster-autoscaler"], verbs = ["get", "update"] },
        { apiGroups = [""], resources = ["nodes"], verbs = ["watch", "list", "get", "update"] },
        { apiGroups = [""], resources = ["namespaces", "pods", "services", "replicationcontrollers", "persistentvolumeclaims", "persistentvolumes"], verbs = ["watch", "list", "get"] },
        { apiGroups = ["apps"], resources = ["statefulsets", "replicasets", "daemonsets"], verbs = ["watch", "list", "get"] },
        { apiGroups = ["policy"], resources = ["poddisruptionbudgets"], verbs = ["watch", "list"] },
        { apiGroups = ["storage.k8s.io"], resources = ["storageclasses", "csinodes", "csistoragecapacities", "csidrivers"], verbs = ["watch", "list", "get"] },
        { apiGroups = ["batch"], resources = ["jobs"], verbs = ["get", "list", "watch", "patch"] },
        { apiGroups = ["coordination.k8s.io"], resources = ["leases"], verbs = ["create"] },
        { apiGroups = ["coordination.k8s.io"], resources = ["leases"], resourceNames = ["cluster-autoscaler"], verbs = ["get", "update"] },
      ]
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "ClusterRoleBinding"
      metadata = {
        name = "cluster-autoscaler"
      }
      roleRef = {
        apiGroup = "rbac.authorization.k8s.io"
        kind     = "ClusterRole"
        name     = "cluster-autoscaler"
      }
      subjects = [
        { kind = "ServiceAccount", name = "cluster-autoscaler", namespace = "kube-system" },
      ]
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "Role"
      metadata = {
        name      = "cluster-autoscaler"
        namespace = "kube-system"
      }
      rules = [
        { apiGroups = [""], resources = ["configmaps"], verbs = ["create", "list", "watch"] },
        { apiGroups = [""], resources = ["configmaps"], resourceNames = ["cluster-autoscaler-status", "cluster-autoscaler-priority-expander"], verbs = ["delete", "get", "update", "watch"] },
      ]
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "RoleBinding"
      metadata = {
        name      = "cluster-autoscaler"
        namespace = "kube-system"
      }
      roleRef = {
        apiGroup = "rbac.authorization.k8s.io"
        kind     = "Role"
        name     = "cluster-autoscaler"
      }
      subjects = [
        { kind = "ServiceAccount", name = "cluster-autoscaler", namespace = "kube-system" },
      ]
    },
  ]

  hcloud_autoscaler_docs = concat(local.cluster_autoscaler_rbac_docs, [
    {
      apiVersion = "apps/v1"
      kind       = "Deployment"
      metadata = {
        name      = "cluster-autoscaler"
        namespace = "kube-system"
        labels    = { app = "cluster-autoscaler" }
      }
      spec = {
        replicas = 1
        selector = {
          matchLabels = { app = "cluster-autoscaler" }
        }
        template = {
          metadata = {
            labels = { app = "cluster-autoscaler" }
          }
          spec = {
            serviceAccountName = "cluster-autoscaler"
            priorityClassName  = "system-cluster-critical"
            tolerations = [
              { key = "node-role.kubernetes.io/control-plane", operator = "Exists", effect = "NoSchedule" },
            ]
            containers = [
              {
                name    = "cluster-autoscaler"
                image   = "registry.k8s.io/autoscaling/cluster-autoscaler:v1.31.0"
                command = ["./cluster-autoscaler"]
                args = [
                  "--cloud-provider=hetzner",
                  "--stderrthreshold=info",
                  "--nodes=${var.worker_min_count}:${var.worker_max_count}:${var.worker_server_type}:${var.location}:workers",
                ]
                env = [
                  {
                    name = "HCLOUD_TOKEN"
                    valueFrom = {
                      secretKeyRef = { name = "hcloud", key = "token" }
                    }
                  },
                  {
                    name = "HCLOUD_CLOUD_INIT"
                    valueFrom = {
                      secretKeyRef = { name = "hcloud", key = "cloudInit" }
                    }
                  },
                  {
                    name = "HCLOUD_NETWORK"
                    valueFrom = {
                      secretKeyRef = { name = "hcloud", key = "network" }
                    }
                  },
                  { name = "HCLOUD_IMAGE", value = var.image },
                  { name = "HCLOUD_SSH_KEY", value = hcloud_ssh_key.this.name },
                  { name = "HCLOUD_FIREWALL", value = hcloud_firewall.this.name },
                ]
                resources = {
                  requests = { cpu = "100m", memory = "300Mi" }
                }
              },
            ]
          }
        }
      }
    },
  ])

  hcloud_autoscaler_manifest = join("---\n", [for doc in local.hcloud_autoscaler_docs : yamlencode(doc)])

  addon_manifests = merge(
    local.cloud_addons_enabled ? {
      "10-hcloud-secret.yaml" = local.hcloud_secret_manifest
    } : {},
    var.enable_ccm ? {
      "20-hcloud-ccm.yaml" = local.hcloud_ccm_manifest
    } : {},
    var.enable_csi ? {
      "30-hcloud-csi.yaml" = local.hcloud_csi_manifest
    } : {},
    var.enable_cluster_autoscaler ? {
      "40-hcloud-autoscaler.yaml" = local.hcloud_autoscaler_manifest
    } : {},
  )
}
