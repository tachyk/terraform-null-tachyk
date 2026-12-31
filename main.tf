locals {
  has_static_cp_ips = length(var.control_plane_private_ips) == var.control_plane_count && var.control_plane_count > 0

  raft_peers = local.has_static_cp_ips && var.control_plane_count > 1 ? join(",", [
    for idx, ip in var.control_plane_private_ips : "${idx + 1}=${ip}:${var.raft_port}"
  ]) : ""

  runtime_packages = [
    "curl",
    "tar",
    "ca-certificates",
    "crun",
    "iproute2",
    "iptables",
    "conntrack",
    "socat",
    "jq",
    "dnsutils",
    "openssl",
  ]

  # Optional add-on manifests are written only to the first control-plane node.
  addon_manifest_files = [
    for name in sort(keys(var.addon_manifests)) : {
      path        = "/etc/tachyk/manifests/${name}"
      permissions = "0600"
      owner       = "root:root"
      encoding    = "gz+base64"
      content     = base64gzip(var.addon_manifests[name])
    }
  ]

  pki_files = concat(
    var.tls_ca_pem != "" ? [{
      path        = "/etc/tachyk/pki/ca.crt"
      permissions = "0644"
      content     = var.tls_ca_pem
    }] : [],
    var.tls_server_cert_pem != "" ? [{
      path        = "/etc/tachyk/pki/server.crt"
      permissions = "0644"
      content     = var.tls_server_cert_pem
    }] : [],
    var.tls_server_key_pem != "" ? [{
      path        = "/etc/tachyk/pki/server.key"
      permissions = "0600"
      content     = var.tls_server_key_pem
    }] : [],
    var.tls_client_cert_pem != "" ? [{
      path        = "/etc/tachyk/pki/client.crt"
      permissions = "0644"
      content     = var.tls_client_cert_pem
    }] : [],
    var.tls_client_key_pem != "" ? [{
      path        = "/etc/tachyk/pki/client.key"
      permissions = "0600"
      content     = var.tls_client_key_pem
    }] : [],
  )

  control_plane_user_data = [
    for idx in range(var.control_plane_count) : "#cloud-config\n${yamlencode(merge(
      {
        package_update = true
        packages       = local.runtime_packages
        write_files = concat(local.pki_files, idx == 0 ? local.addon_manifest_files : [], [
          {
            path        = "/usr/local/sbin/tachyk-bootstrap.sh"
            permissions = "0755"
            content = templatefile("${path.module}/templates/install.sh.tftpl", {
              tachyk_version                  = var.tachyk_version
              arch                            = var.arch
              role                            = "control-plane"
              schedule_on_control_plane       = var.schedule_on_control_plane
              cluster_name                    = var.cluster_name
              control_plane_count             = var.control_plane_count
              node_id                         = idx + 1
              raft_addr                       = local.has_static_cp_ips ? "${var.control_plane_private_ips[idx]}:${var.raft_port}" : "0.0.0.0:${var.raft_port}"
              raft_peers                      = local.raft_peers
              native_api_port                 = var.native_api_port
              k8s_api_port                    = var.k8s_api_port
              api_endpoint_host               = var.api_endpoint_host
              kubeconfig_endpoint_host        = var.kubeconfig_endpoint_host
              cluster_cidr                    = var.cluster_cidr
              node_cidr_mask_size             = var.node_cidr_mask_size
              overlay_mode                    = var.overlay_mode
              overlay_port                    = var.overlay_port
              enable_rbac                     = var.enable_rbac ? "true" : "false"
              k8s_trust_proxy_headers         = var.k8s_trust_proxy_headers ? "true" : "false"
              insecure_cleartext_http         = var.insecure_cleartext_http ? "true" : "false"
              enable_audit_log                = var.enable_audit_log ? "true" : "false"
              audit_policy_level              = var.audit_policy_level
              audit_log_max_size              = tostring(var.audit_log_max_size)
              audit_log_max_backups           = tostring(var.audit_log_max_backups)
              audit_log_max_age               = tostring(var.audit_log_max_age)
              pod_security_default_level      = var.pod_security_default_level
              pod_security_exempt_namespaces  = var.pod_security_exempt_namespaces
              default_seccomp_runtime_default = var.default_seccomp_runtime_default ? "true" : "false"
              default_user_namespaces         = var.default_user_namespaces
              enable_pin_cores                = var.enable_pin_cores ? "true" : "false"
              enable_mlock                    = var.enable_mlock ? "true" : "false"
              secret_memory                   = var.secret_memory
              enable_landlock                 = var.enable_landlock ? "true" : "false"
              enable_seccomp                  = var.enable_seccomp ? "true" : "false"
              enable_workload_seccomp         = var.enable_workload_seccomp ? "true" : "false"
              disable_io_uring                = var.disable_io_uring ? "true" : "false"
              enable_io_uring                 = var.enable_io_uring ? "true" : "false"
              strict_kernel                   = var.strict_kernel ? "true" : "false"
              apply_kernel_sysctls            = var.apply_kernel_sysctls ? "true" : "false"
              host_firewall                   = var.host_firewall ? "true" : "false"
              host_firewall_ssh_ports         = var.host_firewall_ssh_ports
              host_firewall_node_ports        = var.host_firewall_node_ports
              host_firewall_peers             = join(",", var.host_firewall_peers)
              io_uring_net                    = var.io_uring_net
              ktls                            = var.ktls
              raft_mtls                       = (var.raft_mtls || (var.control_plane_count > 1 && !var.insecure_raft_plaintext)) ? "true" : "false"
              insecure_raft_plaintext         = var.insecure_raft_plaintext ? "true" : "false"
              raft_mtls_client_cert           = var.raft_mtls_client_cert
              raft_mtls_client_key            = var.raft_mtls_client_key
              enable_durable_bindings         = var.enable_durable_bindings ? "true" : "false"
              enable_sockmap                  = var.enable_sockmap ? "true" : "false"
              enable_ebpf_lb                  = var.enable_ebpf_lb ? "true" : "false"
              enable_ebpf_policy              = var.enable_ebpf_policy ? "true" : "false"
              enable_xdp_nodeport             = var.enable_xdp_nodeport ? "true" : "false"
              xdp_iface                       = var.xdp_iface
              proxy_bind                      = var.proxy_bind
              proxy_service                   = var.proxy_service
              dns_upstreams                   = join(" ", var.dns_upstreams)
              dns_cache_size                  = tostring(var.dns_cache_size)
              gateway_bind                    = var.gateway_bind
              gateway_https_bind              = var.gateway_https_bind
              acme_email                      = var.acme_email
              acme_directory                  = var.acme_directory
              acme_staging                    = var.acme_staging ? "true" : "false"
              acme_domains                    = join(",", var.acme_domains)
              encryption_provider_config      = var.encryption_provider_config
              secrets_encryption_key_file     = var.secrets_encryption_key_file
              insecure_plaintext_secrets      = var.insecure_plaintext_secrets ? "true" : "false"
              s3_backup_endpoint              = var.s3_backup_endpoint
              s3_backup_bucket                = var.s3_backup_bucket
              s3_backup_region                = var.s3_backup_region
              s3_backup_prefix                = var.s3_backup_prefix
              s3_backup_interval              = var.s3_backup_interval
              s3_backup_retention             = tostring(var.s3_backup_retention)
              s3_backup_keep_last             = var.s3_backup_keep_last == null ? "" : tostring(var.s3_backup_keep_last)
              s3_backup_keep_hourly           = var.s3_backup_keep_hourly == null ? "" : tostring(var.s3_backup_keep_hourly)
              s3_backup_keep_daily            = var.s3_backup_keep_daily == null ? "" : tostring(var.s3_backup_keep_daily)
              s3_backup_keep_weekly           = var.s3_backup_keep_weekly == null ? "" : tostring(var.s3_backup_keep_weekly)
              s3_backup_object_lock_days      = var.s3_backup_object_lock_days == null ? "" : tostring(var.s3_backup_object_lock_days)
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
              multi_tenancy_isolation         = tostring(var.multi_tenancy_isolation)
              spiffe_trust_domain             = var.spiffe_trust_domain
              spiffe_svid_ttl                 = var.spiffe_svid_ttl
              enable_pod_mtls                 = tostring(var.enable_pod_mtls)
              agent_runtime                   = var.agent_runtime
              image_store                     = var.image_store
              enable_local_csi                = var.enable_local_csi ? "true" : "false"
              node_problem_detector           = var.node_problem_detector ? "true" : "false"
              failure_domain                  = length(var.control_plane_failure_domains) > idx ? var.control_plane_failure_domains[idx] : ""
              npd_interval_secs               = tostring(var.npd_interval_secs)
              npd_disk_pressure_pct           = tostring(var.npd_disk_pressure_pct)
              npd_memory_pressure_pct         = tostring(var.npd_memory_pressure_pct)
              npd_pid_pressure_pct            = tostring(var.npd_pid_pressure_pct)
              npd_oom_burst_threshold         = tostring(var.npd_oom_burst_threshold)
              auto_remediation                = var.auto_remediation ? "true" : "false"
              remediation_max_unavailable     = var.remediation_max_unavailable
              remediation_cooldown            = var.remediation_cooldown
              remediation_heartbeat_timeout   = var.remediation_heartbeat_timeout
              remediation_drain_grace_secs    = tostring(var.remediation_drain_grace_secs)
              remediation_provider            = var.remediation_provider
              remediation_webhook             = var.remediation_webhook
              remediation_dry_run             = var.remediation_dry_run ? "true" : "false"
              remediation_max_unhealthy       = var.remediation_max_unhealthy
              remediation_probe_target        = var.remediation_probe_target
              cloud_provider                  = var.cloud_provider
              openstack_clouds_file           = var.openstack_clouds_file
              openstack_cloud                 = var.openstack_cloud
              openstack_region                = var.openstack_region
              local_storage_path              = var.local_storage_path
              registry_mirror                 = var.registry_mirror
              enable_registry_mirror          = var.enable_registry_mirror ? "true" : "false"
              registry_mirror_bind            = var.registry_mirror_bind
              registry_mirror_cache_dir       = var.registry_mirror_cache_dir
              registry_mirror_max_cache_bytes = tostring(var.registry_mirror_max_cache_bytes)
              registry_mirror_upstreams       = join(" ", var.registry_mirror_upstreams)
              registry_mirror_offline         = var.registry_mirror_offline ? "true" : "false"
              enable_gpu_cdi                  = var.enable_gpu_cdi ? "true" : "false"
              gpu_cdi_dir                     = var.gpu_cdi_dir
              gpu_time_slicing_replicas       = tostring(var.gpu_time_slicing_replicas)
              pod_mtu                         = var.pod_mtu == null ? "" : tostring(var.pod_mtu)
              overlay_mtu                     = var.overlay_mtu == null ? "" : tostring(var.overlay_mtu)
              overlay_interface               = var.overlay_interface
              overlay_wg_key_file             = var.overlay_wg_key_file
              enable_wg_auto_mesh             = var.enable_wg_auto_mesh ? "true" : "false"
              enable_wg_relay                 = var.enable_wg_relay ? "true" : "false"
              wg_relay_addr                   = var.wg_relay_addr
              cni_mode                        = var.cni_mode
              cni_conf_dir                    = var.cni_conf_dir
              cni_bin_dir                     = var.cni_bin_dir
              oidc_issuer_url                 = var.oidc_issuer_url
              oidc_client_id                  = var.oidc_client_id
              oidc_username_claim             = var.oidc_username_claim
              oidc_username_prefix            = var.oidc_username_prefix
              oidc_groups_claim               = var.oidc_groups_claim
              oidc_groups_prefix              = var.oidc_groups_prefix
              oidc_required_claims            = var.oidc_required_claims
              oidc_ca_file                    = var.oidc_ca_file
              extra_serve_args                = join(" ", var.extra_serve_args)
              extra_agent_args                = join(" ", var.extra_agent_args)
            })
          },
        ])
        runcmd = [
          ["/usr/local/sbin/tachyk-bootstrap.sh"]
        ]
      },
      var.ssh_public_key != "" ? { ssh_authorized_keys = [var.ssh_public_key] } : {}
    ))}"
  ]

  worker_user_data = "#cloud-config\n${yamlencode(merge(
    {
      package_update = true
      packages       = local.runtime_packages
      write_files = concat(local.pki_files, [
        {
          path        = "/usr/local/sbin/tachyk-bootstrap.sh"
          permissions = "0755"
          content = templatefile("${path.module}/templates/install.sh.tftpl", {
            tachyk_version                  = var.tachyk_version
            arch                            = var.arch
            role                            = "worker"
            schedule_on_control_plane       = false
            cluster_name                    = var.cluster_name
            control_plane_count             = var.control_plane_count
            node_id                         = 0
            raft_addr                       = ""
            raft_peers                      = ""
            native_api_port                 = var.native_api_port
            k8s_api_port                    = var.k8s_api_port
            api_endpoint_host               = var.api_endpoint_host
            kubeconfig_endpoint_host        = var.kubeconfig_endpoint_host
            cluster_cidr                    = var.cluster_cidr
            node_cidr_mask_size             = var.node_cidr_mask_size
            overlay_mode                    = var.overlay_mode
            overlay_port                    = var.overlay_port
            enable_rbac                     = var.enable_rbac ? "true" : "false"
            k8s_trust_proxy_headers         = var.k8s_trust_proxy_headers ? "true" : "false"
            insecure_cleartext_http         = var.insecure_cleartext_http ? "true" : "false"
            enable_audit_log                = var.enable_audit_log ? "true" : "false"
            audit_policy_level              = var.audit_policy_level
            audit_log_max_size              = tostring(var.audit_log_max_size)
            audit_log_max_backups           = tostring(var.audit_log_max_backups)
            audit_log_max_age               = tostring(var.audit_log_max_age)
            pod_security_default_level      = var.pod_security_default_level
            pod_security_exempt_namespaces  = var.pod_security_exempt_namespaces
            default_seccomp_runtime_default = var.default_seccomp_runtime_default ? "true" : "false"
            default_user_namespaces         = var.default_user_namespaces
            enable_pin_cores                = var.enable_pin_cores ? "true" : "false"
            enable_mlock                    = var.enable_mlock ? "true" : "false"
            secret_memory                   = var.secret_memory
            enable_landlock                 = var.enable_landlock ? "true" : "false"
            enable_seccomp                  = var.enable_seccomp ? "true" : "false"
            enable_workload_seccomp         = var.enable_workload_seccomp ? "true" : "false"
            disable_io_uring                = var.disable_io_uring ? "true" : "false"
            enable_io_uring                 = var.enable_io_uring ? "true" : "false"
            strict_kernel                   = var.strict_kernel ? "true" : "false"
            apply_kernel_sysctls            = var.apply_kernel_sysctls ? "true" : "false"
            host_firewall                   = var.host_firewall ? "true" : "false"
            host_firewall_ssh_ports         = var.host_firewall_ssh_ports
            host_firewall_node_ports        = var.host_firewall_node_ports
            host_firewall_peers             = join(",", var.host_firewall_peers)
            io_uring_net                    = var.io_uring_net
            ktls                            = var.ktls
            raft_mtls                       = var.raft_mtls ? "true" : "false"
            insecure_raft_plaintext         = var.insecure_raft_plaintext ? "true" : "false"
            raft_mtls_client_cert           = var.raft_mtls_client_cert
            raft_mtls_client_key            = var.raft_mtls_client_key
            enable_durable_bindings         = var.enable_durable_bindings ? "true" : "false"
            enable_sockmap                  = var.enable_sockmap ? "true" : "false"
            enable_ebpf_lb                  = var.enable_ebpf_lb ? "true" : "false"
            enable_ebpf_policy              = var.enable_ebpf_policy ? "true" : "false"
            enable_xdp_nodeport             = var.enable_xdp_nodeport ? "true" : "false"
            xdp_iface                       = var.xdp_iface
            proxy_bind                      = var.proxy_bind
            proxy_service                   = var.proxy_service
            dns_upstreams                   = join(" ", var.dns_upstreams)
            dns_cache_size                  = tostring(var.dns_cache_size)
            gateway_bind                    = ""
            gateway_https_bind              = ""
            acme_email                      = ""
            acme_directory                  = ""
            acme_staging                    = "false"
            acme_domains                    = ""
            encryption_provider_config      = ""
            secrets_encryption_key_file     = ""
            insecure_plaintext_secrets      = "false"
            s3_backup_endpoint              = ""
            s3_backup_bucket                = ""
            s3_backup_region                = "us-east-1"
            s3_backup_prefix                = "tachyk-backups"
            s3_backup_interval              = ""
            s3_backup_retention             = "24"
            s3_backup_keep_last             = ""
            s3_backup_keep_hourly           = ""
            s3_backup_keep_daily            = ""
            s3_backup_keep_weekly           = ""
            s3_backup_object_lock_days      = ""
            s3_backup_object_lock_mode      = "GOVERNANCE"
            s3_backup_encryption_key_file   = ""
            s3_credentials_file             = ""
            s3_backup_ca_file               = ""
            maintenance_window              = ""
            auto_upgrade                    = "none"
            audit_webhook_url               = ""
            audit_otlp_endpoint             = ""
            audit_s3_bucket                 = ""
            audit_s3_endpoint               = ""
            audit_s3_region                 = "us-east-1"
            audit_s3_prefix                 = "tachyk-audit"
            audit_policy_file               = ""
            multi_tenancy_isolation         = "false"
            spiffe_trust_domain             = "cluster.local"
            spiffe_svid_ttl                 = "1h"
            enable_pod_mtls                 = "false"
            agent_runtime                   = var.agent_runtime
            image_store                     = var.image_store
            enable_local_csi                = var.enable_local_csi ? "true" : "false"
            node_problem_detector           = var.node_problem_detector ? "true" : "false"
            failure_domain                  = var.worker_failure_domain
            npd_interval_secs               = tostring(var.npd_interval_secs)
            npd_disk_pressure_pct           = tostring(var.npd_disk_pressure_pct)
            npd_memory_pressure_pct         = tostring(var.npd_memory_pressure_pct)
            npd_pid_pressure_pct            = tostring(var.npd_pid_pressure_pct)
            npd_oom_burst_threshold         = tostring(var.npd_oom_burst_threshold)
            auto_remediation                = "false"
            remediation_max_unavailable     = "1"
            remediation_cooldown            = "10m"
            remediation_heartbeat_timeout   = "60s"
            remediation_drain_grace_secs    = "30"
            remediation_provider            = "none"
            remediation_webhook             = ""
            remediation_dry_run             = "false"
            remediation_max_unhealthy       = "30%"
            remediation_probe_target        = ""
            cloud_provider                  = var.cloud_provider
            openstack_clouds_file           = ""
            openstack_cloud                 = ""
            openstack_region                = ""
            local_storage_path              = var.local_storage_path
            registry_mirror                 = var.registry_mirror
            enable_registry_mirror          = "false"
            registry_mirror_bind            = var.registry_mirror_bind
            registry_mirror_cache_dir       = var.registry_mirror_cache_dir
            registry_mirror_max_cache_bytes = tostring(var.registry_mirror_max_cache_bytes)
            registry_mirror_upstreams       = join(" ", var.registry_mirror_upstreams)
            registry_mirror_offline         = var.registry_mirror_offline ? "true" : "false"
            enable_gpu_cdi                  = var.enable_gpu_cdi ? "true" : "false"
            gpu_cdi_dir                     = var.gpu_cdi_dir
            gpu_time_slicing_replicas       = tostring(var.gpu_time_slicing_replicas)
            pod_mtu                         = var.pod_mtu == null ? "" : tostring(var.pod_mtu)
            overlay_mtu                     = var.overlay_mtu == null ? "" : tostring(var.overlay_mtu)
            overlay_interface               = var.overlay_interface
            overlay_wg_key_file             = var.overlay_wg_key_file
            enable_wg_auto_mesh             = var.enable_wg_auto_mesh ? "true" : "false"
            enable_wg_relay                 = var.enable_wg_relay ? "true" : "false"
            wg_relay_addr                   = var.wg_relay_addr
            cni_mode                        = var.cni_mode
            cni_conf_dir                    = var.cni_conf_dir
            cni_bin_dir                     = var.cni_bin_dir
            oidc_issuer_url                 = var.oidc_issuer_url
            oidc_client_id                  = var.oidc_client_id
            oidc_username_claim             = var.oidc_username_claim
            oidc_username_prefix            = var.oidc_username_prefix
            oidc_groups_claim               = var.oidc_groups_claim
            oidc_groups_prefix              = var.oidc_groups_prefix
            oidc_required_claims            = var.oidc_required_claims
            oidc_ca_file                    = var.oidc_ca_file
            extra_serve_args                = join(" ", var.extra_serve_args)
            extra_agent_args                = join(" ", var.extra_agent_args)
          })
        },
      ])
      runcmd = [
        ["/usr/local/sbin/tachyk-bootstrap.sh"]
      ]
    },
    var.ssh_public_key != "" ? { ssh_authorized_keys = [var.ssh_public_key] } : {}
  ))}"

  firewall_ports = {
    k8s_api      = { port = var.k8s_api_port, protocol = "tcp", description = "Kubernetes API (mTLS)" }
    native_api   = { port = var.native_api_port, protocol = "tcp", description = "tachyk native RPC API" }
    raft         = { port = var.raft_port, protocol = "tcp", description = "Raft consensus peers" }
    overlay      = { port = var.overlay_port, protocol = "udp", description = "Pod network overlay (VXLAN/WireGuard)" }
    nodeport_min = { port = 30000, protocol = "tcp", description = "Kubernetes NodePort range start" }
    nodeport_max = { port = 32767, protocol = "tcp", description = "Kubernetes NodePort range end" }
    ssh          = { port = 22, protocol = "tcp", description = "SSH administration" }
  }
}
