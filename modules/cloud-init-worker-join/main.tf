locals {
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
  ]

  pki_files = concat(
    var.tls_ca_pem != "" ? [{
      path        = "/etc/tachyk/pki/ca.crt"
      permissions = "0644"
      content     = var.tls_ca_pem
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

  node_label_args = join(" ", [
    for k in sort(keys(var.node_labels)) : "--label ${k}=${var.node_labels[k]}"
  ])

  rendered_script = templatefile("${path.module}/templates/worker-join.sh.tftpl", {
    tachyk_version            = var.tachyk_version
    arch                      = var.arch
    control_plane_url         = var.control_plane_url
    join_token                = var.join_token
    node_name                 = var.node_name
    runtime                   = var.runtime
    image_store               = var.image_store
    enable_local_csi          = var.enable_local_csi ? "true" : "false"
    node_problem_detector     = var.node_problem_detector ? "true" : "false"
    failure_domain            = var.failure_domain
    npd_interval_secs         = tostring(var.npd_interval_secs)
    npd_disk_pressure_pct     = tostring(var.npd_disk_pressure_pct)
    npd_memory_pressure_pct   = tostring(var.npd_memory_pressure_pct)
    npd_pid_pressure_pct      = tostring(var.npd_pid_pressure_pct)
    npd_oom_burst_threshold   = tostring(var.npd_oom_burst_threshold)
    cloud_provider            = var.cloud_provider
    local_storage_path        = var.local_storage_path
    registry_mirror           = var.registry_mirror
    enable_gpu_cdi            = var.enable_gpu_cdi ? "true" : "false"
    gpu_cdi_dir               = var.gpu_cdi_dir
    gpu_time_slicing_replicas = tostring(var.gpu_time_slicing_replicas)
    overlay_mode              = var.overlay_mode
    pod_mtu                   = var.pod_mtu == null ? "" : tostring(var.pod_mtu)
    overlay_mtu               = var.overlay_mtu == null ? "" : tostring(var.overlay_mtu)
    overlay_interface         = var.overlay_interface
    overlay_port              = var.overlay_port
    overlay_wg_key_file       = var.overlay_wg_key_file
    enable_wg_auto_mesh       = var.enable_wg_auto_mesh ? "true" : "false"
    enable_wg_relay           = var.enable_wg_relay ? "true" : "false"
    wg_relay_addr             = var.wg_relay_addr
    cni_mode                  = var.cni_mode
    cni_conf_dir              = var.cni_conf_dir
    cni_bin_dir               = var.cni_bin_dir
    enable_sockmap            = var.enable_sockmap ? "true" : "false"
    enable_ebpf_lb            = var.enable_ebpf_lb ? "true" : "false"
    enable_ebpf_policy        = var.enable_ebpf_policy ? "true" : "false"
    enable_xdp_nodeport       = var.enable_xdp_nodeport ? "true" : "false"
    xdp_iface                 = var.xdp_iface
    proxy_bind                = var.proxy_bind
    proxy_service             = var.proxy_service
    dns_upstreams             = join(" ", var.dns_upstreams)
    dns_cache_size            = tostring(var.dns_cache_size)
    enable_seccomp            = var.enable_seccomp ? "true" : "false"
    enable_landlock           = var.enable_landlock ? "true" : "false"
    node_label_args           = local.node_label_args
    extra_join_args           = join(" ", var.extra_join_args)
  })

  user_data = "#cloud-config\n${yamlencode(merge(
    {
      package_update = true
      packages       = local.runtime_packages
      write_files = concat(local.pki_files, [
        {
          path        = "/usr/local/sbin/tachyk-worker-join.sh"
          permissions = "0755"
          content     = local.rendered_script
        },
      ])
      runcmd = [
        ["/usr/local/sbin/tachyk-worker-join.sh"]
      ]
    },
    var.ssh_public_key != "" ? { ssh_authorized_keys = [var.ssh_public_key] } : {}
  ))}"
}
