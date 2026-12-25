module "bootstrap" {
  source = "../.."

  cluster_name        = var.cluster_name
  tachyk_version      = var.tachyk_version
  control_plane_count = var.control_plane_count
  cluster_cidr        = var.cluster_cidr
  overlay_mode        = var.overlay_mode
  ssh_public_key      = var.ssh_public_key
  tls_ca_pem          = var.tls_ca_pem
  tls_server_cert_pem = var.tls_server_cert_pem
  tls_server_key_pem  = var.tls_server_key_pem
  tls_client_cert_pem = var.tls_client_cert_pem
  tls_client_key_pem  = var.tls_client_key_pem
}

resource "nutanix_virtual_machine" "control_plane" {
  count                = var.control_plane_count
  name                 = "${var.cluster_name}-cp-${count.index + 1}"
  cluster_uuid         = var.cluster_uuid
  num_vcpus_per_socket = var.control_plane_vcpus
  num_sockets          = 1
  memory_size_mib      = var.control_plane_memory_mib

  guest_customization_cloud_init_user_data = base64encode(module.bootstrap.control_plane_user_data[count.index])

  disk_list {
    data_source_reference = {
      kind = "image"
      uuid = var.image_uuid
    }
    disk_size_mib = 40960
  }

  nic_list {
    subnet_uuid = var.subnet_uuid
  }
}

resource "nutanix_virtual_machine" "worker" {
  count                = var.worker_count
  name                 = "${var.cluster_name}-worker-${count.index + 1}"
  cluster_uuid         = var.cluster_uuid
  num_vcpus_per_socket = var.worker_vcpus
  num_sockets          = 1
  memory_size_mib      = var.worker_memory_mib

  guest_customization_cloud_init_user_data = base64encode(module.bootstrap.worker_user_data)

  disk_list {
    data_source_reference = {
      kind = "image"
      uuid = var.image_uuid
    }
    disk_size_mib = 40960
  }

  nic_list {
    subnet_uuid = var.subnet_uuid
  }
}
