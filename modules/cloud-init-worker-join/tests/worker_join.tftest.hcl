run "blank_os_worker_join" {
  command = plan

  variables {
    control_plane_url = "10.0.1.10:7443"
    join_token        = "test-join-token"
    runtime           = "oci"
    overlay_mode      = "wireguard"
    overlay_port      = 51820
    enable_sockmap    = true
    enable_seccomp    = true
    enable_landlock   = true
    node_labels = {
      "tachyk.dev/node-pool" = "workers-fsn1"
      "tier"                 = "compute"
    }
  }

  assert {
    condition     = startswith(output.user_data, "#cloud-config")
    error_message = "Worker join output must be valid #cloud-config user-data."
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "tachyk-join.service") && strcontains(output.bootstrap_script, "CONTROL_PLANE_URL=\"10.0.1.10:7443\"")
    error_message = "Worker join script must install tachyk-join.service pointing to control_plane_url."
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "ENABLE_SOCKMAP=\"true\"") && strcontains(output.bootstrap_script, "RUNTIME=\"oci\"")
    error_message = "Worker join script must wire runtime and eBPF sockmap flags."
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "ENABLE_SECCOMP=\"true\"") && strcontains(output.bootstrap_script, "ENABLE_LANDLOCK=\"true\"") && strcontains(output.bootstrap_script, "--label tachyk.dev/node-pool=workers-fsn1 --label tier=compute")
    error_message = "Worker join script must wire --seccomp, --landlock, and --label flags."
  }
}
