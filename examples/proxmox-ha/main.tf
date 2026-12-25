provider "proxmox" {}

module "tachyk" {
  source = "../../modules/proxmox"

  cluster_name        = "tachyk-pve-ha"
  node_name           = "pve1"
  template_vm_id      = 9000
  gateway_ip          = "192.168.10.1"
  control_plane_count = 3
  worker_count        = 2
  control_plane_ips   = ["192.168.10.21", "192.168.10.22", "192.168.10.23"]
  worker_ips          = ["192.168.10.31", "192.168.10.32"]
  ssh_public_key      = var.ssh_public_key
}
