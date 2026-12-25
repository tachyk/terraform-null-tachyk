module "tachyk" {
  source = "../../modules/bare-metal"

  cluster_name        = "tachyk-metal-ha"
  control_plane_hosts = ["10.0.0.11", "10.0.0.12", "10.0.0.13"]
  worker_hosts        = ["10.0.0.21", "10.0.0.22"]
  ssh_public_key      = var.ssh_public_key
  provision_via_ssh   = false
}
