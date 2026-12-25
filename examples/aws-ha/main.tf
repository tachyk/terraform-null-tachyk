provider "aws" {
  region = var.region
}

module "tachyk" {
  source = "../../modules/aws"

  cluster_name        = "tachyk-aws-ha"
  tachyk_version      = "0.3.0"
  control_plane_count = 3
  worker_count        = 2
  ssh_public_key      = var.ssh_public_key
}
