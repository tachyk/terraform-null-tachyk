# tachyk on Private OpenStack

Provisions a high-availability `tachyk` cluster on Private OpenStack using the `terraform-provider-openstack/openstack` provider.

## Resources Created

- Private network / VPC and subnet (or attached to an existing network where applicable)
- Security group / firewall rules for Kubernetes API (`:6443`), native RPC (`:7443`), Raft (`:7501`), VXLAN (`:4789/udp`), NodePort (`:30000-32767`), and optional SSH (`:22`)
- Control-plane instances running `tachyk serve` (Raft HA + mTLS)
- Worker instances running `tachyk agent` and `tachyk net`
- Layer 4 TCP Load Balancer forwarding `:6443` to control-plane nodes

## Usage

```hcl
module "tachyk_openstack" {
  source = "tachyk/tachyk/null//modules/openstack"

  cluster_name        = "tachyk-os"
  network_name        = "private-net"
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

## Remediation Safety Brake

The safety brake pauses **all** automatic remediation stages (cordon, drain, self-heal, and replacement) while the cluster view is unreliable. Recovery handling (uncordoning nodes that became healthy again) is never blocked. Set the threshold with `remediation_max_unhealthy` and an optional probe with `remediation_probe_target`. See [Remediation Safety Brake](../../README.md#remediation-safety-brake).
