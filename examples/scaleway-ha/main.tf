provider "scaleway" {}

module "tachyk" {
  source = "../../modules/scaleway"

  cluster_name        = "tachyk-scw-ha"
  zone                = "fr-par-1"
  region              = "fr-par"
  control_plane_count = 3
  worker_count        = 2
  ssh_public_key      = var.ssh_public_key
}
