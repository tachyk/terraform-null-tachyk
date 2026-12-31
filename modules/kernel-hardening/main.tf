locals {
  serve_args = compact([
    var.enable_pin_cores ? "--pin-cores" : "",
    var.enable_mlock ? "--mlock" : "",
    var.secret_memory != "auto" ? "--secret-memory ${var.secret_memory}" : "",
    var.enable_landlock ? "--landlock" : "",
    var.enable_seccomp ? "--seccomp" : "",
    var.disable_io_uring ? "--disable-io-uring" : "",
    var.enable_io_uring ? "--enable-io-uring" : "",
    var.strict_kernel ? "--strict-kernel" : "",
    var.apply_kernel_sysctls ? "--apply-kernel-sysctls" : "",
    var.host_firewall ? "--host-firewall" : "",
    var.host_firewall ? "--host-firewall-ssh-ports=${var.host_firewall_ssh_ports}" : "",
    var.host_firewall ? "--host-firewall-node-ports=${var.host_firewall_node_ports}" : "",
    var.host_firewall && length(var.host_firewall_peers) > 0 ? "--host-firewall-peers=${join(",", var.host_firewall_peers)}" : "",
    var.io_uring_net != "auto" ? "--io-uring-net=${var.io_uring_net}" : "",
    var.ktls != "off" ? "--ktls=${var.ktls}" : "",
    var.raft_mtls ? "--raft-mtls" : "",
    var.raft_mtls && var.raft_mtls_client_cert != "" ? "--raft-mtls-client-cert=${var.raft_mtls_client_cert}" : "",
    var.raft_mtls && var.raft_mtls_client_key != "" ? "--raft-mtls-client-key=${var.raft_mtls_client_key}" : "",
    var.enable_durable_bindings ? "--durable-bindings" : "",
  ])

  agent_args = compact([
    var.enable_workload_seccomp ? "--seccomp" : "",
    var.strict_kernel ? "--strict-kernel" : "",
    var.apply_kernel_sysctls ? "--apply-kernel-sysctls" : "",
  ])

  net_args = compact([
    var.enable_sockmap ? "--sockmap" : "",
  ])

  sysctl_conf = join("\n", [
    "# Managed by tachyk kernel-hardening module",
    "vm.swappiness = 1",
    "net.core.somaxconn = 32768",
    "net.ipv4.ip_forward = 1",
    "kernel.unprivileged_bpf_disabled = 2",
    "kernel.kptr_restrict = 2",
    "kernel.dmesg_restrict = 1",
    "kernel.kexec_load_disabled = 1",
    "kernel.yama.ptrace_scope = 1",
    "kernel.perf_event_paranoid = 3",
    "net.core.bpf_jit_harden = 2",
    "vm.unprivileged_userfaultfd = 0",
    "fs.protected_hardlinks = 1",
    "fs.protected_symlinks = 1",
    "fs.protected_fifos = 2",
    "fs.protected_regular = 2",
    "",
  ])

  systemd_agent_dropin = join("\n", [
    "[Service]",
    "Delegate=yes",
    "LimitNOFILE=1048576",
    "LimitMEMLOCK=infinity",
    "",
  ])

  cloud_init_write_files = [
    {
      path        = "/etc/sysctl.d/99-tachyk-hardening.conf"
      permissions = "0644"
      owner       = "root:root"
      content     = local.sysctl_conf
    },
    {
      path        = "/etc/systemd/system/tachyk-agent.service.d/10-hardening.conf"
      permissions = "0644"
      owner       = "root:root"
      content     = local.systemd_agent_dropin
    },
  ]
}
