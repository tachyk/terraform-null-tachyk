provider "hcloud" {}

module "tachyk" {
  source = "../../modules/hcloud"

  cluster_name        = "tachyk-hcloud-ha"
  location            = "fsn1"
  control_plane_count = 3
  worker_count        = 2
  ssh_public_key      = var.ssh_public_key
}
