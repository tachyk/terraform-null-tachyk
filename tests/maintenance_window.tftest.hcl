run "maintenance_window_renders_on_first_control_plane" {
  command = plan

  variables {
    control_plane_count = 3
    maintenance_window  = "Sun 02:00-04:00 Europe/Berlin"
    auto_upgrade        = "patch"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "MAINTENANCE_WINDOW=\"Sun 02:00-04:00 Europe/Berlin\"") && strcontains(output.control_plane_user_data[0], "AUTO_UPGRADE=\"patch\"")
    error_message = "Bootstrap must pass maintenance_window and auto_upgrade to the install script."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "tachyk-maintenance.service")
    error_message = "Bootstrap must install the maintenance controller unit."
  }

  assert {
    condition     = !strcontains(output.worker_user_data, "tachyk-maintenance.service")
    error_message = "Workers must not run the maintenance controller."
  }
}

run "maintenance_defaults_are_opt_out" {
  command = plan

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "MAINTENANCE_WINDOW=\"\"") && strcontains(output.control_plane_user_data[0], "AUTO_UPGRADE=\"none\"")
    error_message = "Automatic upgrades must be disabled by default."
  }
}

run "maintenance_rejects_invalid_auto_upgrade" {
  command = plan

  variables {
    auto_upgrade = "major"
  }

  expect_failures = [var.auto_upgrade]
}
