locals {
  cloud_addons_enabled = var.enable_ccm || var.enable_csi || var.enable_cluster_autoscaler

  # Cloud credentials live only in this Secret manifest, which cloud-init writes with mode 0600.
  scaleway_secret_manifest = yamlencode({
    apiVersion = "v1"
    kind       = "Secret"
    metadata = {
      name      = "scaleway-secret"
      namespace = "kube-system"
    }
    type = "Opaque"
    stringData = merge(
      {
        SCW_ACCESS_KEY         = var.scw_access_key
        SCW_SECRET_KEY         = var.scw_secret_key
        SCW_DEFAULT_PROJECT_ID = var.project_id
        SCW_DEFAULT_REGION     = var.region
        SCW_DEFAULT_ZONE       = var.zone
      },
      var.enable_cluster_autoscaler ? {
        SCW_SECRET_KEY = var.scw_secret_key
        SCW_REGION     = var.region
        CLUSTER_ID     = var.scw_kapsule_cluster_id
      } : {}
    )
  })

  scaleway_ccm_docs = [
    {
      apiVersion = "v1"
      kind       = "ServiceAccount"
      metadata = {
        name      = "cloud-controller-manager"
        namespace = "kube-system"
      }
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "ClusterRole"
      metadata = {
        name = "system:cloud-controller-manager"
      }
      rules = [
        { apiGroups = ["coordination.k8s.io"], resources = ["leases"], verbs = ["get", "create", "update"] },
        { apiGroups = [""], resources = ["events"], verbs = ["create", "patch", "update"] },
        { apiGroups = [""], resources = ["nodes"], verbs = ["*"] },
        { apiGroups = [""], resources = ["nodes/status"], verbs = ["patch"] },
        { apiGroups = [""], resources = ["services"], verbs = ["list", "patch", "update", "watch"] },
        { apiGroups = [""], resources = ["services/status"], verbs = ["list", "patch", "update", "watch"] },
        { apiGroups = [""], resources = ["serviceaccounts"], verbs = ["create"] },
        { apiGroups = [""], resources = ["persistentvolumes"], verbs = ["get", "list", "update", "watch"] },
        { apiGroups = [""], resources = ["endpoints"], verbs = ["create", "get", "list", "watch", "update"] },
      ]
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "ClusterRoleBinding"
      metadata = {
        name = "system:cloud-controller-manager"
      }
      roleRef = {
        apiGroup = "rbac.authorization.k8s.io"
        kind     = "ClusterRole"
        name     = "system:cloud-controller-manager"
      }
      subjects = [
        { kind = "ServiceAccount", name = "cloud-controller-manager", namespace = "kube-system" },
      ]
    },
    {
      apiVersion = "apps/v1"
      kind       = "Deployment"
      metadata = {
        name      = "scaleway-cloud-controller-manager"
        namespace = "kube-system"
      }
      spec = {
        replicas = 1
        selector = {
          matchLabels = { app = "scaleway-cloud-controller-manager" }
        }
        template = {
          metadata = {
            labels = { app = "scaleway-cloud-controller-manager" }
          }
          spec = {
            serviceAccountName = "cloud-controller-manager"
            hostNetwork        = true
            dnsPolicy          = "Default"
            priorityClassName  = "system-cluster-critical"
            tolerations = [
              { key = "node.cloudprovider.kubernetes.io/uninitialized", value = "true", effect = "NoSchedule" },
              { key = "CriticalAddonsOnly", operator = "Exists" },
              { key = "node-role.kubernetes.io/control-plane", operator = "Exists", effect = "NoSchedule" },
            ]
            containers = [
              {
                name  = "scaleway-cloud-controller-manager"
                image = "docker.io/scaleway/scaleway-cloud-controller-manager:v0.34.0"
                args = [
                  "--cloud-provider=scaleway",
                  "--leader-elect=true",
                  "--allow-untagged-cloud",
                ]
                envFrom = [
                  { secretRef = { name = "scaleway-secret" } },
                ]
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

  scaleway_ccm_manifest = join("---\n", [for doc in local.scaleway_ccm_docs : yamlencode(doc)])
}

locals {
  scaleway_csi_docs = [
    {
      apiVersion = "storage.k8s.io/v1"
      kind       = "CSIDriver"
      metadata = {
        name = "csi.scaleway.com"
      }
      spec = {
        attachRequired = true
        podInfoOnMount = true
      }
    },
    {
      apiVersion = "storage.k8s.io/v1"
      kind       = "StorageClass"
      metadata = {
        name = "scw-bssd"
      }
      provisioner          = "csi.scaleway.com"
      reclaimPolicy        = "Delete"
      volumeBindingMode    = "WaitForFirstConsumer"
      allowVolumeExpansion = true
    },
    {
      apiVersion = "v1"
      kind       = "ServiceAccount"
      metadata = {
        name      = "scaleway-csi"
        namespace = "kube-system"
      }
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "ClusterRole"
      metadata = {
        name = "scaleway-csi-controller"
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
        { apiGroups = ["coordination.k8s.io"], resources = ["leases"], verbs = ["get", "list", "watch", "create", "update", "patch", "delete"] },
      ]
    },
    {
      apiVersion = "rbac.authorization.k8s.io/v1"
      kind       = "ClusterRoleBinding"
      metadata = {
        name = "scaleway-csi-controller"
      }
      roleRef = {
        apiGroup = "rbac.authorization.k8s.io"
        kind     = "ClusterRole"
        name     = "scaleway-csi-controller"
      }
      subjects = [
        { kind = "ServiceAccount", name = "scaleway-csi", namespace = "kube-system" },
      ]
    },
    {
      apiVersion = "apps/v1"
      kind       = "Deployment"
      metadata = {
        name      = "scaleway-csi-controller"
        namespace = "kube-system"
        labels    = { app = "scaleway-csi-controller" }
      }
      spec = {
        replicas = 1
        selector = {
          matchLabels = { app = "scaleway-csi-controller" }
        }
        template = {
          metadata = {
            labels = { app = "scaleway-csi-controller" }
          }
          spec = {
            serviceAccountName = "scaleway-csi"
            priorityClassName  = "system-cluster-critical"
            containers = [
              {
                name  = "scaleway-csi-plugin"
                image = "docker.io/scaleway/scaleway-csi:v0.3.4"
                args  = ["--endpoint=$(CSI_ENDPOINT)", "--mode=controller", "--v=4"]
                env = [
                  { name = "CSI_ENDPOINT", value = "unix:///var/lib/csi/sockets/pluginproxy/csi.sock" },
                ]
                envFrom = [
                  { secretRef = { name = "scaleway-secret" } },
                ]
                volumeMounts = [
                  { name = "socket-dir", mountPath = "/var/lib/csi/sockets/pluginproxy/" },
                ]
              },
              {
                name  = "csi-provisioner"
                image = "registry.k8s.io/sig-storage/csi-provisioner:v5.3.0"
                args  = ["--csi-address=$(CSI_ADDRESS)", "--leader-election", "--feature-gates=Topology=true", "--default-fstype=ext4"]
                env = [
                  { name = "CSI_ADDRESS", value = "/var/lib/csi/sockets/pluginproxy/csi.sock" },
                ]
                volumeMounts = [
                  { name = "socket-dir", mountPath = "/var/lib/csi/sockets/pluginproxy/" },
                ]
              },
              {
                name  = "csi-attacher"
                image = "registry.k8s.io/sig-storage/csi-attacher:v4.9.0"
                args  = ["--csi-address=$(CSI_ADDRESS)", "--leader-election"]
                env = [
                  { name = "CSI_ADDRESS", value = "/var/lib/csi/sockets/pluginproxy/csi.sock" },
                ]
                volumeMounts = [
                  { name = "socket-dir", mountPath = "/var/lib/csi/sockets/pluginproxy/" },
                ]
              },
              {
                name  = "csi-resizer"
                image = "registry.k8s.io/sig-storage/csi-resizer:v1.14.0"
                args  = ["--csi-address=$(CSI_ADDRESS)", "--leader-election"]
                env = [
                  { name = "CSI_ADDRESS", value = "/var/lib/csi/sockets/pluginproxy/csi.sock" },
                ]
                volumeMounts = [
                  { name = "socket-dir", mountPath = "/var/lib/csi/sockets/pluginproxy/" },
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
        name      = "scaleway-csi-node"
        namespace = "kube-system"
        labels    = { app = "scaleway-csi-node" }
      }
      spec = {
        selector = {
          matchLabels = { app = "scaleway-csi-node" }
        }
        template = {
          metadata = {
            labels = { app = "scaleway-csi-node" }
          }
          spec = {
            priorityClassName = "system-node-critical"
            tolerations = [
              { operator = "Exists" },
            ]
            containers = [
              {
                name  = "scaleway-csi-plugin"
                image = "docker.io/scaleway/scaleway-csi:v0.3.4"
                args  = ["--endpoint=$(CSI_ENDPOINT)", "--mode=node", "--v=4"]
                env = [
                  { name = "CSI_ENDPOINT", value = "unix:///csi/csi.sock" },
                ]
                securityContext = {
                  privileged = true
                }
                volumeMounts = [
                  { name = "plugin-dir", mountPath = "/csi" },
                  { name = "kubelet-dir", mountPath = "/var/lib/kubelet", mountPropagation = "Bidirectional" },
                  { name = "device-dir", mountPath = "/dev" },
                ]
              },
              {
                name  = "csi-node-driver-registrar"
                image = "registry.k8s.io/sig-storage/csi-node-driver-registrar:v2.14.0"
                args  = ["--csi-address=$(CSI_ADDRESS)", "--kubelet-registration-path=$(KUBELET_REGISTRATION_PATH)"]
                env = [
                  { name = "CSI_ADDRESS", value = "/csi/csi.sock" },
                  { name = "KUBELET_REGISTRATION_PATH", value = "/var/lib/kubelet/plugins/csi.scaleway.com/csi.sock" },
                ]
                volumeMounts = [
                  { name = "plugin-dir", mountPath = "/csi/" },
                  { name = "registration-dir", mountPath = "/registration/" },
                ]
              },
            ]
            volumes = [
              { name = "registration-dir", hostPath = { path = "/var/lib/kubelet/plugins_registry/", type = "DirectoryOrCreate" } },
              { name = "plugin-dir", hostPath = { path = "/var/lib/kubelet/plugins/csi.scaleway.com", type = "DirectoryOrCreate" } },
              { name = "kubelet-dir", hostPath = { path = "/var/lib/kubelet", type = "Directory" } },
              { name = "device-dir", hostPath = { path = "/dev" } },
            ]
          }
        }
      }
    },
  ]

  scaleway_csi_manifest = join("---\n", [for doc in local.scaleway_csi_docs : yamlencode(doc)])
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

}

locals {
  scaleway_autoscaler_docs = concat(local.cluster_autoscaler_rbac_docs, [
    {
      apiVersion = "apps/v1"
      kind       = "Deployment"
      metadata = {
        name      = "cluster-autoscaler"
        namespace = "kube-system"
        labels    = { app = "cluster-autoscaler" }
        annotations = {
          "tachyk.dev/worker-min-count" = tostring(var.worker_min_count)
          "tachyk.dev/worker-max-count" = tostring(var.worker_max_count)
        }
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
                  "--cloud-provider=scaleway",
                  "--stderrthreshold=info",
                  "--scale-down-enabled=true",
                ]
                env = [
                  {
                    name = "CLUSTER_ID"
                    valueFrom = {
                      secretKeyRef = { name = "scaleway-secret", key = "CLUSTER_ID" }
                    }
                  },
                  {
                    name = "SCW_SECRET_KEY"
                    valueFrom = {
                      secretKeyRef = { name = "scaleway-secret", key = "SCW_SECRET_KEY" }
                    }
                  },
                  {
                    name = "SCW_REGION"
                    valueFrom = {
                      secretKeyRef = { name = "scaleway-secret", key = "SCW_REGION" }
                    }
                  },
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

  scaleway_autoscaler_manifest = join("---\n", [for doc in local.scaleway_autoscaler_docs : yamlencode(doc)])

  addon_manifests = merge(
    local.cloud_addons_enabled ? {
      "10-scaleway-secret.yaml" = local.scaleway_secret_manifest
    } : {},
    var.enable_ccm ? {
      "20-scaleway-ccm.yaml" = local.scaleway_ccm_manifest
    } : {},
    var.enable_csi ? {
      "30-scaleway-csi.yaml" = local.scaleway_csi_manifest
    } : {},
    var.enable_cluster_autoscaler ? {
      "40-scaleway-autoscaler.yaml" = local.scaleway_autoscaler_manifest
    } : {},
  )
}
