run "node_autoscaler_hetzner_pool" {
  command = plan

  variables {
    api_url       = "http://10.0.0.10:8080"
    interval_secs = 15
    dry_run       = false
    pools = [
      {
        name            = "workers-fsn1"
        provider        = "hetzner"
        min_nodes       = 1
        max_nodes       = 6
        server_type     = "cx23"
        location        = "fsn1"
        join_url        = "10.0.0.10:7443"
        enable_seccomp  = true
        enable_landlock = true
        overlay_mode    = "wireguard"
        labels = {
          tier = "compute"
        }
      }
    ]
  }

  assert {
    condition     = startswith(output.user_data, "#cloud-config")
    error_message = "Node autoscaler output must be valid #cloud-config user-data."
  }

  assert {
    condition     = strcontains(output.node_pools_yaml, "workers-fsn1") && strcontains(output.node_pools_yaml, "enable_seccomp") && strcontains(output.node_pools_yaml, "enable_landlock")
    error_message = "Rendered node-pools.yaml must contain pool name and hardening flags."
  }

  assert {
    condition     = strcontains(output.systemd_unit, "tachyk autoscaler run --config /etc/tachyk/node-pools.yaml --api http://10.0.0.10:8080 --interval-secs 15")
    error_message = "Systemd unit must invoke tachyk autoscaler run with expected flags."
  }
}

run "node_autoscaler_openstack_pool" {
  command = plan

  variables {
    api_url       = "http://10.0.0.10:8080"
    interval_secs = 15
    dry_run       = false
    pools = [
      {
        name                  = "os-workers"
        provider              = "openstack"
        min_nodes             = 1
        max_nodes             = 4
        server_type           = "tachyk.small"
        location              = "nova"
        image                 = "ubuntu-24.04"
        ssh_keys              = ["ops-key"]
        network_ids           = ["f5123fbc-fe93-4285-98e1-bbc25ff4e3af"]
        security_groups       = ["default"]
        server_group_id       = "c956db93-0f4a-4c8a-bbc2-4d6af53c83f7"
        config_drive          = true
        join_url              = "10.0.0.10:7443"
        openstack_clouds_file = "/etc/openstack/clouds.yaml"
        openstack_cloud       = "production"
        openstack_region      = "RegionOne"
      }
    ]
  }

  assert {
    condition     = strcontains(output.node_pools_yaml, "\"provider\": \"openstack\"") && strcontains(output.node_pools_yaml, "f5123fbc-fe93-4285-98e1-bbc25ff4e3af") && strcontains(output.node_pools_yaml, "server_group_id")
    error_message = "Rendered node-pools.yaml must contain OpenStack provider, network UUID, and server_group_id."
  }
}
