data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_ami" "ubuntu" {
  count       = var.ami_id == "" ? 1 : 0
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

locals {
  ami_id      = var.ami_id != "" ? var.ami_id : data.aws_ami.ubuntu[0].id
  azs         = slice(data.aws_availability_zones.available.names, 0, min(3, length(data.aws_availability_zones.available.names)))
  cp_priv_ips = [for i in range(var.control_plane_count) : cidrhost(cidrsubnet(var.vpc_cidr, 8, i % length(local.azs)), 10 + i)]
  common_tags = merge({ "ManagedBy" = "terraform", "Cluster" = var.cluster_name }, var.tags)
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = merge(local.common_tags, { Name = "${var.cluster_name}-vpc" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.common_tags, { Name = "${var.cluster_name}-igw" })
}

resource "aws_subnet" "public" {
  count                   = length(local.azs)
  vpc_id                  = aws_vpc.this.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = true
  tags                    = merge(local.common_tags, { Name = "${var.cluster_name}-public-${count.index}" })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }
  tags = merge(local.common_tags, { Name = "${var.cluster_name}-public-rt" })
}

resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "cluster" {
  name        = "${var.cluster_name}-sg"
  description = "tachyk cluster security group"
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "Kubernetes API (mTLS)"
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    cidr_blocks = var.api_allowed_cidrs
  }

  ingress {
    description = "Internal cluster traffic (native RPC, Raft, VXLAN, NodePort)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  ingress {
    description = "Kubernetes NodePort range"
    from_port   = 30000
    to_port     = 32767
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  dynamic "ingress" {
    for_each = length(var.ssh_allowed_cidrs) > 0 ? [1] : []
    content {
      description = "SSH administration"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = var.ssh_allowed_cidrs
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${var.cluster_name}-sg" })
}

resource "aws_key_pair" "this" {
  key_name   = "${var.cluster_name}-key"
  public_key = var.ssh_public_key
  tags       = local.common_tags
}

resource "aws_lb" "api" {
  name               = substr("${var.cluster_name}-api-nlb", 0, 32)
  internal           = false
  load_balancer_type = "network"
  subnets            = aws_subnet.public[*].id
  tags               = local.common_tags
}

resource "aws_lb_target_group" "api" {
  name     = substr("${var.cluster_name}-api-tg", 0, 32)
  port     = 6443
  protocol = "TCP"
  vpc_id   = aws_vpc.this.id
  tags     = local.common_tags
}

resource "aws_lb_listener" "api" {
  load_balancer_arn = aws_lb.api.arn
  port              = 6443
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.api.arn
  }
}

module "bootstrap" {
  source = "../.."

  cluster_name                    = var.cluster_name
  tachyk_version                  = var.tachyk_version
  control_plane_count             = var.control_plane_count
  control_plane_private_ips       = local.cp_priv_ips
  api_endpoint_host               = local.cp_priv_ips[0]
  cluster_cidr                    = var.cluster_cidr
  overlay_mode                    = var.overlay_mode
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

resource "aws_instance" "control_plane" {
  count                  = var.control_plane_count
  ami                    = local.ami_id
  instance_type          = var.control_plane_instance_type
  subnet_id              = aws_subnet.public[count.index % length(aws_subnet.public)].id
  private_ip             = local.cp_priv_ips[count.index]
  vpc_security_group_ids = [aws_security_group.cluster.id]
  key_name               = aws_key_pair.this.key_name
  user_data              = module.bootstrap.control_plane_user_data[count.index]

  root_block_device {
    volume_size = var.root_volume_size_gb
    volume_type = "gp3"
    encrypted   = true
  }

  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-cp-${count.index + 1}"
    Role = "control-plane"
  })
}

resource "aws_lb_target_group_attachment" "control_plane" {
  count            = var.control_plane_count
  target_group_arn = aws_lb_target_group.api.arn
  target_id        = aws_instance.control_plane[count.index].id
  port             = 6443
}

resource "aws_instance" "worker" {
  count                  = var.worker_count
  ami                    = local.ami_id
  instance_type          = var.worker_instance_type
  subnet_id              = aws_subnet.public[count.index % length(aws_subnet.public)].id
  vpc_security_group_ids = [aws_security_group.cluster.id]
  key_name               = aws_key_pair.this.key_name
  user_data              = module.bootstrap.worker_user_data

  root_block_device {
    volume_size = var.root_volume_size_gb
    volume_type = "gp3"
    encrypted   = true
  }

  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-worker-${count.index + 1}"
    Role = "worker"
  })
}
