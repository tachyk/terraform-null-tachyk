resource "linode_nodebalancer" "api" {
  label  = "${var.cluster_name}-api-nb"
  region = var.region
  tags   = [var.cluster_name]
}

resource "linode_nodebalancer_config" "api" {
  nodebalancer_id = linode_nodebalancer.api.id
  port            = 6443
  protocol        = "tcp"
  algorithm       = "roundrobin"
  check           = "connection"
}

module "bootstrap" {
  source = "../.."

  cluster_name        = var.cluster_name
  tachyk_version      = var.tachyk_version
  control_plane_count = var.control_plane_count
  api_endpoint_host   = linode_nodebalancer.api.ipv4
  cluster_cidr        = var.cluster_cidr
  overlay_mode        = var.overlay_mode
  tls_ca_pem          = var.tls_ca_pem
  tls_server_cert_pem = var.tls_server_cert_pem
  tls_server_key_pem  = var.tls_server_key_pem
  tls_client_cert_pem = var.tls_client_cert_pem
  tls_client_key_pem  = var.tls_client_key_pem
}

resource "linode_instance" "control_plane" {
  count           = var.control_plane_count
  label           = "${var.cluster_name}-cp-${count.index + 1}"
  region          = var.region
  type            = var.control_plane_type
  image           = var.image
  private_ip      = true
  authorized_keys = [var.ssh_public_key]
  tags            = [var.cluster_name, "control-plane"]

  metadata {
    user_data = base64encode(module.bootstrap.control_plane_user_data[count.index])
  }
}

resource "linode_nodebalancer_node" "cp" {
  count           = var.control_plane_count
  nodebalancer_id = linode_nodebalancer.api.id
  config_id       = linode_nodebalancer_config.api.id
  label           = "${var.cluster_name}-cp-${count.index + 1}"
  address         = "${linode_instance.control_plane[count.index].private_ip_address}:6443"
}

resource "linode_instance" "worker" {
  count           = var.worker_count
  label           = "${var.cluster_name}-worker-${count.index + 1}"
  region          = var.region
  type            = var.worker_type
  image           = var.image
  private_ip      = true
  authorized_keys = [var.ssh_public_key]
  tags            = [var.cluster_name, "worker"]

  metadata {
    user_data = base64encode(module.bootstrap.worker_user_data)
  }
}

resource "linode_firewall" "this" {
  label           = "${var.cluster_name}-fw"
  inbound_policy  = "DROP"
  outbound_policy = "ACCEPT"
  linodes         = concat(linode_instance.control_plane[*].id, linode_instance.worker[*].id)

  inbound {
    label    = "allow-k8s-api"
    action   = "ACCEPT"
    protocol = "TCP"
    ports    = "6443"
    ipv4     = var.api_allowed_cidrs
  }

  inbound {
    label    = "allow-cluster-tcp"
    action   = "ACCEPT"
    protocol = "TCP"
    ports    = "7443,7501,30000-32767"
    ipv4     = ["192.168.128.0/17"]
  }

  inbound {
    label    = "allow-overlay-udp"
    action   = "ACCEPT"
    protocol = "UDP"
    ports    = "4789,51820"
    ipv4     = ["192.168.128.0/17"]
  }

  dynamic "inbound" {
    for_each = length(var.ssh_allowed_cidrs) > 0 ? [1] : []
    content {
      label    = "allow-ssh"
      action   = "ACCEPT"
      protocol = "TCP"
      ports    = "22"
      ipv4     = var.ssh_allowed_cidrs
    }
  }
}
