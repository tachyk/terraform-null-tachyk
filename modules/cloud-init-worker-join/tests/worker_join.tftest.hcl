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

run "worker_join_net_proxy_disabled_by_default" {
  command = plan

  variables {
    control_plane_url = "10.0.1.10:7443"
    join_token        = "test-join-token"
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "PROXY_BIND=\"\"") && strcontains(output.bootstrap_script, "PROXY_SERVICE=\"\"")
    error_message = "Default worker join script must leave the tachyk net L4 proxy disabled."
  }
}

run "worker_join_net_proxy_flags" {
  command = plan

  variables {
    control_plane_url = "10.0.1.10:7443"
    join_token        = "test-join-token"
    proxy_bind        = "[::1]:8080"
    proxy_service     = "default/web"
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "PROXY_BIND=\"[::1]:8080\"") && strcontains(output.bootstrap_script, "PROXY_SERVICE=\"default/web\"")
    error_message = "Worker join script must wire proxy_bind and proxy_service."
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "--proxy-bind $${PROXY_BIND}") && strcontains(output.bootstrap_script, "--proxy-service $${PROXY_SERVICE}") && strcontains(output.bootstrap_script, "has_flag \"$${NET_HELP}\" \"--proxy-bind\"")
    error_message = "Worker join script must append --proxy-bind/--proxy-service only when set and supported by the binary."
  }
}

run "image_store_composefs_sets_join_flag" {
  command = plan

  variables {
    control_plane_url = "10.0.1.10:7443"
    image_store       = "composefs"
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "IMAGE_STORE=\"composefs\"") && strcontains(output.bootstrap_script, "--image-store")
    error_message = "Expected IMAGE_STORE=composefs and --image-store in rendered worker-join script."
  }
}

run "worker_join_net_dns_flags" {
  command = plan

  variables {
    control_plane_url = "10.0.1.10:7443"
    join_token        = "test-join-token"
    dns_upstreams     = ["1.1.1.1:53", "[2606:4700:4700::1111]:53"]
    dns_cache_size    = 2048
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "DNS_UPSTREAMS=\"1.1.1.1:53 [2606:4700:4700::1111]:53\"") && strcontains(output.bootstrap_script, "DNS_CACHE_SIZE=\"2048\"")
    error_message = "Worker join script must wire dns_upstreams and dns_cache_size."
  }
}

run "ebpf_lb_and_policy_enabled" {
  command = plan

  variables {
    control_plane_url  = "10.0.1.10:7443"
    enable_ebpf_lb     = true
    enable_ebpf_policy = true
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "ENABLE_EBPF_LB=\"true\"") && strcontains(output.bootstrap_script, "ENABLE_EBPF_POLICY=\"true\"")
    error_message = "Expected ENABLE_EBPF_LB=true and ENABLE_EBPF_POLICY=true in rendered worker-join script."
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "--ebpf-lb") && strcontains(output.bootstrap_script, "--ebpf-policy")
    error_message = "Expected --ebpf-lb and --ebpf-policy flag wiring in rendered worker-join script."
  }
}


run "xdp_nodeport_enabled" {
  command = plan

  variables {
    control_plane_url   = "10.0.1.10:7443"
    enable_xdp_nodeport = true
    xdp_iface           = "eth0"
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "ENABLE_XDP_NODEPORT=\"true\"") && strcontains(output.bootstrap_script, "XDP_IFACE=\"eth0\"")
    error_message = "Expected ENABLE_XDP_NODEPORT=true and XDP_IFACE=eth0 in rendered worker-join script."
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "--xdp-nodeport") && strcontains(output.bootstrap_script, "--xdp-iface")
    error_message = "Expected --xdp-nodeport and --xdp-iface flag wiring in rendered worker-join script."
  }
}

run "worker_join_wg_auto_mesh_flags" {
  command = plan

  variables {
    control_plane_url   = "10.0.1.10:7443"
    join_token          = "test-join-token"
    enable_wg_auto_mesh = true
    enable_wg_relay     = true
    wg_relay_addr       = "203.0.113.10:51821"
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "ENABLE_WG_AUTO_MESH=\"true\"") && strcontains(output.bootstrap_script, "ENABLE_WG_RELAY=\"true\"") && strcontains(output.bootstrap_script, "WG_RELAY_ADDR=\"203.0.113.10:51821\"")
    error_message = "Worker join script must wire WireGuard auto-mesh and relay variables."
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "has_flag \"$${JOIN_HELP}\" \"--wg-auto-mesh\"") && strcontains(output.bootstrap_script, "has_flag \"$${JOIN_HELP}\" \"--wg-relay\"") && strcontains(output.bootstrap_script, "has_flag \"$${JOIN_HELP}\" \"--wg-relay-addr\"")
    error_message = "Worker join script must guard WireGuard auto-mesh flags with has_flag."
  }
}

run "worker_join_local_path_csi_flags" {
  command = plan

  variables {
    control_plane_url  = "10.0.1.10:7443"
    join_token         = "test-join-token"
    enable_local_csi   = false
    local_storage_path = "/srv/tachyk-local-csi"
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "ENABLE_LOCAL_CSI=\"false\"") && strcontains(output.bootstrap_script, "LOCAL_STORAGE_PATH=\"/srv/tachyk-local-csi\"")
    error_message = "Worker join script must wire ENABLE_LOCAL_CSI and LOCAL_STORAGE_PATH."
  }
}

run "mtu_overrides" {
  command = plan

  variables {
    control_plane_url = "10.0.1.10:7443"
    pod_mtu           = 1380
    overlay_mtu       = 1390
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "POD_MTU=\"1380\"") && strcontains(output.bootstrap_script, "OVERLAY_MTU=\"1390\"")
    error_message = "Worker join script must pass explicit MTU overrides."
  }
}

run "mtu_automatic_by_default" {
  command = plan

  variables {
    control_plane_url = "10.0.1.10:7443"
  }

  assert {
    condition     = strcontains(output.bootstrap_script, "POD_MTU=\"\"") && strcontains(output.bootstrap_script, "OVERLAY_MTU=\"\"")
    error_message = "Worker join script must leave MTU automatic by default."
  }
}

