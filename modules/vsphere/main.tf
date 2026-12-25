data "vsphere_datacenter" "this" {
  name = var.datacenter
}

data "vsphere_compute_cluster" "this" {
  name          = var.compute_cluster
  datacenter_id = data.vsphere_datacenter.this.id
}

data "vsphere_datastore" "this" {
  name          = var.datastore
  datacenter_id = data.vsphere_datacenter.this.id
}

data "vsphere_network" "this" {
  name          = var.network
  datacenter_id = data.vsphere_datacenter.this.id
}

data "vsphere_virtual_machine" "template" {
  name          = var.template_name
  datacenter_id = data.vsphere_datacenter.this.id
}

module "bootstrap" {
  source = "../.."

  cluster_name              = var.cluster_name
  tachyk_version            = var.tachyk_version
  control_plane_count       = var.control_plane_count
  control_plane_private_ips = var.control_plane_ips
  api_endpoint_host         = var.control_plane_ips[0]
  cluster_cidr              = var.cluster_cidr
  overlay_mode              = var.overlay_mode
  ssh_public_key            = var.ssh_public_key
  tls_ca_pem                = var.tls_ca_pem
  tls_server_cert_pem       = var.tls_server_cert_pem
  tls_server_key_pem        = var.tls_server_key_pem
  tls_client_cert_pem       = var.tls_client_cert_pem
  tls_client_key_pem        = var.tls_client_key_pem
}

resource "vsphere_virtual_machine" "control_plane" {
  count            = var.control_plane_count
  name             = "${var.cluster_name}-cp-${count.index + 1}"
  resource_pool_id = data.vsphere_compute_cluster.this.resource_pool_id
  datastore_id     = data.vsphere_datastore.this.id
  num_cpus         = var.control_plane_cpus
  memory           = var.control_plane_memory_mb
  guest_id         = data.vsphere_virtual_machine.template.guest_id

  network_interface {
    network_id = data.vsphere_network.this.id
  }

  disk {
    label            = "disk0"
    size             = max(40, data.vsphere_virtual_machine.template.disks[0].size)
    thin_provisioned = true
  }

  clone {
    template_uuid = data.vsphere_virtual_machine.template.id
  }

  extra_config = {
    "guestinfo.userdata"          = base64encode(module.bootstrap.control_plane_user_data[count.index])
    "guestinfo.userdata.encoding" = "base64"
  }
}

resource "vsphere_virtual_machine" "worker" {
  count            = var.worker_count
  name             = "${var.cluster_name}-worker-${count.index + 1}"
  resource_pool_id = data.vsphere_compute_cluster.this.resource_pool_id
  datastore_id     = data.vsphere_datastore.this.id
  num_cpus         = var.worker_cpus
  memory           = var.worker_memory_mb
  guest_id         = data.vsphere_virtual_machine.template.guest_id

  network_interface {
    network_id = data.vsphere_network.this.id
  }

  disk {
    label            = "disk0"
    size             = max(40, data.vsphere_virtual_machine.template.disks[0].size)
    thin_provisioned = true
  }

  clone {
    template_uuid = data.vsphere_virtual_machine.template.id
  }

  extra_config = {
    "guestinfo.userdata"          = base64encode(module.bootstrap.worker_user_data)
    "guestinfo.userdata.encoding" = "base64"
  }
}
