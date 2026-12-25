mock_provider "hcloud" {
  mock_resource "hcloud_network" {
    defaults = {
      id = 1001
    }
  }


  mock_resource "hcloud_placement_group" {
    defaults = {
      id = 2000
    }
  }

  mock_resource "hcloud_firewall" {
    defaults = {
      id = 2001
    }
  }

  mock_resource "hcloud_ssh_key" {
    defaults = {
      id = 2002
    }
  }

  mock_resource "hcloud_server" {
    defaults = {
      id = 2003
    }
  }

  mock_resource "hcloud_network_subnet" {
    defaults = {
      id = 2004
    }
  }

  mock_resource "hcloud_load_balancer" {
    defaults = {
      id   = 3001
      ipv4 = "203.0.113.10"
    }
  }
}

run "hcloud_addons_disabled_by_default" {
  command = plan

  variables {
    ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExampleKeyForPlanTestsOnly tachyk-test"
  }

  assert {
    condition     = length(module.bootstrap.control_plane_user_data) == 3
    error_message = "Expected 3 control-plane cloud-init payloads."
  }

  assert {
    condition     = !strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/")
    error_message = "Default Hetzner clusters must not write add-on manifests."
  }

  assert {
    condition     = !strcontains(join("\n", values(output.addon_manifests)), "hcloud-cloud-controller-manager") && !strcontains(join("\n", values(output.addon_manifests)), "hcloud-csi-driver") && !strcontains(join("\n", values(output.addon_manifests)), "cluster-autoscaler")
    error_message = "Default Hetzner clusters must not include CCM, CSI, or Cluster Autoscaler manifests."
  }
}

run "hcloud_addons_enabled" {
  command = plan

  variables {
    ssh_public_key            = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExampleKeyForPlanTestsOnly tachyk-test"
    enable_ccm                = true
    enable_csi                = true
    enable_cluster_autoscaler = true
    worker_min_count          = 2
    worker_max_count          = 6
    hcloud_token              = "test-hcloud-token"
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/10-hcloud-secret.yaml")
    error_message = "First control-plane node must receive the hcloud Secret manifest."
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/20-hcloud-ccm.yaml") && strcontains(join("\n", values(output.addon_manifests)), "hetznercloud/hcloud-cloud-controller-manager:v1.21.0")
    error_message = "CCM manifest must be written when enable_ccm is true."
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/30-hcloud-csi.yaml") && strcontains(join("\n", values(output.addon_manifests)), "hetznercloud/hcloud-csi-driver:v2.11.0") && strcontains(join("\n", values(output.addon_manifests)), "hcloud-volumes")
    error_message = "CSI manifest must be written when enable_csi is true."
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/40-hcloud-autoscaler.yaml") && strcontains(join("\n", values(output.addon_manifests)), "--nodes=2:6:ccx23:fsn1:workers")
    error_message = "Cluster Autoscaler manifest must use worker_min_count and worker_max_count."
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "gz+base64")
    error_message = "Add-on manifest files must be written gzip+base64 encoded (cloud-init decodes them) with mode 0600."
  }

  assert {
    condition     = !strcontains(module.bootstrap.control_plane_user_data[1], "/etc/tachyk/manifests/") && !strcontains(module.bootstrap.worker_user_data, "/etc/tachyk/manifests/")
    error_message = "Only the first control-plane node may receive add-on manifests."
  }

  assert {
    condition     = strcontains(join("\n", values(output.addon_manifests)), "HCLOUD_LOAD_BALANCERS_LOCATION") && strcontains(join("\n", values(output.addon_manifests)), "HCLOUD_NETWORK")
    error_message = "CCM manifest must configure load balancer location and private network."
  }
}

run "hcloud_csi_only" {
  command = plan

  variables {
    ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExampleKeyForPlanTestsOnly tachyk-test"
    enable_csi     = true
    hcloud_token   = "test-hcloud-token"
  }

  assert {
    condition     = strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/10-hcloud-secret.yaml") && strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/30-hcloud-csi.yaml")
    error_message = "Enabling only CSI must write the Secret and CSI manifests."
  }

  assert {
    condition     = !strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/20-hcloud-ccm.yaml") && !strcontains(module.bootstrap.control_plane_user_data[0], "/etc/tachyk/manifests/40-hcloud-autoscaler.yaml")
    error_message = "Enabling only CSI must not write CCM or Cluster Autoscaler manifests."
  }
}
