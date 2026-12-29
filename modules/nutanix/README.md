# tachyk on Nutanix AHV

Provisions a high-availability `tachyk` cluster on Nutanix AHV using the `nutanix/nutanix` provider.

## Resources Created

- Private network / VPC and subnet (or attached to an existing network where applicable)
- Security group / firewall rules for Kubernetes API (`:6443`), native RPC (`:7443`), Raft (`:7501`), VXLAN (`:4789/udp`), NodePort (`:30000-32767`), and optional SSH (`:22`)
- Control-plane instances running `tachyk serve` (Raft HA + mTLS)
- Worker instances running `tachyk agent` and `tachyk net`
- Layer 4 TCP Load Balancer forwarding `:6443` to control-plane nodes

## Usage

```hcl
module "tachyk_nutanix" {
  source = "tachyk/tachyk/null//modules/nutanix"

  cluster_name        = "tachyk-ahv"
  cluster_uuid        = "00000000-0000-0000-0000-000000000000"
  subnet_uuid         = "11111111-1111-1111-1111-111111111111"
  image_uuid          = "22222222-2222-2222-2222-222222222222"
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

## Remediation Safety Brake

The safety brake pauses **all** automatic remediation stages (cordon, drain, self-heal, and replacement) while the cluster view is unreliable. Recovery handling (uncordoning nodes that became healthy again) is never blocked. Set the threshold with `remediation_max_unhealthy` and an optional probe with `remediation_probe_target`. See [Remediation Safety Brake](../../README.md#remediation-safety-brake).
