run "ha_three_node_raft_mtls" {
  command = plan

  variables {
    cluster_name              = "prod-eu"
    tachyk_version            = "0.3.0"
    control_plane_count       = 3
    control_plane_private_ips = ["10.0.1.10", "10.0.1.11", "10.0.1.12"]
    api_endpoint_host         = "10.0.1.5"
    kubeconfig_endpoint_host  = "203.0.113.10"
    overlay_mode              = "vxlan"
    overlay_port              = 4789
    enable_rbac               = true
    enable_audit_log          = true
  }

  assert {
    condition     = length(output.control_plane_user_data) == 3
    error_message = "Expected 3 control-plane cloud-init payloads."
  }

  assert {
    condition     = output.raft_peers == "1=10.0.1.10:7501,2=10.0.1.11:7501,3=10.0.1.12:7501"
    error_message = "Raft peer list format did not match expected id=ip:port list."
  }

  assert {
    condition     = startswith(output.control_plane_user_data[0], "#cloud-config\n")
    error_message = "Control-plane user-data must start with #cloud-config."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "--k8s-tls-client-ca /etc/tachyk/pki/ca.crt")
    error_message = "Control-plane bootstrap must enforce mTLS client CA on :6443 when supported."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "--node-id 1")
    error_message = "First control-plane node must set --node-id 1."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[2], "--node-id 3")
    error_message = "Third control-plane node must set --node-id 3."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "--overlay-mode vxlan")
    error_message = "Agent bootstrap must configure VXLAN overlay when supported."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "tachyk-agent.service") && !strcontains(output.worker_user_data, "tachyk-serve.service")
    error_message = "Worker user-data must include tachyk-agent.service and omit tachyk-serve.service."
  }

  assert {
    condition = (
      strcontains(output.control_plane_user_data[0], "verify-blob") &&
      strcontains(output.worker_user_data, "verify-blob") &&
      strcontains(output.control_plane_user_data[0], "SHA256SUMS.sigstore.json") &&
      strcontains(output.worker_user_data, "SHA256SUMS.sigstore.json")
    )
    error_message = "Control-plane and worker bootstrap scripts must verify the Cosign signature of SHA256SUMS."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "sha256sum -c --ignore-missing SHA256SUMS")
    error_message = "Bootstrap script must verify SHA256SUMS for the downloaded release."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "/etc/tachyk/kubeconfig") && strcontains(output.control_plane_user_data[0], "203.0.113.10")
    error_message = "Control-plane bootstrap must generate /etc/tachyk/kubeconfig pointing to the Load Balancer endpoint."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "crun") && strcontains(output.control_plane_user_data[0], "enp7s0")
    error_message = "Bootstrap must include runtime packages and private NIC netplan DHCP configuration."
  }
}

run "single_node_no_raft" {
  command = plan

  variables {
    cluster_name        = "dev-single"
    control_plane_count = 1
    overlay_mode        = "none"
  }

  assert {
    condition     = length(output.control_plane_user_data) == 1
    error_message = "Expected 1 control-plane payload."
  }

  assert {
    condition     = output.raft_peers == ""
    error_message = "Single-node cluster should have empty raft_peers."
  }

  assert {
    condition     = !strcontains(output.control_plane_user_data[0], "--node-id")
    error_message = "Single-node cluster should not pass --node-id."
  }
}

run "agent_unit_directives_on_separate_lines" {
  command = plan

  variables {
    cluster_name        = "unit-check"
    control_plane_count = 1
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "After=network-online.target tachyk-serve.service\n    Wants=network-online.target\n")
    error_message = "Control-plane tachyk-agent.service must keep After= and Wants= on separate lines."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "After=network-online.target\n    Wants=network-online.target\n")
    error_message = "Worker tachyk-agent.service must keep After= and Wants= on separate lines."
  }

  assert {
    condition     = !strcontains(output.control_plane_user_data[0], "targetWants=") && !strcontains(output.worker_user_data, "targetWants=") && !strcontains(output.control_plane_user_data[0], "targettachyk-serve")
    error_message = "Rendered systemd units must not concatenate directives."
  }
}

run "kernel_hardening_and_ebpf_flags" {
  command = plan

  variables {
    cluster_name            = "hardened-ha"
    control_plane_count     = 1
    enable_pin_cores        = true
    enable_mlock            = true
    enable_landlock         = true
    enable_seccomp          = true
    enable_workload_seccomp = true
    disable_io_uring        = true
    io_uring_net            = "on"
    ktls                    = "auto"
    raft_mtls               = true
    enable_durable_bindings = true
    enable_sockmap          = true
    agent_runtime           = "linux-ns"
    overlay_mode            = "wireguard"
    overlay_port            = 51820
    overlay_interface       = "eth0"
    overlay_wg_key_file     = "/etc/tachyk/wg.key"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENABLE_PIN_CORES=\"true\"") && strcontains(output.control_plane_user_data[0], "ENABLE_LANDLOCK=\"true\"") && strcontains(output.control_plane_user_data[0], "ENABLE_SECCOMP=\"true\"") && strcontains(output.control_plane_user_data[0], "KTLS=\"auto\"") && strcontains(output.control_plane_user_data[0], "RAFT_MTLS=\"true\"")
    error_message = "Control-plane bootstrap must wire Kernel Phase 1-4 hardening flags."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "ENABLE_WORKLOAD_SECCOMP=\"true\"") && strcontains(output.worker_user_data, "ENABLE_SOCKMAP=\"true\"") && strcontains(output.worker_user_data, "AGENT_RUNTIME=\"linux-ns\"")
    error_message = "Worker bootstrap must wire workload seccomp, eBPF sockmap, and agent runtime flags."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "OVERLAY_WG_KEY_FILE=\"/etc/tachyk/wg.key\"") && strcontains(output.worker_user_data, "OVERLAY_INTERFACE=\"eth0\"")
    error_message = "Worker bootstrap must wire overlay interface and WireGuard key file flags."
  }
}

run "byo_cni_external_flags_render" {
  command = plan

  variables {
    cluster_name        = "byo-cni-test"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
    cni_mode            = "external"
    cni_conf_dir        = "/etc/cni/net.d"
    cni_bin_dir         = "/opt/cni/bin"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "CNI_MODE=\"external\"") && strcontains(output.control_plane_user_data[0], "--cni $${CNI_MODE}")
    error_message = "Control-plane bootstrap must wire --cni=external flags."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "CNI_MODE=\"external\"") && strcontains(output.worker_user_data, "CNI_CONF_DIR=\"/etc/cni/net.d\"") && strcontains(output.worker_user_data, "CNI_BIN_DIR=\"/opt/cni/bin\"")
    error_message = "Worker bootstrap must wire --cni, --cni-conf-dir, and --cni-bin-dir flags."
  }
}

run "net_proxy_disabled_by_default" {
  command = plan

  variables {
    cluster_name        = "proxy-default"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "PROXY_BIND=\"\"") && strcontains(output.control_plane_user_data[0], "PROXY_SERVICE=\"\"") && strcontains(output.worker_user_data, "PROXY_BIND=\"\"") && strcontains(output.worker_user_data, "PROXY_SERVICE=\"\"")
    error_message = "Default bootstrap must leave the tachyk net L4 proxy disabled (empty proxy_bind and proxy_service)."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "--proxy-bind $${PROXY_BIND}") && strcontains(output.worker_user_data, "--proxy-service $${PROXY_SERVICE}")
    error_message = "Bootstrap must guard optional --proxy-bind and --proxy-service flags behind non-empty checks."
  }
}

run "net_proxy_bind_and_service_render" {
  command = plan

  variables {
    cluster_name        = "proxy-enabled"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
    proxy_bind          = "127.0.0.1:8080"
    proxy_service       = "default/web"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "PROXY_BIND=\"127.0.0.1:8080\"") && strcontains(output.control_plane_user_data[0], "PROXY_SERVICE=\"default/web\"")
    error_message = "Control-plane bootstrap must wire proxy_bind and proxy_service into tachyk-net.service."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "PROXY_BIND=\"127.0.0.1:8080\"") && strcontains(output.worker_user_data, "PROXY_SERVICE=\"default/web\"")
    error_message = "Worker bootstrap must wire proxy_bind and proxy_service into tachyk-net.service."
  }
}

run "net_proxy_service_only_render" {
  command = plan

  variables {
    cluster_name        = "proxy-service-only"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
    proxy_service       = "kube-system/api"
  }

  assert {
    condition     = strcontains(output.worker_user_data, "PROXY_BIND=\"\"") && strcontains(output.worker_user_data, "PROXY_SERVICE=\"kube-system/api\"")
    error_message = "Setting only proxy_service must not force a proxy_bind value; tachyk net defaults the bind to 127.0.0.1:8080."
  }
}

run "net_proxy_bind_rejects_invalid_address" {
  command = plan

  variables {
    cluster_name      = "proxy-invalid"
    api_endpoint_host = "10.0.1.10"
    proxy_bind        = "127.0.0.1; rm -rf /"
  }

  expect_failures = [var.proxy_bind]
}

run "net_proxy_service_rejects_invalid_target" {
  command = plan

  variables {
    cluster_name      = "proxy-invalid"
    api_endpoint_host = "10.0.1.10"
    proxy_service     = "default web"
  }

  expect_failures = [var.proxy_service]
}

run "image_store_composefs_sets_flag" {
  command = plan

  variables {
    cluster_name        = "image-store-test"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
    image_store         = "composefs"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "IMAGE_STORE=\"composefs\"") && strcontains(output.control_plane_user_data[0], "--image-store")
    error_message = "Control-plane bootstrap must wire image_store into tachyk-agent.service."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "IMAGE_STORE=\"composefs\"") && strcontains(output.worker_user_data, "--image-store")
    error_message = "Worker bootstrap must wire image_store into tachyk-agent.service."
  }
}

run "image_store_rejects_invalid_driver" {
  command = plan

  variables {
    cluster_name      = "image-store-invalid"
    api_endpoint_host = "10.0.1.10"
    image_store       = "zfs"
  }

  expect_failures = [var.image_store]
}

run "net_dns_upstreams_and_cache_size_render" {
  command = plan

  variables {
    cluster_name        = "dns-custom"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
    dns_upstreams       = ["1.1.1.1:53", "8.8.8.8:53"]
    dns_cache_size      = 8192
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "DNS_UPSTREAMS=\"1.1.1.1:53 8.8.8.8:53\"") && strcontains(output.control_plane_user_data[0], "DNS_CACHE_SIZE=\"8192\"")
    error_message = "Control-plane bootstrap must wire dns_upstreams and dns_cache_size into tachyk-net.service."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "DNS_UPSTREAMS=\"1.1.1.1:53 8.8.8.8:53\"") && strcontains(output.worker_user_data, "--dns-upstream") && strcontains(output.worker_user_data, "--dns-cache-size")
    error_message = "Worker bootstrap must wire --dns-upstream and --dns-cache-size flags."
  }
}

run "net_dns_upstreams_rejects_invalid_address" {
  command = plan

  variables {
    cluster_name      = "dns-invalid"
    api_endpoint_host = "10.0.1.10"
    dns_upstreams     = ["1.1.1.1; rm -rf /"]
  }

  expect_failures = [var.dns_upstreams]
}

run "gateway_api_and_acme_tls_flags_render" {
  command = plan

  variables {
    cluster_name        = "gw-acme"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
    gateway_bind        = "0.0.0.0:80"
    gateway_https_bind  = "0.0.0.0:443"
    acme_email          = "ops@example.com"
    acme_staging        = true
    acme_domains        = ["app.example.com", "api.example.com"]
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "GATEWAY_BIND=\"0.0.0.0:80\"") && strcontains(output.control_plane_user_data[0], "GATEWAY_HTTPS_BIND=\"0.0.0.0:443\"") && strcontains(output.control_plane_user_data[0], "ACME_EMAIL=\"ops@example.com\"") && strcontains(output.control_plane_user_data[0], "ACME_STAGING=\"true\"") && strcontains(output.control_plane_user_data[0], "ACME_DOMAINS=\"app.example.com,api.example.com\"") && strcontains(output.control_plane_user_data[0], "--gateway-bind") && strcontains(output.control_plane_user_data[0], "--gateway-https-bind") && strcontains(output.control_plane_user_data[0], "--acme-staging")
    error_message = "Control-plane bootstrap must wire Gateway API and ACME TLS flags into tachyk serve."
  }
}

run "gateway_bind_rejects_invalid_address" {
  command = plan

  variables {
    cluster_name      = "gw-invalid"
    api_endpoint_host = "10.0.1.10"
    gateway_bind      = "0.0.0.0:80; id"
  }

  expect_failures = [var.gateway_bind]
}

run "acme_domains_rejects_invalid_hostname" {
  command = plan

  variables {
    cluster_name      = "acme-invalid"
    api_endpoint_host = "10.0.1.10"
    acme_domains      = ["not a valid domain"]
  }

  expect_failures = [var.acme_domains]
}

run "ebpf_lb_and_policy_flags_render" {
  command = plan

  variables {
    cluster_name        = "test-ebpf"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
    enable_ebpf_lb      = true
    enable_ebpf_policy  = true
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENABLE_EBPF_LB=\"true\"") && strcontains(output.control_plane_user_data[0], "ENABLE_EBPF_POLICY=\"true\"")
    error_message = "Expected ENABLE_EBPF_LB=true and ENABLE_EBPF_POLICY=true in control-plane bootstrap script."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "--ebpf-lb") && strcontains(output.worker_user_data, "--ebpf-policy")
    error_message = "Expected --ebpf-lb and --ebpf-policy wiring in worker bootstrap script."
  }
}


run "xdp_nodeport_flags_render" {
  command = plan

  variables {
    cluster_name        = "test-xdp"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
    enable_xdp_nodeport = true
    xdp_iface           = "eth0"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENABLE_XDP_NODEPORT=\"true\"") && strcontains(output.control_plane_user_data[0], "XDP_IFACE=\"eth0\"")
    error_message = "Expected ENABLE_XDP_NODEPORT=true and XDP_IFACE=eth0 in control-plane bootstrap script."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "--xdp-nodeport") && strcontains(output.worker_user_data, "--xdp-iface")
    error_message = "Expected --xdp-nodeport and --xdp-iface wiring in worker bootstrap script."
  }
}

run "wg_auto_mesh_disabled_by_default" {
  command = plan

  variables {
    cluster_name        = "wg-mesh-default"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENABLE_WG_AUTO_MESH=\"false\"") && strcontains(output.control_plane_user_data[0], "ENABLE_WG_RELAY=\"false\"") && strcontains(output.control_plane_user_data[0], "WG_RELAY_ADDR=\"\"")
    error_message = "WireGuard auto-mesh and relay must be disabled by default on control-plane bootstrap."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "ENABLE_WG_AUTO_MESH=\"false\"") && strcontains(output.worker_user_data, "ENABLE_WG_RELAY=\"false\"") && strcontains(output.worker_user_data, "WG_RELAY_ADDR=\"\"")
    error_message = "WireGuard auto-mesh and relay must be disabled by default on worker bootstrap."
  }
}

run "wg_auto_mesh_and_relay_opt_in" {
  command = plan

  variables {
    cluster_name        = "wg-mesh-opt-in"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
    enable_wg_auto_mesh = true
    enable_wg_relay     = true
    wg_relay_addr       = "0.0.0.0:51821"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENABLE_WG_AUTO_MESH=\"true\"") && strcontains(output.control_plane_user_data[0], "ENABLE_WG_RELAY=\"true\"") && strcontains(output.control_plane_user_data[0], "WG_RELAY_ADDR=\"0.0.0.0:51821\"")
    error_message = "Control-plane bootstrap must wire enable_wg_auto_mesh, enable_wg_relay, and wg_relay_addr."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "ENABLE_WG_AUTO_MESH=\"true\"") && strcontains(output.worker_user_data, "ENABLE_WG_RELAY=\"true\"") && strcontains(output.worker_user_data, "WG_RELAY_ADDR=\"0.0.0.0:51821\"")
    error_message = "Worker bootstrap must wire enable_wg_auto_mesh, enable_wg_relay, and wg_relay_addr."
  }
}

run "wg_relay_addr_rejects_shell_metacharacters" {
  command = plan

  variables {
    cluster_name      = "wg-mesh-invalid"
    api_endpoint_host = "10.0.1.10"
    wg_relay_addr     = "0.0.0.0:51821; id"
  }

  expect_failures = [var.wg_relay_addr]
}

run "secrets_encryption_flags_render" {
  command = plan

  variables {
    cluster_name                = "sec-enc"
    api_endpoint_host           = "10.0.1.10"
    control_plane_count         = 1
    encryption_provider_config  = "/etc/tachyk/encryption-config.yaml"
    secrets_encryption_key_file = "/etc/tachyk/secrets-kek-v1.key"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENCRYPTION_PROVIDER_CONFIG=\"/etc/tachyk/encryption-config.yaml\"") && strcontains(output.control_plane_user_data[0], "SECRETS_ENCRYPTION_KEY_FILE=\"/etc/tachyk/secrets-kek-v1.key\"") && strcontains(output.control_plane_user_data[0], "--encryption-provider-config") && strcontains(output.control_plane_user_data[0], "--secrets-encryption-key-file")
    error_message = "Control-plane bootstrap must wire Secrets encryption flags into tachyk serve."
  }
}

run "secrets_encryption_config_rejects_shell_metacharacters" {
  command = plan

  variables {
    cluster_name               = "sec-enc-invalid"
    api_endpoint_host          = "10.0.1.10"
    encryption_provider_config = "/etc/tachyk/enc.yaml; id"
  }

  expect_failures = [var.encryption_provider_config]
}

run "oidc_sso_rbac_flags_render" {
  command = plan

  variables {
    cluster_name         = "oidc-prod"
    control_plane_count  = 1
    oidc_issuer_url      = "https://idp.example.com/realms/platform"
    oidc_client_id       = "tachyk-kubectl"
    oidc_username_claim  = "email"
    oidc_username_prefix = "oidc:"
    oidc_groups_claim    = "groups"
    oidc_groups_prefix   = "oidc:"
    oidc_required_claims = ["tenant=acme", "env=prod"]
    oidc_ca_file         = "/etc/tachyk/idp-ca.pem"
  }

  assert {
    condition = (
      strcontains(output.control_plane_user_data[0], "OIDC_ISSUER_URL=\"https://idp.example.com/realms/platform\"") &&
      strcontains(output.control_plane_user_data[0], "OIDC_CLIENT_ID=\"tachyk-kubectl\"") &&
      strcontains(output.control_plane_user_data[0], "OIDC_USERNAME_CLAIM=\"email\"") &&
      strcontains(output.control_plane_user_data[0], "OIDC_USERNAME_PREFIX=\"oidc:\"") &&
      strcontains(output.control_plane_user_data[0], "OIDC_GROUPS_CLAIM=\"groups\"") &&
      strcontains(output.control_plane_user_data[0], "OIDC_GROUPS_PREFIX=\"oidc:\"") &&
      strcontains(output.control_plane_user_data[0], "OIDC_CA_FILE=\"/etc/tachyk/idp-ca.pem\"") &&
      strcontains(output.control_plane_user_data[0], "--oidc-required-claim tenant=acme") &&
      strcontains(output.control_plane_user_data[0], "--oidc-required-claim env=prod")
    )
    error_message = "Control-plane bootstrap must wire all OIDC / SSO CLI flags."
  }
}

run "registry_mirror_flags_render" {
  command = plan

  variables {
    cluster_name                    = "registry-mirror-test"
    api_endpoint_host               = "10.0.1.10"
    control_plane_count             = 1
    registry_mirror                 = "http://10.0.1.10:5000"
    enable_registry_mirror          = true
    registry_mirror_bind            = "0.0.0.0:5000"
    registry_mirror_cache_dir       = "/var/lib/tachyk/registry-cache"
    registry_mirror_max_cache_bytes = 21474836480
    registry_mirror_upstreams       = ["docker.io=https://registry-1.docker.io", "ghcr.io=https://ghcr.io"]
    registry_mirror_offline         = true
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENABLE_REGISTRY_MIRROR=\"true\"") && strcontains(output.control_plane_user_data[0], "tachyk-registry.service") && strcontains(output.control_plane_user_data[0], "REGISTRY_MIRROR_OFFLINE=\"true\"")
    error_message = "Control-plane bootstrap must wire tachyk-registry.service and registry mirror flags."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "REGISTRY_MIRROR=\"http://10.0.1.10:5000\"") && strcontains(output.worker_user_data, "--registry-mirror")
    error_message = "Worker bootstrap must wire --registry-mirror into tachyk-agent.service."
  }
}

run "registry_mirror_rejects_invalid_url" {
  command = plan

  variables {
    cluster_name      = "registry-mirror-invalid"
    api_endpoint_host = "10.0.1.10"
    registry_mirror   = "ftp://bad-scheme:5000"
  }

  expect_failures = [var.registry_mirror]
}

run "s3_encrypted_backup_flags_render" {
  command = plan

  variables {
    cluster_name                  = "s3-backup-test"
    api_endpoint_host             = "10.0.1.10"
    control_plane_count           = 1
    s3_backup_endpoint            = "https://fsn1.your-objectstorage.com"
    s3_backup_bucket              = "tachyk-dr"
    s3_backup_region              = "fsn1"
    s3_backup_prefix              = "prod-cluster"
    s3_backup_interval            = "1h"
    s3_backup_retention           = 48
    s3_backup_encryption_key_file = "/etc/tachyk/backup.key"
    s3_credentials_file           = "/etc/tachyk/s3-creds.json"
    s3_backup_ca_file             = "/etc/tachyk/s3-ca.pem"
  }

  assert {
    condition = (
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_ENDPOINT=\"https://fsn1.your-objectstorage.com\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_BUCKET=\"tachyk-dr\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_REGION=\"fsn1\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_PREFIX=\"prod-cluster\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_INTERVAL=\"1h\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_RETENTION=\"48\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_ENCRYPTION_KEY_FILE=\"/etc/tachyk/backup.key\"") &&
      strcontains(output.control_plane_user_data[0], "S3_CREDENTIALS_FILE=\"/etc/tachyk/s3-creds.json\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_CA_FILE=\"/etc/tachyk/s3-ca.pem\"") &&
      strcontains(output.control_plane_user_data[0], "--s3-backup-ca-file") &&
      strcontains(output.control_plane_user_data[0], "--s3-backup-bucket") &&
      strcontains(output.control_plane_user_data[0], "--s3-backup-encryption-key-file")
    )
    error_message = "Control-plane bootstrap must wire all scheduled S3 encrypted backup flags."
  }
}

run "s3_backup_tiered_retention_and_object_lock" {
  command = plan

  variables {
    cluster_name               = "s3-backup-tiered-test"
    api_endpoint_host          = "10.0.1.10"
    control_plane_count        = 1
    s3_backup_bucket           = "tachyk-dr"
    s3_backup_interval         = "1h"
    s3_backup_keep_last        = 3
    s3_backup_keep_hourly      = 24
    s3_backup_keep_daily       = 7
    s3_backup_keep_weekly      = 4
    s3_backup_object_lock_days = 30
    s3_backup_object_lock_mode = "COMPLIANCE"
  }

  assert {
    condition = (
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_KEEP_LAST=\"3\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_KEEP_HOURLY=\"24\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_KEEP_DAILY=\"7\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_KEEP_WEEKLY=\"4\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_OBJECT_LOCK_DAYS=\"30\"") &&
      strcontains(output.control_plane_user_data[0], "S3_BACKUP_OBJECT_LOCK_MODE=\"COMPLIANCE\"") &&
      strcontains(output.control_plane_user_data[0], "--s3-backup-keep-daily") &&
      strcontains(output.control_plane_user_data[0], "--s3-backup-object-lock-days")
    )
    error_message = "Control-plane bootstrap must wire tiered retention and Object Lock flags for scheduled S3 backups."
  }
}

run "s3_backup_rejects_invalid_object_lock_mode" {
  command = plan

  variables {
    cluster_name               = "s3-backup-lock-mode-test"
    api_endpoint_host          = "10.0.1.10"
    control_plane_count        = 1
    s3_backup_object_lock_mode = "WORM"
  }

  expect_failures = [var.s3_backup_object_lock_mode]
}

run "s3_backup_rejects_invalid_endpoint" {
  command = plan

  variables {
    cluster_name       = "s3-backup-invalid"
    api_endpoint_host  = "10.0.1.10"
    s3_backup_endpoint = "s3://not-an-http-url"
  }

  expect_failures = [var.s3_backup_endpoint]
}

run "multi_tenancy_isolation_flag_renders" {
  command = plan

  variables {
    cluster_name            = "mt-isolation-test"
    api_endpoint_host       = "10.0.1.10"
    control_plane_count     = 1
    multi_tenancy_isolation = true
  }

  assert {
    condition = (
      strcontains(output.control_plane_user_data[0], "MULTI_TENANCY_ISOLATION=\"true\"") &&
      strcontains(output.control_plane_user_data[0], "--multi-tenancy-isolation")
    )
    error_message = "Control-plane bootstrap must wire --multi-tenancy-isolation when multi_tenancy_isolation = true."
  }
}

run "local_path_csi_defaults_and_override" {
  command = plan

  variables {
    cluster_name        = "storage-test"
    tachyk_version      = "0.3.0"
    control_plane_count = 1
    api_endpoint_host   = "10.0.1.10"
    enable_local_csi    = false
    local_storage_path  = "/mnt/nvme/tachyk-csi"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENABLE_LOCAL_CSI=\"false\"") && strcontains(output.control_plane_user_data[0], "LOCAL_STORAGE_PATH=\"/mnt/nvme/tachyk-csi\"")
    error_message = "Control-plane user-data must wire ENABLE_LOCAL_CSI and LOCAL_STORAGE_PATH."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "ENABLE_LOCAL_CSI=\"false\"") && strcontains(output.worker_user_data, "LOCAL_STORAGE_PATH=\"/mnt/nvme/tachyk-csi\"")
    error_message = "Worker user-data must wire ENABLE_LOCAL_CSI and LOCAL_STORAGE_PATH."
  }
}

run "siem_audit_streaming_flags_render" {
  command = plan

  variables {
    cluster_name        = "siem-audit-test"
    api_endpoint_host   = "10.0.1.20"
    control_plane_count = 1
    audit_webhook_url   = "https://siem.example.com/k8s/audit"
    audit_otlp_endpoint = "https://otel.example.com:4318"
    audit_s3_bucket     = "cluster-audit-archive"
    audit_s3_endpoint   = "https://s3.fr-par.scw.cloud"
    audit_s3_region     = "fr-par"
    audit_s3_prefix     = "prod/audit"
    audit_policy_file   = "/etc/tachyk/audit-policy.yaml"
  }

  assert {
    condition = (
      strcontains(output.control_plane_user_data[0], "AUDIT_WEBHOOK_URL=\"https://siem.example.com/k8s/audit\"") &&
      strcontains(output.control_plane_user_data[0], "AUDIT_OTLP_ENDPOINT=\"https://otel.example.com:4318\"") &&
      strcontains(output.control_plane_user_data[0], "AUDIT_S3_BUCKET=\"cluster-audit-archive\"") &&
      strcontains(output.control_plane_user_data[0], "AUDIT_S3_ENDPOINT=\"https://s3.fr-par.scw.cloud\"") &&
      strcontains(output.control_plane_user_data[0], "AUDIT_S3_REGION=\"fr-par\"") &&
      strcontains(output.control_plane_user_data[0], "AUDIT_S3_PREFIX=\"prod/audit\"") &&
      strcontains(output.control_plane_user_data[0], "AUDIT_POLICY_FILE=\"/etc/tachyk/audit-policy.yaml\"") &&
      strcontains(output.control_plane_user_data[0], "--audit-webhook-url") &&
      strcontains(output.control_plane_user_data[0], "--audit-otlp-endpoint") &&
      strcontains(output.control_plane_user_data[0], "--audit-s3-bucket") &&
      strcontains(output.control_plane_user_data[0], "--audit-policy-file")
    )
    error_message = "Control-plane bootstrap must wire all SIEM audit streaming flags."
  }
}

run "siem_audit_rejects_invalid_webhook_url" {
  command = plan

  variables {
    cluster_name      = "siem-audit-invalid"
    api_endpoint_host = "10.0.1.20"
    audit_webhook_url = "ftp://invalid.example.com/audit"
  }

  expect_failures = [var.audit_webhook_url]
}

run "spiffe_pod_mtls_flags_render" {
  command = plan

  variables {
    cluster_name        = "spiffe-mtls-test"
    api_endpoint_host   = "10.0.1.30"
    control_plane_count = 1
    spiffe_trust_domain = "prod.example"
    spiffe_svid_ttl     = "30m"
    enable_pod_mtls     = true
  }

  assert {
    condition = (
      strcontains(output.control_plane_user_data[0], "SPIFFE_TRUST_DOMAIN=\"prod.example\"") &&
      strcontains(output.control_plane_user_data[0], "SPIFFE_SVID_TTL=\"30m\"") &&
      strcontains(output.control_plane_user_data[0], "ENABLE_POD_MTLS=\"true\"") &&
      strcontains(output.control_plane_user_data[0], "--spiffe-trust-domain") &&
      strcontains(output.control_plane_user_data[0], "--spiffe-svid-ttl") &&
      strcontains(output.control_plane_user_data[0], "--enable-pod-mtls")
    )
    error_message = "Control-plane user-data must render SPIFFE pod mTLS variables and serve flags."
  }
}
run "gpu_cdi_defaults_enabled" {
  command = plan

  variables {
    cluster_name        = "gpu-default"
    api_endpoint_host   = "10.0.1.10"
    control_plane_count = 1
  }

  assert {
    condition     = strcontains(output.worker_user_data, "ENABLE_GPU_CDI=\"true\"") && strcontains(output.worker_user_data, "GPU_TIME_SLICING_REPLICAS=\"1\"")
    error_message = "Expected zero-config NVIDIA CDI enabled by default with 1 replica."
  }
}

run "gpu_cdi_custom_dir_and_time_slicing" {
  command = plan

  variables {
    cluster_name              = "gpu-custom"
    api_endpoint_host         = "10.0.1.10"
    control_plane_count       = 1
    enable_gpu_cdi            = true
    gpu_cdi_dir               = "/etc/cdi,/var/run/cdi"
    gpu_time_slicing_replicas = 4
  }

  assert {
    condition     = strcontains(output.worker_user_data, "GPU_CDI_DIR=\"/etc/cdi,/var/run/cdi\"") && strcontains(output.worker_user_data, "GPU_TIME_SLICING_REPLICAS=\"4\"") && strcontains(output.worker_user_data, "--gpu-time-slicing-replicas")
    error_message = "Expected custom GPU CDI directory and time-slicing replicas in worker bootstrap script."
  }
}

run "gpu_time_slicing_rejects_zero" {
  command = plan

  variables {
    cluster_name              = "gpu-invalid"
    api_endpoint_host         = "10.0.1.10"
    gpu_time_slicing_replicas = 0
  }

  expect_failures = [var.gpu_time_slicing_replicas]
}

run "node_problem_detector_and_auto_remediation" {
  command = plan

  variables {
    cluster_name                  = "npd-remediate"
    tachyk_version                = "0.3.0"
    control_plane_count           = 1
    control_plane_private_ips     = ["10.0.4.10"]
    api_endpoint_host             = "10.0.4.10"
    node_problem_detector         = true
    npd_interval_secs             = 15
    npd_disk_pressure_pct         = 80
    npd_memory_pressure_pct       = 88
    npd_pid_pressure_pct          = 82
    npd_oom_burst_threshold       = 2
    auto_remediation              = true
    remediation_max_unavailable   = "25%"
    remediation_cooldown          = "5m"
    remediation_heartbeat_timeout = "45s"
    remediation_drain_grace_secs  = 20
    remediation_provider          = "hetzner"
    remediation_webhook           = "https://ops.example.com/tachyk/replace"
    remediation_dry_run           = true
    remediation_max_unhealthy     = "40%"
    remediation_probe_target      = "probe.example.internal:443"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "NODE_PROBLEM_DETECTOR=\"true\"")
    error_message = "Expected NODE_PROBLEM_DETECTOR=true in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "AUTO_REMEDIATION=\"true\"")
    error_message = "Expected AUTO_REMEDIATION=true in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "REMEDIATION_MAX_UNAVAILABLE=\"25%\"")
    error_message = "Expected REMEDIATION_MAX_UNAVAILABLE=25% in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "REMEDIATION_MAX_UNHEALTHY=\"40%\"")
    error_message = "Expected REMEDIATION_MAX_UNHEALTHY=40% in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "REMEDIATION_PROBE_TARGET=\"probe.example.internal:443\"")
    error_message = "Expected REMEDIATION_PROBE_TARGET=probe.example.internal:443 in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "REMEDIATION_PROVIDER=\"hetzner\"")
    error_message = "Expected REMEDIATION_PROVIDER=hetzner in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "--remediation-dry-run")
    error_message = "Expected --remediation-dry-run flag in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "NPD_INTERVAL_SECS=\"15\"")
    error_message = "Expected NPD_INTERVAL_SECS=15 in worker user-data."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "NPD_DISK_PRESSURE_PCT=\"80\"")
    error_message = "Expected NPD_DISK_PRESSURE_PCT=80 in worker user-data."
  }
}

run "mtu_overrides_render" {
  command = plan

  variables {
    cluster_name        = "mtu-test"
    control_plane_count = 1
    overlay_mode        = "vxlan"
    pod_mtu             = 1380
    overlay_mtu         = 1390
  }

  assert {
    condition     = strcontains(output.worker_user_data, "POD_MTU=\"1380\"") && strcontains(output.worker_user_data, "OVERLAY_MTU=\"1390\"") && strcontains(output.worker_user_data, "--pod-mtu") && strcontains(output.worker_user_data, "--overlay-mtu")
    error_message = "Worker bootstrap must pass explicit MTU overrides."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "POD_MTU=\"1380\"") && strcontains(output.control_plane_user_data[0], "OVERLAY_MTU=\"1390\"")
    error_message = "Control-plane bootstrap must pass explicit MTU overrides."
  }
}

run "mtu_override_invalid" {
  command = plan

  variables {
    cluster_name = "mtu-invalid"
    pod_mtu      = 67
  }

  expect_failures = [var.pod_mtu]
}

run "openstack_cloud_provider_flags" {
  command = plan

  variables {
    cluster_name          = "os-test"
    control_plane_ips     = ["10.0.0.10"]
    worker_ips            = ["10.0.0.11"]
    cloud_provider        = "openstack"
    openstack_clouds_file = "/etc/openstack/clouds.yaml"
    openstack_cloud       = "production"
    openstack_region      = "RegionOne"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "CLOUD_PROVIDER=\"openstack\"")
    error_message = "Expected CLOUD_PROVIDER=openstack in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "OPENSTACK_CLOUDS_FILE=\"/etc/openstack/clouds.yaml\"")
    error_message = "Expected OPENSTACK_CLOUDS_FILE in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "OPENSTACK_CLOUD=\"production\"")
    error_message = "Expected OPENSTACK_CLOUD in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "OPENSTACK_REGION=\"RegionOne\"")
    error_message = "Expected OPENSTACK_REGION in control-plane user-data."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "CLOUD_PROVIDER=\"openstack\"")
    error_message = "Expected CLOUD_PROVIDER=openstack in worker user-data."
  }
}
run "failure_domains_render_per_control_plane_and_worker_pool" {
  command = plan

  variables {
    cluster_name                  = "fd-ha"
    tachyk_version                = "0.5.1"
    control_plane_count           = 3
    control_plane_private_ips     = ["10.0.5.10", "10.0.5.11", "10.0.5.12"]
    api_endpoint_host             = "10.0.5.10"
    control_plane_failure_domains = ["zone-a", "zone-b", "zone-c"]
    worker_failure_domain         = "zone-a"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "FAILURE_DOMAIN=\"zone-a\"") && strcontains(output.control_plane_user_data[1], "FAILURE_DOMAIN=\"zone-b\"") && strcontains(output.control_plane_user_data[2], "FAILURE_DOMAIN=\"zone-c\"")
    error_message = "Each control-plane bootstrap must carry its own failure domain."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "--failure-domain $${FAILURE_DOMAIN}")
    error_message = "Bootstrap must pass --failure-domain to tachyk serve and tachyk agent when supported."
  }

  assert {
    condition     = strcontains(output.worker_user_data, "FAILURE_DOMAIN=\"zone-a\"")
    error_message = "Worker bootstrap must carry worker_failure_domain."
  }
}

run "failure_domains_default_to_unset" {
  command = plan

  variables {
    cluster_name              = "fd-default"
    tachyk_version            = "0.5.1"
    control_plane_count       = 1
    control_plane_private_ips = ["10.0.6.10"]
    api_endpoint_host         = "10.0.6.10"
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "FAILURE_DOMAIN=\"\"") && strcontains(output.worker_user_data, "FAILURE_DOMAIN=\"\"")
    error_message = "Failure domains must default to empty."
  }
}

run "failure_domains_reject_count_mismatch" {
  command = plan

  variables {
    cluster_name                  = "fd-mismatch"
    tachyk_version                = "0.5.1"
    control_plane_count           = 3
    control_plane_private_ips     = ["10.0.7.10", "10.0.7.11", "10.0.7.12"]
    api_endpoint_host             = "10.0.7.10"
    control_plane_failure_domains = ["zone-a", "zone-b"]
  }

  expect_failures = [var.control_plane_failure_domains]
}

run "k8s_http_auth_hardening_defaults" {
  command = plan

  variables {
    cluster_name        = "sec-defaults"
    control_plane_count = 1
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENABLE_RBAC=\"true\"") && strcontains(output.control_plane_user_data[0], "K8S_TRUST_PROXY_HEADERS=\"false\"") && strcontains(output.control_plane_user_data[0], "INSECURE_CLEARTEXT_HTTP=\"false\"")
    error_message = "Control-plane bootstrap must default to RBAC enabled, proxy header trust disabled, and cleartext HTTP disabled."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "--tls-client-ca /etc/tachyk/pki/ca.crt")
    error_message = "Control-plane bootstrap must pass --tls-client-ca when mTLS is supported."
  }
}

run "secrets_encryption_default" {
  command = plan

  variables {
    cluster_name        = "secrets-default"
    control_plane_count = 1
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "INSECURE_PLAINTEXT_SECRETS=\"false\"")
    error_message = "Control-plane bootstrap must keep Secrets encryption at rest enabled by default."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "--insecure-plaintext-secrets")
    error_message = "Control-plane bootstrap must include the guarded explicit plaintext opt-out."
  }
}

run "secrets_encryption_plaintext_opt_out" {
  command = plan

  variables {
    cluster_name               = "secrets-plaintext"
    control_plane_count        = 1
    insecure_plaintext_secrets = true
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "INSECURE_PLAINTEXT_SECRETS=\"true\"")
    error_message = "Explicit insecure_plaintext_secrets must pass through to control-plane bootstrap."
  }
}

run "secrets_encryption_rejects_key_file_conflict" {
  command = plan

  variables {
    cluster_name                = "secrets-conflict-key"
    control_plane_count         = 1
    insecure_plaintext_secrets  = true
    secrets_encryption_key_file = "/etc/tachyk/secrets.key"
  }

  expect_failures = [var.insecure_plaintext_secrets]
}

run "secrets_encryption_rejects_provider_conflict" {
  command = plan

  variables {
    cluster_name               = "secrets-conflict-provider"
    control_plane_count        = 1
    insecure_plaintext_secrets = true
    encryption_provider_config = "/etc/tachyk/encryption.yaml"
  }

  expect_failures = [var.insecure_plaintext_secrets]
}

run "raft_mtls_default_on_multi_member_cluster" {
  command = plan

  variables {
    cluster_name              = "raft-defaults"
    control_plane_count       = 3
    control_plane_private_ips = ["10.0.1.10", "10.0.1.11", "10.0.1.12"]
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "RAFT_MTLS=\"true\"") && strcontains(output.control_plane_user_data[0], "INSECURE_RAFT_PLAINTEXT=\"false\"")
    error_message = "Multi-member control planes must enable Raft mutual TLS by default and keep plaintext opt-in disabled."
  }
}

run "raft_plaintext_opt_in_is_explicit" {
  command = plan

  variables {
    cluster_name              = "raft-isolated"
    control_plane_count       = 3
    control_plane_private_ips = ["10.0.1.10", "10.0.1.11", "10.0.1.12"]
    raft_mtls                 = false
    insecure_raft_plaintext   = true
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "RAFT_MTLS=\"false\"") && strcontains(output.control_plane_user_data[0], "INSECURE_RAFT_PLAINTEXT=\"true\"") && strcontains(output.control_plane_user_data[0], "--insecure-raft-plaintext")
    error_message = "Plaintext Raft peer RPCs must require the explicit insecure_raft_plaintext opt-in."
  }
}

run "kernel_security_defaults_render" {
  command = plan

  variables {
    cluster_name        = "kernel-security-defaults"
    control_plane_count = 1
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENABLE_IO_URING=\"false\"") && strcontains(output.control_plane_user_data[0], "HOST_FIREWALL=\"false\"") && strcontains(output.control_plane_user_data[0], "STRICT_KERNEL=\"false\"")
    error_message = "io_uring, the host firewall, and strict kernel mode must default to off in the bootstrap template."
  }
}

run "kernel_security_opt_in_render" {
  command = plan

  variables {
    cluster_name             = "kernel-security-opt-in"
    control_plane_count      = 1
    enable_io_uring          = true
    strict_kernel            = true
    apply_kernel_sysctls     = true
    host_firewall            = true
    host_firewall_ssh_ports  = "2222"
    host_firewall_node_ports = "off"
    host_firewall_peers      = ["10.0.1.11", "10.0.1.12"]
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "ENABLE_IO_URING=\"true\"") && strcontains(output.control_plane_user_data[0], "STRICT_KERNEL=\"true\"") && strcontains(output.control_plane_user_data[0], "APPLY_KERNEL_SYSCTLS=\"true\"")
    error_message = "Control-plane bootstrap must wire --enable-io-uring, --strict-kernel, and --apply-kernel-sysctls."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "HOST_FIREWALL=\"true\"") && strcontains(output.control_plane_user_data[0], "HOST_FIREWALL_SSH_PORTS=\"2222\"") && strcontains(output.control_plane_user_data[0], "HOST_FIREWALL_NODE_PORTS=\"off\"") && strcontains(output.control_plane_user_data[0], "HOST_FIREWALL_PEERS=\"10.0.1.11,10.0.1.12\"")
    error_message = "Control-plane bootstrap must wire the host firewall flags, SSH ports, NodePort range, and extra peers."
  }

  assert {
    condition     = strcontains(output.control_plane_user_data[0], "--host-firewall-peers") && strcontains(output.worker_user_data, "STRICT_KERNEL=\"true\"") && strcontains(output.worker_user_data, "APPLY_KERNEL_SYSCTLS=\"true\"") && strcontains(output.worker_user_data, "--strict-kernel")
    error_message = "Bootstrap script must emit --host-firewall-peers and pass strict kernel mode to workers."
  }
}
