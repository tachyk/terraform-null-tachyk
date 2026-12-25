locals {
  has_static_cp_ips = length(var.control_plane_private_ips) == var.control_plane_count && var.control_plane_count > 0

  raft_peers = local.has_static_cp_ips && var.control_plane_count > 1 ? join(",", [
    for idx, ip in var.control_plane_private_ips : "${idx + 1}=${ip}:${var.raft_port}"
  ]) : ""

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

  serve_common_flags = compact(concat([
    "--listen 0.0.0.0:${var.native_api_port}",
    "--k8s-http 0.0.0.0:${var.k8s_api_port}",
    "--scheduler",
    "--k8s-tls-client-ca /etc/tachyk/pki/ca.crt",
    "--tls-client-ca /etc/tachyk/pki/ca.crt",
    "--cluster-cidr ${var.cluster_cidr}",
    "--node-cidr-mask-size ${var.node_cidr_mask_size}",
    var.enable_rbac ? "--rbac" : "",
    var.enable_audit_log ? "--audit-log /var/log/tachyk/audit.jsonl" : "",
  ], var.extra_serve_args))

  agent_common_flags = compact(concat([
    "--runtime auto",
    "--overlay-mode ${var.overlay_mode}",
    "--overlay-port ${var.overlay_port}",
  ], var.extra_agent_args))

  control_plane_serve_units = [
    for idx in range(var.control_plane_count) : join("\n", [
      "[Unit]",
      "Description=tachyk Control Plane Server",
      "After=network-online.target",
      "Wants=network-online.target",
      "",
      "[Service]",
      "Type=simple",
      "LimitNOFILE=1048576",
      "LimitMEMLOCK=infinity",
      "Restart=always",
      "RestartSec=2s",
      join(" ", compact([
        "ExecStart=/usr/local/bin/tachyk",
        "--data-dir /var/lib/tachyk",
        "--tls-cert /etc/tachyk/pki/server.crt",
        "--tls-key /etc/tachyk/pki/server.key",
        "serve",
        join(" ", local.serve_common_flags),
        var.control_plane_count > 1 ? "--node-id ${idx + 1}" : "",
        var.control_plane_count > 1 && local.has_static_cp_ips ? "--raft-addr ${var.control_plane_private_ips[idx]}:${var.raft_port}" : (var.control_plane_count > 1 ? "--raft-addr 0.0.0.0:${var.raft_port}" : ""),
        local.raft_peers != "" ? "--peers ${local.raft_peers}" : "",
      ])),
      "",
      "[Install]",
      "WantedBy=multi-user.target",
    ])
  ]

  agent_unit = join("\n", [
    "[Unit]",
    "Description=tachyk Node Agent",
    "After=network-online.target",
    "Wants=network-online.target",
    "",
    "[Service]",
    "Type=simple",
    "LimitNOFILE=1048576",
    "Restart=always",
    "RestartSec=2s",
    "ExecStart=/bin/sh -c 'exec /usr/local/bin/tachyk --addr ${var.api_endpoint_host}:${var.native_api_port} --tls-ca /etc/tachyk/pki/ca.crt --tls-cert /etc/tachyk/pki/client.crt --tls-key /etc/tachyk/pki/client.key agent --node $(hostname -f) ${join(" ", local.agent_common_flags)}'",
    "",
    "[Install]",
    "WantedBy=multi-user.target",
  ])

  net_unit = join("\n", [
    "[Unit]",
    "Description=tachyk Networking Daemon",
    "After=network-online.target tachyk-agent.service",
    "Wants=network-online.target",
    "",
    "[Service]",
    "Type=simple",
    "LimitNOFILE=1048576",
    "Restart=always",
    "RestartSec=2s",
    "ExecStart=/usr/local/bin/tachyk --addr ${var.api_endpoint_host}:${var.native_api_port} --tls-ca /etc/tachyk/pki/ca.crt --tls-cert /etc/tachyk/pki/client.crt --tls-key /etc/tachyk/pki/client.key net --dns-bind 127.0.0.1:5353",
    "",
    "[Install]",
    "WantedBy=multi-user.target",
  ])

  control_plane_user_data = [
    for idx in range(var.control_plane_count) : "#cloud-config\n${yamlencode(merge(
      {
        package_update = true
        packages       = ["curl", "tar", "ca-certificates"]
        write_files = concat(local.pki_files, [
          {
            path        = "/etc/systemd/system/tachyk-serve.service"
            permissions = "0644"
            content     = local.control_plane_serve_units[idx]
          },
          {
            path        = "/etc/systemd/system/tachyk-agent.service"
            permissions = "0644"
            content     = local.agent_unit
          },
          {
            path        = "/etc/systemd/system/tachyk-net.service"
            permissions = "0644"
            content     = local.net_unit
          },
          {
            path        = "/usr/local/sbin/tachyk-bootstrap.sh"
            permissions = "0755"
            content = templatefile("${path.module}/templates/install.sh.tftpl", {
              tachyk_version            = var.tachyk_version
              arch                      = var.arch
              role                      = "control-plane"
              schedule_on_control_plane = var.schedule_on_control_plane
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
      packages       = ["curl", "tar", "ca-certificates"]
      write_files = concat(local.pki_files, [
        {
          path        = "/etc/systemd/system/tachyk-agent.service"
          permissions = "0644"
          content     = local.agent_unit
        },
        {
          path        = "/etc/systemd/system/tachyk-net.service"
          permissions = "0644"
          content     = local.net_unit
        },
        {
          path        = "/usr/local/sbin/tachyk-bootstrap.sh"
          permissions = "0755"
          content = templatefile("${path.module}/templates/install.sh.tftpl", {
            tachyk_version            = var.tachyk_version
            arch                      = var.arch
            role                      = "worker"
            schedule_on_control_plane = false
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
