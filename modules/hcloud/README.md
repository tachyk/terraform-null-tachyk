# tachyk on Hetzner Cloud

Provisions a high-availability `tachyk` cluster on Hetzner Cloud using the `hetznercloud/hcloud` provider.

## Resources Created

- Private network / VPC and subnet (or attached to an existing network where applicable)
- Security group / firewall rules for Kubernetes API (`:6443`), native RPC (`:7443`), Raft (`:7501`), VXLAN (`:4789/udp`), NodePort (`:30000-32767`), and optional SSH (`:22`)
- Control-plane instances running `tachyk serve` (Raft HA + mTLS)
- Worker instances running `tachyk agent` and `tachyk net`
- Layer 4 TCP Load Balancer forwarding `:6443` to control-plane nodes

## Usage

```hcl
module "tachyk_hcloud" {
  source = "tachyk/tachyk/null//modules/hcloud"

  cluster_name        = "tachyk-hcloud"
  location            = "fsn1"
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

All cloud add-ons are disabled by default. A default cluster gets no extra pods and needs no Hetzner API token inside the cluster.

| Variable | Default | Description |
| --- | --- | --- |
| `enable_ccm` | `false` | Deploy the Hetzner Cloud Controller Manager (`hcloud-cloud-controller-manager:v1.21.0`) for `Service` objects of `type: LoadBalancer` and node lifecycle |
| `enable_csi` | `false` | Deploy the Hetzner CSI driver (`hcloud-csi-driver:v2.11.0`) with the `hcloud-volumes` StorageClass |
| `enable_cluster_autoscaler` | `false` | Deploy the Cluster Autoscaler (`cluster-autoscaler:v1.31.0`) with `--cloud-provider=hetzner` |
| `worker_min_count` | `1` | Minimum worker count of the autoscaler node group |
| `worker_max_count` | `5` | Maximum worker count of the autoscaler node group |
| `hcloud_network_name` | `""` | Private network passed as `HCLOUD_NETWORK`; empty uses the network created by this module |
| `hcloud_token` | `""` | Hetzner Cloud API token (sensitive). Required when any add-on is enabled |

When at least one add-on is enabled, the module renders manifests into `/etc/tachyk/manifests/` on the first control-plane node:

- `10-hcloud-secret.yaml`: Secret `hcloud` in `kube-system` with `token` and `network` (plus base64 `cloudInit` for the autoscaler)
- `20-hcloud-ccm.yaml`: CCM ServiceAccount, RBAC, and Deployment
- `30-hcloud-csi.yaml`: `CSIDriver`, StorageClass `hcloud-volumes`, controller Deployment, and node DaemonSet
- `40-hcloud-autoscaler.yaml`: autoscaler RBAC and Deployment with `--nodes=<worker_min_count>:<worker_max_count>:<worker_server_type>:<location>:workers`

The Secret manifest is stored with mode `0600`. The token is never written to logs or outputs.

```hcl
module "tachyk_hcloud" {
  source = "tachyk/tachyk/null//modules/hcloud"

  cluster_name              = "tachyk-hcloud"
  ssh_public_key            = file("~/.ssh/id_ed25519.pub")
  enable_ccm                = true
  enable_csi                = true
  enable_cluster_autoscaler = true
  worker_min_count          = 1
  worker_max_count          = 5
  hcloud_token              = var.hcloud_token
}
```

## Remediation Safety Brake

The safety brake pauses **all** automatic remediation stages (cordon, drain, self-heal, and replacement) while the cluster view is unreliable. Recovery handling (uncordoning nodes that became healthy again) is never blocked. Set the threshold with `remediation_max_unhealthy` and an optional probe with `remediation_probe_target`. See [Remediation Safety Brake](../../README.md#remediation-safety-brake).
