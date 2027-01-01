# Changelog

## [Unreleased]

### Breaking Changes
- **Security defaults**: With tachyk v0.6.0 or a development build that supports the new flags, the root module now passes Pod Security Admission **restricted**, default Seccomp **RuntimeDefault**, and automatic user namespaces **hostUsers: false** to the server. The audit log is enabled by default. Before upgrading, make workloads non-root, disable privilege escalation, and drop all capabilities. During migration, set pod_security_default_level to baseline or privileged, or set default_user_namespaces to never. Audit logging can be disabled with enable_audit_log = false.

### Security
- Control-plane bootstrap and `modules/cloud-init-worker-join` no longer place static API tokens or join tokens on the tachyk command line when the installed tachyk supports `--k8s-token-file` and `--token-file`. The tokens are written to `0600` files (`/etc/tachyk/k8s-tokens`, `/etc/tachyk/join-token`) instead. Older tachyk releases keep the previous flags.
- Dependabot waits 7 days after a release before opening version updates, and 14 days for major versions in ecosystems that support SemVer cooldowns. Security updates are not delayed.
- Root control-plane and worker bootstrap scripts and `modules/cloud-init-worker-join` now verify the Cosign signature of `SHA256SUMS` before extracting tachyk. They use Cosign v3.1.7 with pinned SHA-256 digests and require the signing identity of the exact tachyk release.

### Changed
- Clarify in the README that the standalone installer on tachyk `main` verifies Cosign signatures by default, while the published `v0.5.1` installer requires `--verify-cosign`.
- Bump default `tachyk_version` across the root module, provider modules, and examples to `0.5.1` (security patch release).

### Changed
- `raft_mtls` now defaults to `true` in the root module, `modules/kernel-hardening`, and all provider modules. Multi-member control planes also enable Raft mutual TLS when `raft_mtls` is left at its default, matching `tachyk serve`, which refuses plaintext Raft peer RPCs unless `--insecure-raft-plaintext` is set.

### Added
- Added `insecure_raft_plaintext` (default `false`) to the root module, wired to `tachyk serve --insecure-raft-plaintext` with a `has_flag` guard, for isolated test networks only. Recorded the flag in `feature-manifest.json` and added `tofu test` assertions for the new defaults.
- Added validation for the new Pod Security, user namespace, and audit logging variables before they are rendered into the bootstrap script, and recorded the corresponding flags in `feature-manifest.json`.
- Added `audit_policy_level`, `audit_log_max_size`, `audit_log_max_backups`, `audit_log_max_age`, `pod_security_default_level` (default `restricted`), `pod_security_exempt_namespaces`, `default_seccomp_runtime_default` (default `true`), and `default_user_namespaces` (default `auto`) to the root module. The bootstrap script passes them to `tachyk serve` only when the installed binary lists the matching flags. When `enable_audit_log` is false and the binary supports `--no-audit-log`, the script disables the default-on audit log.
- Added kernel security variables across the root module, `modules/kernel-hardening`, and all 18 provider modules: `enable_io_uring` (default `false`, opts in to the io_uring WAL backend with `tachyk serve --enable-io-uring`; current tachyk builds keep io_uring off by default), `strict_kernel` (`--strict-kernel` for `tachyk serve` and `tachyk agent`), `apply_kernel_sysctls` (`--apply-kernel-sysctls`), and the host firewall variables `host_firewall` (`--host-firewall`), `host_firewall_ssh_ports` (default `"22"`), `host_firewall_node_ports` (default `"30000-32767"`), and `host_firewall_peers` (default `[]`). The bootstrap script emits each flag only when the installed binary lists it. Recorded the flags in `feature-manifest.json` and added `tofu test` assertions in `tests/bootstrap.tftest.hcl`.
- Hardened the `modules/kernel-hardening` sysctl profile: `kernel.unprivileged_bpf_disabled` is raised from 1 to 2, and `kernel.dmesg_restrict=1`, `kernel.kexec_load_disabled=1`, `kernel.yama.ptrace_scope=1`, `kernel.perf_event_paranoid=3`, `net.core.bpf_jit_harden=2`, `vm.unprivileged_userfaultfd=0`, `fs.protected_fifos=2`, and `fs.protected_regular=2` are added.
- Added optional `insecure_plaintext_secrets` (default `false`) across the root module and all 18 provider modules for `tachyk serve --insecure-plaintext-secrets`. Current tachyk builds encrypt Secrets at rest by default. The variable rejects combinations with `encryption_provider_config` or `secrets_encryption_key_file`. Recorded the flag in `feature-manifest.json`.
- Added contributing instructions and a CI check requiring DCO sign-offs on pull request commits.
- Added optional `s3_backup_ca_file` across the root module and all 18 provider modules, wired to `tachyk serve --s3-backup-ca-file` with a `has_flag` guard, to trust S3 backup endpoints signed by a private CA.
- Added `io_uring_net` variable (`auto`, `on`, `off`; default `"off"`) across the root module, `modules/kernel-hardening`, all provider wrapper modules, `templates/install.sh.tftpl`, and `feature-manifest.json` for `tachyk serve --io-uring-net`.
- Added `ktls` variable (`off` | `auto` | `on`, default `"off"`) to the root module, `modules/kernel-hardening`, and all 18 provider modules, wired to `tachyk serve --ktls`.
- Added `raft_mtls` (default `false`) and optional `raft_mtls_client_cert` / `raft_mtls_client_key` variables to the root module, `modules/kernel-hardening`, and all provider modules, wired to `tachyk serve --raft-mtls`. When `raft_mtls` is true and no client certificate path is set, the bootstrap script uses `/etc/tachyk/pki/admin.crt` and `admin.key` when those files exist.
- Documented manual two-phase cluster CA rotation and kubeconfig refresh, and recorded `tachyk cert rotate-ca start|status|complete` and `tachyk kubeconfig --out` in `feature-manifest.json` as manual operations.
- Opt-in OpenStack Nova/Keystone cloud provider variables (`cloud_provider`, `openstack_clouds_file`, `openstack_cloud`, `openstack_region`) wired across the root module, all 18 provider modules, and `modules/cloud-init-worker-join`; updated `modules/node-autoscaler` to support string/UUID `network_id` plus OpenStack Nova pool options (`network_ids`, `port_ids`, `security_groups`, `server_group_id`, `config_drive`, `openstack_clouds_file`, `openstack_cloud`, `openstack_region`), synced `feature-manifest.json`, and added OpenTofu plan tests.
- Added `maintenance_window` and `auto_upgrade` variables across the root module and all 18 provider modules. On the first control-plane node the bootstrap installs and starts `tachyk-maintenance.service` (`tachyk maintenance controller`) when the installed release supports `tachyk maintenance`, and stores the maintenance window and automatic upgrade policy in the cluster with `tachyk maintenance set`. Automatic upgrades stay disabled unless `auto_upgrade` is `patch` or `minor`. Added `tofu test` assertions in `tests/maintenance_window.tftest.hcl`.
- Added optional `pod_mtu` (`--pod-mtu`) and `overlay_mtu` (`--overlay-mtu`) across the root module, all provider modules, and `modules/cloud-init-worker-join`. Both default to null, which keeps automatic MTU detection.
- Added optional `enable_xdp_nodeport` (`tachyk net --xdp-nodeport`, default `false`) and `xdp_iface` (`tachyk net --xdp-iface`, default empty, auto-detects the default-route uplink) across the root module, all 18 provider modules, and `modules/cloud-init-worker-join`. The generated `tachyk-net.service` receives each flag only when enabled or non-empty and `tachyk net --help` lists the flag, so older binaries still boot.
- Added tiered scheduled-backup retention variables (`s3_backup_keep_last`, `s3_backup_keep_hourly`, `s3_backup_keep_daily`, `s3_backup_keep_weekly`) and S3 Object Lock variables (`s3_backup_object_lock_days`, `s3_backup_object_lock_mode`) across the root module and all 18 provider modules, wired into `tachyk serve --s3-backup-keep-*` and `--s3-backup-object-lock-*` with `has_flag` guards in `templates/install.sh.tftpl`, plus a `tofu test` assertion and synced `feature-manifest.json`.
- Added remediation safety-brake variables `remediation_max_unhealthy` (`--remediation-max-unhealthy`, default `30%`) and `remediation_probe_target` (`--remediation-probe-target`) across the root module and all 18 provider modules, wired into `tachyk serve` with `has_flag` guards in `templates/install.sh.tftpl`, added `tofu test` assertions, and synced `feature-manifest.json`.

- Added the `secret_memory` variable (`auto`, `memfd-secret`, or `mmap`, default `auto`) across the root module and all 18 provider modules, passed to `tachyk serve --secret-memory` with a `has_flag` guard in `templates/install.sh.tftpl` and exposed by `modules/kernel-hardening`, and recorded `--secret-memory` in `feature-manifest.json`.
- Added failure-domain variables `control_plane_failure_domains` (one entry per control-plane server, passed to `tachyk serve --failure-domain` and the control-plane `tachyk agent`) and `worker_failure_domain` (worker pool, passed to `tachyk agent --failure-domain`) across the root module and all 18 provider modules, plus `failure_domain` in `modules/cloud-init-worker-join` (passed to `tachyk join --failure-domain`). Flags are added only when the installed binary lists `--failure-domain`. Added `tofu test` assertions and synced `feature-manifest.json`.

### Changed
- Updated `tachyk_synced_commit` in `feature-manifest.json` to `ab8206b138436075bb8abf02b8576a797c475477`, the tachyk/tachyk main merge commit that added kernel TLS offload.
- Updated `tachyk_synced_commit` in `feature-manifest.json` to `3dd7c05c3980a28849310b8ca767458cbd0a50b9`, the tachyk/tachyk main merge commit that added two-phase CA rotation.
- Bump default `tachyk_version` across the root module, provider modules, and examples to `0.5.0`.

- Added `multi_tenancy_isolation` across the root module and all 18 provider modules, wired into `tachyk serve --multi-tenancy-isolation` with a `has_flag` guard in `templates/install.sh.tftpl`, added a `tofu test` assertion, and synced `feature-manifest.json`.

- Added scheduled encrypted S3 cluster backup variables (`s3_backup_endpoint`, `s3_backup_bucket`, `s3_backup_region`, `s3_backup_prefix`, `s3_backup_interval`, `s3_backup_retention`, `s3_backup_encryption_key_file`, `s3_credentials_file`) across the root module and all 18 provider modules, wired into `tachyk serve --s3-backup-*` and `--s3-credentials-file` with `has_flag` guards in `templates/install.sh.tftpl`, and synced `feature-manifest.json`.

- Added built-in OCI registry mirror variables (`enable_registry_mirror`, `registry_mirror_bind`, `registry_mirror_cache_dir`, `registry_mirror_max_cache_bytes`, `registry_mirror_upstreams`, `registry_mirror_offline`) across the root module and all 18 provider modules, wiring `tachyk-registry.service` (`tachyk registry serve`) on control-plane nodes, plus `registry_mirror` (`--registry-mirror` on `tachyk agent` and, via `modules/cloud-init-worker-join`, `tachyk join`). Synced `feature-manifest.json` to `tachyk/tachyk` `22d4a95`.

- Added Kubernetes Secrets encryption at rest variables (`encryption_provider_config`, `secrets_encryption_key_file`) across the root module and all 18 provider modules, wired into `tachyk serve --encryption-provider-config` and `--secrets-encryption-key-file` and guarded with `has_flag` in `templates/install.sh.tftpl`. Recorded both flags in `feature-manifest.json` and synced it to `tachyk/tachyk` `a6c4d98`.

- Added OIDC / SSO authentication variables (`oidc_issuer_url`, `oidc_client_id`, `oidc_username_claim`, `oidc_username_prefix`, `oidc_groups_claim`, `oidc_groups_prefix`, `oidc_required_claims`, `oidc_ca_file`) across the root module and all 18 provider modules, wired into `tachyk serve --oidc-*` flags.

- Expose `dns_upstreams` (`--dns-upstream`) and `dns_cache_size` (`--dns-cache-size`) across the root module, all 18 provider modules, and `modules/cloud-init-worker-join`, and sync `feature-manifest.json` to `tachyk/tachyk` `e38c3a2`.

### Added
- Built-in Node Problem Detector (`node_problem_detector`, `npd_interval_secs`, `npd_disk_pressure_pct`, `npd_memory_pressure_pct`, `npd_pid_pressure_pct`, `npd_oom_burst_threshold`) and Automatic Node Remediation (`auto_remediation`, `remediation_max_unavailable`, `remediation_cooldown`, `remediation_heartbeat_timeout`, `remediation_drain_grace_secs`, `remediation_provider`, `remediation_webhook`, `remediation_dry_run`) variables wired across the root module, all 18 provider modules, and `modules/cloud-init-worker-join`, plus synced `feature-manifest.json` and OpenTofu plan tests.
- Zero-config NVIDIA CDI / GPU variables (`enable_gpu_cdi`, `gpu_cdi_dir`, `gpu_time_slicing_replicas`) wired to `--enable-gpu-cdi`, `--gpu-cdi-dir`, and `--gpu-time-slicing-replicas` across root, all 18 provider modules, and `modules/cloud-init-worker-join`, plus synced `feature-manifest.json` and OpenTofu plan tests.
- Added zero-config pod-to-pod mTLS / SPIFFE workload identity variables (`spiffe_trust_domain`, `spiffe_svid_ttl`, `enable_pod_mtls`) across the root module, all 18 provider modules, `templates/install.sh.tftpl`, `feature-manifest.json`, and OpenTofu plan tests.
- Built-in local-path CSI driver and `VolumeSnapshot` configuration (`enable_local_csi`, `local_storage_path`) wired through the root bootstrap module, all 18 provider modules, and `modules/cloud-init-worker-join` (`--enable-local-csi` and `--local-storage-path` on `serve`, `agent`, and `join`), plus synced `feature-manifest.json` and OpenTofu plan tests.
- Added SIEM audit log streaming variables (`audit_webhook_url`, `audit_otlp_endpoint`, `audit_s3_bucket`, `audit_s3_endpoint`, `audit_s3_region`, `audit_s3_prefix`, `audit_policy_file`) across the root module, all 18 provider modules, `templates/install.sh.tftpl`, `feature-manifest.json`, and `tests/bootstrap.tftest.hcl`.
- Added optional WireGuard auto-mesh and NAT relay variables (`enable_wg_auto_mesh`, `enable_wg_relay`, `wg_relay_addr`, defaulting to `false` / `""`) to the root module, all 18 provider modules, and `modules/cloud-init-worker-join`, guarded with `has_flag` in `templates/install.sh.tftpl` and `worker-join.sh.tftpl`. Updated `feature-manifest.json`, CI template validation, and OpenTofu test coverage.
- Added `image_store` (`auto` | `composefs` | `overlayfs`, default `auto`) across the root module, all 18 provider modules, and `modules/cloud-init-worker-join` to configure `--image-store` for the `composefs`/`EROFS` content-addressed image store.
- Exposed optional `enable_ebpf_lb` (`--ebpf-lb`) and `enable_ebpf_policy` (`--ebpf-policy`) boolean variables (default `false`) across the root module, all 18 provider modules, and `modules/cloud-init-worker-join`, synced to `tachyk/tachyk` `4835bd0`.
- Added optional `proxy_bind` (`tachyk net --proxy-bind`) and `proxy_service` (`tachyk net --proxy-service`) variables, defaulting to `""` so the L4 proxy stays disabled unless requested, to the root module, all 18 provider modules, and `modules/cloud-init-worker-join`. The generated `tachyk-net.service` receives each flag only when the value is non-empty and the installed binary supports it. Synced `feature-manifest.json` to `tachyk/tachyk` commit `dcd0131`.
- Fixed the `Validate Rendered Bootstrap Script` CI step, which silently skipped rendering because its `templatefile` inputs lacked the `cni_mode`, `cni_conf_dir`, and `cni_bin_dir` keys.

- Added Bring-Your-Own-CNI (`cni_mode`, `cni_conf_dir`, `cni_bin_dir`) variables and `--cni` / `--cni-conf-dir` / `--cni-bin-dir` flag wiring to the root module and `modules/cloud-init-worker-join`, updated `feature-manifest.json`, and added OpenTofu test coverage.
- Added `modules/node-autoscaler` submodule rendering `node-pools.yaml`, `tachyk-autoscaler.service`, and `#cloud-config` user-data for the pure-Rust `tachyk autoscaler run` controller.
- Exposed `enable_seccomp` (`--seccomp`), `enable_landlock` (`--landlock`), and `node_labels` (`--label KEY=VALUE`) in `modules/cloud-init-worker-join`.
- Synced `feature-manifest.json` to `tachyk/tachyk` commit `147adc104dbdab9bd2675761b3781981ff16abe7`.

### Added
- First-class Kernel Phase 1-4, workload isolation, and eBPF variables in the root module and all 18 cloud/infra provider modules: `enable_pin_cores`, `enable_mlock`, `enable_landlock`, `enable_seccomp`, `enable_workload_seccomp`, `disable_io_uring`, `enable_durable_bindings`, `enable_sockmap`, `agent_runtime`, `overlay_interface`, `overlay_wg_key_file`, plus `extra_serve_args` and `extra_agent_args`.
- `modules/cloud-init-worker-join`: standalone cloud-init module to bootstrap blank Linux VMs and join them automatically via `tachyk join --url ... --token ...`.
- `modules/kernel-hardening`: reusable module emitting Kernel Phase 1-4 CLI flag lists, `sysctl` tuning, and cgroup v2 systemd delegation drop-ins.
- `feature-manifest.json` and `.github/workflows/feature-sync.yml`: automated CI drift detection and PR creation triggered by `tachyk/tachyk` via `repository_dispatch` (`tachyk-feature-sync`).

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [v0.1.3] - 2026-12-26

### Fixed

- The generated `tachyk-agent.service` unit now writes `After=` and `Wants=` on separate lines. Template whitespace trimming previously joined them into a single invalid directive, which left the node agent without its `network-online.target` ordering and dependency on both control-plane and worker nodes.

## [v0.1.2] - 2026-12-26

### Added

- Opt-in Cloud Controller Manager, CSI driver, and Cluster Autoscaler add-ons for the Hetzner Cloud and Scaleway modules through the `enable_ccm`, `enable_csi`, and `enable_cluster_autoscaler` variables. All three are disabled by default.
- `addon_manifests` input on the root bootstrap module. Manifests are written to `/etc/tachyk/manifests` on the first control-plane node with mode `0600`. The bootstrap script passes `--manifests-dir` when the installed tachyk release supports it and otherwise applies the directory with `kubectl` once the Kubernetes API is ready.
- `worker_min_count` and `worker_max_count` variables for the Cluster Autoscaler node group.
- Dependabot configuration for GitHub Actions and Terraform providers, and a pull request template.

### Fixed

- The Hetzner CSI controller Deployment and node DaemonSet now start `/bin/hcloud-csi-driver-controller` and `/bin/hcloud-csi-driver-node`. The `hcloud-csi-driver` image does not accept the `-controller` and `-node` arguments used before.

### Changed

- The validate workflow now runs with read-only `contents` permissions, cancels superseded runs for the same ref, and can be started manually with `workflow_dispatch`.

## [v0.1.1] - 2026-12-25

### Fixed

- Extract nested release tarballs after verifying `SHA256SUMS`.
- Detect supported CLI flags through `tachyk serve --help` and `tachyk agent --help` for compatibility with v0.3.0 and later releases.
- Generate `/etc/tachyk/kubeconfig` pointing at the cloud load balancer, with server certificate SANs covering the load balancer, public, and private IPs.
- Configure the Hetzner private network interface and assign static worker private IPs.
- Install the runtime packages required by the node agent.
- Fix the Scaleway API endpoint host, the load balancer `ip_ids` attribute, and the kubeconfig command.

## [v0.1.0] - 2026-12-25

### Added

- Initial release: provider-agnostic root bootstrap module and cloud submodules for public clouds, private clouds, and bare metal.
