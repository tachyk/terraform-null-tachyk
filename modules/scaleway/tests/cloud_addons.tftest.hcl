mock_provider "scaleway" {
  mock_resource "scaleway_vpc_private_network" {
    defaults = {
      id = "11111111-1111-1111-1111-111111111111"
    }
  }


  mock_resource "scaleway_lb_ip" {
    defaults = {
      id = "33333333-3333-3333-3333-000000000000"
    }
  }

  mock_resource "scaleway_lb" {
    defaults = {
      id = "33333333-3333-3333-3333-000000000001"
    }
  }

  mock_resource "scaleway_instance_ip" {
    defaults = {
      id      = "33333333-3333-3333-3333-000000000002"
      address = "203.0.113.20"
    }
  }

  mock_resource "scaleway_instance_security_group" {
    defaults = {
      id = "33333333-3333-3333-3333-000000000003"
    }
  }

  mock_resource "scaleway_instance_server" {
    defaults = {
      id = "33333333-3333-3333-3333-000000000004"
    }
  }

  mock_resource "scaleway_lb_backend" {
    defaults = {
      id = "33333333-3333-3333-3333-000000000005"
    }
  }

  mock_resource "scaleway_vpc" {
    defaults = {
      id = "22222222-2222-2222-2222-222222222222"
    }
  }
}

run "scaleway_addons_disabled_by_default" {
  command = plan

  variables {
    ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExampleKeyForPlanTestsOnly tachyk-test"
  }

  assert {
    condition     = !strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/")
    error_message = "Default Scaleway clusters must not write add-on manifests."
  }

  assert {
    condition     = !strcontains(join("\n", values(output.addon_manifests)), "scaleway-cloud-controller-manager") && !strcontains(join("\n", values(output.addon_manifests)), "scaleway-csi") && !strcontains(join("\n", values(output.addon_manifests)), "cluster-autoscaler")
    error_message = "Default Scaleway clusters must not include CCM, CSI, or Cluster Autoscaler manifests."
  }
}

run "scaleway_addons_enabled" {
  command = plan

  variables {
    ssh_public_key            = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExampleKeyForPlanTestsOnly tachyk-test"
    enable_ccm                = true
    enable_csi                = true
    enable_cluster_autoscaler = true
    scw_access_key            = "SCWTESTACCESSKEY00"
    scw_secret_key            = "11111111-1111-1111-1111-111111111111"
    project_id                = "22222222-2222-2222-2222-222222222222"
    scw_kapsule_cluster_id    = "33333333-3333-3333-3333-333333333333"
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/10-scaleway-secret.yaml") && strcontains(join("\n", values(output.addon_manifests)), "scaleway-secret")
    error_message = "First control-plane node must receive the scaleway-secret manifest."
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/20-scaleway-ccm.yaml") && strcontains(join("\n", values(output.addon_manifests)), "scaleway/scaleway-cloud-controller-manager")
    error_message = "CCM manifest must be written when enable_ccm is true."
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/30-scaleway-csi.yaml") && strcontains(join("\n", values(output.addon_manifests)), "scw-bssd")
    error_message = "CSI manifest must be written when enable_csi is true."
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/40-scaleway-autoscaler.yaml") && strcontains(join("\n", values(output.addon_manifests)), "--cloud-provider=scaleway")
    error_message = "Cluster Autoscaler manifest must be written when enable_cluster_autoscaler is true."
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "gz+base64")
    error_message = "Add-on manifest files must be written gzip+base64 encoded (cloud-init decodes them) with mode 0600."
  }

  assert {
    condition     = !strcontains(module.bootstrap.control_plane_user_data[1], "/etc/tachyk/manifests/") && !strcontains(module.bootstrap.worker_user_data, "/etc/tachyk/manifests/")
    error_message = "Only the first control-plane node may receive add-on manifests."
  }
}

run "scaleway_ccm_only" {
  command = plan

  variables {
    ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExampleKeyForPlanTestsOnly tachyk-test"
    enable_ccm     = true
    scw_access_key = "SCWTESTACCESSKEY00"
    scw_secret_key = "11111111-1111-1111-1111-111111111111"
    project_id     = "22222222-2222-2222-2222-222222222222"
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/10-scaleway-secret.yaml") && strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/20-scaleway-ccm.yaml")
    error_message = "Enabling only CCM must write the Secret and CCM manifests."
  }

  assert {
    condition     = !strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/30-scaleway-csi.yaml") && !strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/40-scaleway-autoscaler.yaml")
    error_message = "Enabling only CCM must not write CSI or Cluster Autoscaler manifests."
  }
}
