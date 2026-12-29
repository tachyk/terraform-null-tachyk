locals {
  normalized_pools = [
    for p in var.pools : merge(
      {
        name                      = p.name
        provider                  = p.provider
        min_nodes                 = p.min_nodes
        max_nodes                 = p.max_nodes
        server_type               = p.server_type
        location                  = p.location
        image                     = p.image
        ssh_keys                  = p.ssh_keys
        join_url                  = p.join_url
        join_token_env            = p.join_token_env
        tachyk_version            = p.tachyk_version
        runtime                   = p.runtime
        enable_seccomp            = p.enable_seccomp
        enable_landlock           = p.enable_landlock
        overlay_mode              = p.overlay_mode
        labels                    = p.labels
        taints                    = p.taints
        scale_down_cooldown_secs  = p.scale_down_cooldown_secs
        provisioning_timeout_secs = p.provisioning_timeout_secs
        node_cpu_millis           = p.node_cpu_millis
        node_memory_mib           = p.node_memory_mib
      },
      p.network_id != null ? { network_id = p.network_id } : {},
      length(p.network_ids) > 0 ? { network_ids = p.network_ids } : {},
      length(p.port_ids) > 0 ? { port_ids = p.port_ids } : {},
      length(p.security_groups) > 0 ? { security_groups = p.security_groups } : {},
      p.server_group_id != null ? { server_group_id = p.server_group_id } : {},
      p.provider == "openstack" ? { config_drive = p.config_drive } : {},
      p.openstack_clouds_file != null ? { openstack_clouds_file = p.openstack_clouds_file } : {},
      p.openstack_cloud != null ? { openstack_cloud = p.openstack_cloud } : {},
      p.openstack_region != null ? { openstack_region = p.openstack_region } : {},
      p.download_base_url != null ? { download_base_url = p.download_base_url } : {},
      p.sha256_amd64 != null ? { sha256_amd64 = p.sha256_amd64 } : {},
      p.sha256_arm64 != null ? { sha256_arm64 = p.sha256_arm64 } : {},
    )
  ]

  node_pools_yaml = yamlencode({
    pools = local.normalized_pools
  })

  dry_run_flag = var.dry_run ? " --dry-run" : ""

  systemd_unit = <<-UNIT
    [Unit]
    Description=tachyk Cluster Node Autoscaler
    After=network-online.target
    Wants=network-online.target

    [Service]
    Type=simple
    EnvironmentFile=-${var.env_file_path}
    ExecStart=/usr/local/bin/tachyk autoscaler run --config ${var.config_path} --api ${var.api_url} --interval-secs ${var.interval_secs}${local.dry_run_flag}
    Restart=always
    RestartSec=5s
    LimitNOFILE=65536

    [Install]
    WantedBy=multi-user.target
  UNIT

  cloud_init_write_files = [
    {
      path        = var.config_path
      owner       = "root:root"
      permissions = "0640"
      content     = local.node_pools_yaml
    },
    {
      path        = "/etc/systemd/system/tachyk-autoscaler.service"
      owner       = "root:root"
      permissions = "0644"
      content     = local.systemd_unit
    },
  ]

  user_data = "#cloud-config\n${yamlencode({
    write_files = local.cloud_init_write_files
    runcmd = [
      ["systemctl", "daemon-reload"],
      ["systemctl", "enable", "--now", "tachyk-autoscaler.service"],
    ]
  })}"
}
