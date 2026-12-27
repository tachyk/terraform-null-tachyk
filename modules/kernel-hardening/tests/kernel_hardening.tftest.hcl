run "default_hardening_profile" {
  command = plan

  assert {
    condition     = contains(output.serve_args, "--pin-cores") && contains(output.serve_args, "--mlock") && contains(output.serve_args, "--landlock") && contains(output.serve_args, "--seccomp")
    error_message = "Default kernel-hardening profile must enable pin-cores, mlock, landlock, and seccomp."
  }

  assert {
    condition     = contains(output.agent_args, "--seccomp") && contains(output.net_args, "--sockmap")
    error_message = "Default kernel-hardening profile must enable workload seccomp and eBPF sockmap."
  }

  assert {
    condition     = length(output.cloud_init_write_files) == 2 && strcontains(output.sysctl_conf, "vm.swappiness = 1")
    error_message = "Kernel-hardening profile must emit sysctl and systemd delegation drop-ins."
  }
}
