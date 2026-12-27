# tachyk Cloud-Init Worker Join Module

Generates cloud-init user-data (`#cloud-config`) to bootstrap a completely blank Linux VM (for example in an Auto Scaling Group, Hetzner Cloud-Init, Scaleway, or bare-metal provisioning) and join it automatically via `tachyk join --url ... --token ...`.

## Usage

```hcl
module "worker_join" {
  source = "github.com/tachyk/terraform-null-tachyk//modules/cloud-init-worker-join"

  control_plane_url = "10.0.1.10:7443"
  join_token        = var.join_token
  overlay_mode      = "vxlan"
  enable_sockmap    = true
}
```
