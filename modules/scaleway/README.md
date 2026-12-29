# tachyk on Scaleway

Provisions a high-availability `tachyk` cluster on Scaleway using the `scaleway/scaleway` provider.

## Resources Created

- Private network / VPC and subnet (or attached to an existing network where applicable)
- Security group / firewall rules for Kubernetes API (`:6443`), native RPC (`:7443`), Raft (`:7501`), VXLAN (`:4789/udp`), NodePort (`:30000-32767`), and optional SSH (`:22`)
- Control-plane instances running `tachyk serve` (Raft HA + mTLS)
- Worker instances running `tachyk agent` and `tachyk net`
- Layer 4 TCP Load Balancer forwarding `:6443` to control-plane nodes

## Usage

```hcl
module "tachyk_scaleway" {
  source = "tachyk/tachyk/null//modules/scaleway"

  cluster_name        = "tachyk-scw"
  zone                = "fr-par-1"
  control_plane_count = 3
  worker_count        = 2
  ssh_public_key      = file("~/.ssh/id_ed25519.pub")
}
```

## Outputs

| Name | Description |
| --- | --- |
| `cluster_name` | Cluster name |
| `api_endpoint` | HTTPS Kubernetes API endpoint (`:6443`) |
| `control_plane_ips` | Public or reachable IP addresses of control-plane nodes |
| `worker_ips` | Public or reachable IP addresses of worker nodes |
| `kubeconfig_command` | Command hint to retrieve kubeconfig from the first control-plane node |

## Optional Cloud Add-ons

All cloud add-ons are disabled by default. A default cluster gets no extra pods and needs no Scaleway API keys inside the cluster.

| Variable | Default | Description |
| --- | --- | --- |
| `enable_ccm` | `false` | Deploy the Scaleway Cloud Controller Manager for `Service` objects of `type: LoadBalancer` and node lifecycle |
| `enable_csi` | `false` | Deploy the Scaleway CSI driver with the `scw-bssd` StorageClass |
| `enable_cluster_autoscaler` | `false` | Deploy the Cluster Autoscaler (`cluster-autoscaler:v1.31.0`) with `--cloud-provider=scaleway` |
| `worker_min_count` | `1` | Minimum worker count recorded on the autoscaler Deployment |
| `worker_max_count` | `5` | Maximum worker count recorded on the autoscaler Deployment |
| `scw_access_key` | `""` | Scaleway API access key (sensitive). Required when any add-on is enabled |
| `scw_secret_key` | `""` | Scaleway API secret key (sensitive). Required when any add-on is enabled |
| `project_id` | `""` | Scaleway Project ID. Required when `enable_ccm` or `enable_csi` is true |
| `scw_kapsule_cluster_id` | `""` | Kapsule cluster ID. Required when `enable_cluster_autoscaler` is true |

When at least one add-on is enabled, the module renders manifests into `/etc/tachyk/manifests/` on the first control-plane node:

- `10-scaleway-secret.yaml`: Secret `scaleway-secret` in `kube-system` with the Scaleway credentials, project, region, and zone
- `20-scaleway-ccm.yaml`: CCM ServiceAccount, RBAC, and Deployment
- `30-scaleway-csi.yaml`: `CSIDriver`, StorageClass `scw-bssd`, controller Deployment, and node DaemonSet
- `40-scaleway-autoscaler.yaml`: autoscaler RBAC and Deployment

The Secret manifest is stored with mode `0600`. API keys are never written to logs or outputs.

The upstream Cluster Autoscaler Scaleway provider scales Kapsule node pools and reads the pool limits from the Kapsule API. It does not create or delete Scaleway Instances, which is what this module provisions for workers. Enable `enable_cluster_autoscaler` only when `scw_kapsule_cluster_id` identifies a Kapsule cluster whose pools should be scaled.

```hcl
module "tachyk_scaleway" {
  source = "tachyk/tachyk/null//modules/scaleway"

  cluster_name   = "tachyk-scw"
  ssh_public_key = file("~/.ssh/id_ed25519.pub")
  enable_ccm     = true
  enable_csi     = true
  scw_access_key = var.scw_access_key
  scw_secret_key = var.scw_secret_key
  project_id     = var.project_id
}
```

## Remediation Safety Brake

The safety brake pauses **all** automatic remediation stages (cordon, drain, self-heal, and replacement) while the cluster view is unreliable. Recovery handling (uncordoning nodes that became healthy again) is never blocked. Set the threshold with `remediation_max_unhealthy` and an optional probe with `remediation_probe_target`. See [Remediation Safety Brake](../../README.md#remediation-safety-brake).
