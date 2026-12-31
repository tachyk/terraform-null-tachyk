locals {
  cp_priv_ips     = [for i in range(var.control_plane_count) : cidrhost(var.subnet_cidr, 10 + i)]
  worker_priv_ips = [for i in range(var.worker_count) : cidrhost(var.subnet_cidr, 50 + i)]
}

resource "hcloud_ssh_key" "this" {
  name       = "${var.cluster_name}-key"
  public_key = var.ssh_public_key
  labels     = var.tags
}

resource "hcloud_network" "this" {
  name     = "${var.cluster_name}-net"
  ip_range = var.network_cidr
  labels   = var.tags
}

resource "hcloud_network_subnet" "this" {
  network_id   = hcloud_network.this.id
  type         = "cloud"
  network_zone = var.network_zone
  ip_range     = var.subnet_cidr
}

resource "hcloud_placement_group" "cp" {
  name   = "${var.cluster_name}-cp-spread"
  type   = "spread"
  labels = var.tags
}

resource "hcloud_firewall" "this" {
  name   = "${var.cluster_name}-fw"
  labels = var.tags

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "6443"
    source_ips = var.api_allowed_cidrs
  }

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "7443"
    source_ips = [var.network_cidr]
  }

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "7501"
    source_ips = [var.network_cidr]
  }

  rule {
    direction  = "in"
    protocol   = "udp"
    port       = "4789"
    source_ips = [var.network_cidr]
  }

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "30000-32767"
    source_ips = [var.network_cidr]
  }

  dynamic "rule" {
    for_each = length(var.ssh_allowed_cidrs) > 0 ? [1] : []
    content {
      direction  = "in"
      protocol   = "tcp"
      port       = "22"
      source_ips = var.ssh_allowed_cidrs
    }
  }
}

resource "hcloud_load_balancer" "api" {
  name               = "${var.cluster_name}-api-lb"
  load_balancer_type = "lb11"
  location           = var.location
  labels             = var.tags
}

resource "hcloud_load_balancer_network" "api" {
  load_balancer_id = hcloud_load_balancer.api.id
  network_id       = hcloud_network.this.id
  depends_on       = [hcloud_network_subnet.this]
}

module "bootstrap" {
  source = "../.."

  cluster_name                    = var.cluster_name
  tachyk_version                  = var.tachyk_version
  control_plane_count             = var.control_plane_count
  control_plane_private_ips       = local.cp_priv_ips
  api_endpoint_host               = local.cp_priv_ips[0]
  kubeconfig_endpoint_host        = hcloud_load_balancer.api.ipv4
  cluster_cidr                    = var.cluster_cidr
  overlay_mode                    = var.overlay_mode
  addon_manifests                 = local.addon_manifests
  tls_ca_pem                      = var.tls_ca_pem
  tls_server_cert_pem             = var.tls_server_cert_pem
  tls_server_key_pem              = var.tls_server_key_pem
  tls_client_cert_pem             = var.tls_client_cert_pem
  tls_client_key_pem              = var.tls_client_key_pem
  enable_pin_cores                = var.enable_pin_cores
  enable_mlock                    = var.enable_mlock
  secret_memory                   = var.secret_memory
  enable_landlock                 = var.enable_landlock
  enable_seccomp                  = var.enable_seccomp
  enable_workload_seccomp         = var.enable_workload_seccomp
  disable_io_uring                = var.disable_io_uring
  enable_io_uring                = var.enable_io_uring
  strict_kernel                = var.strict_kernel
  apply_kernel_sysctls                = var.apply_kernel_sysctls
  host_firewall                = var.host_firewall
  host_firewall_ssh_ports                = var.host_firewall_ssh_ports
  host_firewall_node_ports                = var.host_firewall_node_ports
  host_firewall_peers                = var.host_firewall_peers
  io_uring_net                    = var.io_uring_net
  ktls                            = var.ktls
  raft_mtls                       = var.raft_mtls
  raft_mtls_client_cert           = var.raft_mtls_client_cert
  raft_mtls_client_key            = var.raft_mtls_client_key
  enable_durable_bindings         = var.enable_durable_bindings
  enable_sockmap                  = var.enable_sockmap
  enable_ebpf_lb                  = var.enable_ebpf_lb
  enable_ebpf_policy              = var.enable_ebpf_policy
  enable_xdp_nodeport             = var.enable_xdp_nodeport
  xdp_iface                       = var.xdp_iface
  proxy_bind                      = var.proxy_bind
  proxy_service                   = var.proxy_service
  dns_upstreams                   = var.dns_upstreams
  dns_cache_size                  = var.dns_cache_size
  gateway_bind                    = var.gateway_bind
  gateway_https_bind              = var.gateway_https_bind
  acme_email                      = var.acme_email
  acme_directory                  = var.acme_directory
  acme_staging                    = var.acme_staging
  acme_domains                    = var.acme_domains
  encryption_provider_config      = var.encryption_provider_config
  secrets_encryption_key_file     = var.secrets_encryption_key_file
  insecure_plaintext_secrets      = var.insecure_plaintext_secrets
  s3_backup_endpoint              = var.s3_backup_endpoint
  s3_backup_bucket                = var.s3_backup_bucket
  s3_backup_region                = var.s3_backup_region
  s3_backup_prefix                = var.s3_backup_prefix
  s3_backup_interval              = var.s3_backup_interval
  s3_backup_retention             = var.s3_backup_retention
  s3_backup_keep_last             = var.s3_backup_keep_last
  s3_backup_keep_hourly           = var.s3_backup_keep_hourly
  s3_backup_keep_daily            = var.s3_backup_keep_daily
  s3_backup_keep_weekly           = var.s3_backup_keep_weekly
  s3_backup_object_lock_days      = var.s3_backup_object_lock_days
  s3_backup_object_lock_mode      = var.s3_backup_object_lock_mode
  s3_backup_encryption_key_file   = var.s3_backup_encryption_key_file
  s3_credentials_file             = var.s3_credentials_file
  s3_backup_ca_file               = var.s3_backup_ca_file
  maintenance_window              = var.maintenance_window
  auto_upgrade                    = var.auto_upgrade
  audit_webhook_url               = var.audit_webhook_url
  audit_otlp_endpoint             = var.audit_otlp_endpoint
  audit_s3_bucket                 = var.audit_s3_bucket
  audit_s3_endpoint               = var.audit_s3_endpoint
  audit_s3_region                 = var.audit_s3_region
  audit_s3_prefix                 = var.audit_s3_prefix
  audit_policy_file               = var.audit_policy_file
  multi_tenancy_isolation         = var.multi_tenancy_isolation
  spiffe_trust_domain             = var.spiffe_trust_domain
  spiffe_svid_ttl                 = var.spiffe_svid_ttl
  enable_pod_mtls                 = var.enable_pod_mtls
  image_store                     = var.image_store
  enable_local_csi                = var.enable_local_csi
  node_problem_detector           = var.node_problem_detector
  control_plane_failure_domains   = var.control_plane_failure_domains
  worker_failure_domain           = var.worker_failure_domain
  npd_interval_secs               = var.npd_interval_secs
  npd_disk_pressure_pct           = var.npd_disk_pressure_pct
  npd_memory_pressure_pct         = var.npd_memory_pressure_pct
  npd_pid_pressure_pct            = var.npd_pid_pressure_pct
  npd_oom_burst_threshold         = var.npd_oom_burst_threshold
  auto_remediation                = var.auto_remediation
  remediation_max_unavailable     = var.remediation_max_unavailable
  remediation_cooldown            = var.remediation_cooldown
  remediation_heartbeat_timeout   = var.remediation_heartbeat_timeout
  remediation_drain_grace_secs    = var.remediation_drain_grace_secs
  remediation_provider            = var.remediation_provider
  remediation_webhook             = var.remediation_webhook
  remediation_dry_run             = var.remediation_dry_run
  remediation_max_unhealthy       = var.remediation_max_unhealthy
  remediation_probe_target        = var.remediation_probe_target
  cloud_provider                  = var.cloud_provider
  openstack_clouds_file           = var.openstack_clouds_file
  openstack_cloud                 = var.openstack_cloud
  openstack_region                = var.openstack_region
  local_storage_path              = var.local_storage_path
  registry_mirror                 = var.registry_mirror
  enable_registry_mirror          = var.enable_registry_mirror
  registry_mirror_bind            = var.registry_mirror_bind
  registry_mirror_cache_dir       = var.registry_mirror_cache_dir
  registry_mirror_max_cache_bytes = var.registry_mirror_max_cache_bytes
  registry_mirror_upstreams       = var.registry_mirror_upstreams
  registry_mirror_offline         = var.registry_mirror_offline
  enable_gpu_cdi                  = var.enable_gpu_cdi
  gpu_cdi_dir                     = var.gpu_cdi_dir
  gpu_time_slicing_replicas       = var.gpu_time_slicing_replicas
  agent_runtime                   = var.agent_runtime
  pod_mtu                         = var.pod_mtu
  overlay_mtu                     = var.overlay_mtu
  overlay_interface               = var.overlay_interface
  overlay_wg_key_file             = var.overlay_wg_key_file
  enable_wg_auto_mesh             = var.enable_wg_auto_mesh
  enable_wg_relay                 = var.enable_wg_relay
  wg_relay_addr                   = var.wg_relay_addr
  oidc_issuer_url                 = var.oidc_issuer_url
  oidc_client_id                  = var.oidc_client_id
  oidc_username_claim             = var.oidc_username_claim
  oidc_username_prefix            = var.oidc_username_prefix
  oidc_groups_claim               = var.oidc_groups_claim
  oidc_groups_prefix              = var.oidc_groups_prefix
  oidc_required_claims            = var.oidc_required_claims
  oidc_ca_file                    = var.oidc_ca_file
  extra_serve_args                = var.extra_serve_args
  extra_agent_args                = var.extra_agent_args
}

resource "hcloud_server" "control_plane" {
  count              = var.control_plane_count
  name               = "${var.cluster_name}-cp-${count.index + 1}"
  server_type        = var.control_plane_server_type
  image              = var.image
  location           = var.location
  ssh_keys           = [hcloud_ssh_key.this.id]
  firewall_ids       = [hcloud_firewall.this.id]
  placement_group_id = hcloud_placement_group.cp.id
  user_data          = module.bootstrap.control_plane_user_data[count.index]
  labels             = merge(var.tags, { cluster = var.cluster_name, role = "control-plane" })

  network {
    network_id = hcloud_network.this.id
    ip         = local.cp_priv_ips[count.index]
  }

  depends_on = [hcloud_network_subnet.this]
}

resource "hcloud_server" "worker" {
  count        = var.worker_count
  name         = "${var.cluster_name}-worker-${count.index + 1}"
  server_type  = var.worker_server_type
  image        = var.image
  location     = var.location
  ssh_keys     = [hcloud_ssh_key.this.id]
  firewall_ids = [hcloud_firewall.this.id]
  user_data    = module.bootstrap.worker_user_data
  labels       = merge(var.tags, { cluster = var.cluster_name, role = "worker" })

  network {
    network_id = hcloud_network.this.id
    ip         = local.worker_priv_ips[count.index]
  }

  depends_on = [hcloud_network_subnet.this]
}

resource "hcloud_load_balancer_target" "cp" {
  type             = "label_selector"
  load_balancer_id = hcloud_load_balancer.api.id
  label_selector   = "cluster=${var.cluster_name},role=control-plane"
  use_private_ip   = true
  depends_on       = [hcloud_load_balancer_network.api]
}

resource "hcloud_load_balancer_service" "api" {
  load_balancer_id = hcloud_load_balancer.api.id
  protocol         = "tcp"
  listen_port      = 6443
  destination_port = 6443
}
