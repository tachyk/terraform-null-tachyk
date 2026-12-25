run "bootstrap_supports_addon_manifests" {
  command = plan

  variables {
    control_plane_count = 3
    addon_manifests = {
      "10-example.yaml" = "apiVersion: v1\nkind: ConfigMap\nmetadata:\n  name: example\n"
    }
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "/etc/tachyk/manifests/10-example.yaml")
    error_message = "Root bootstrap must write addon_manifests to /etc/tachyk/manifests on the first control-plane node."
  }

  assert {
    condition     = !strcontains(output.control_plane_user_data[1], "/etc/tachyk/manifests/10-example.yaml") && !strcontains(output.worker_user_data, "/etc/tachyk/manifests/10-example.yaml")
    error_message = "Only the first control-plane node may receive addon manifests."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "--manifests-dir") && strcontains(output.control_plane_user_data[0], "apply -f")
    error_message = "Bootstrap must probe --manifests-dir and fall back to kubectl apply."
  }
}

run "bootstrap_default_has_no_addon_manifests" {
  command = plan

  assert {
    condition     = !strcontains(output.control_plane_user_data[0], "/etc/tachyk/manifests/")
    error_message = "Default bootstrap must not write add-on manifests."
  }
}
