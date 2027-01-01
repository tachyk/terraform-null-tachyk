# terraform-null-tachyk

Official Terraform and OpenTofu modules for deploying [tachyk](https://github.com/tachyk/tachyk) Kubernetes-compatible clusters across public clouds, private clouds, and bare metal.

Compatible with **Terraform >= 1.5** and **OpenTofu >= 1.6**.

## Release verification

The root bootstrap script and `modules/cloud-init-worker-join` both require a
valid Cosign signature before extracting tachyk. They download Cosign v3.1.7
from its official release, check it against a SHA-256 digest pinned in the
module, and use it to verify `SHA256SUMS.sigstore.json`. The certificate must be
issued to the tachyk release workflow for the exact
`tachyk_version`, and the OIDC issuer must be
`https://token.actions.githubusercontent.com`. The archive is then checked
against the verified checksum file. If any download or verification fails, the
bootstrap stops. Nodes need outbound HTTPS access to GitHub and to Sigstore's
TUF service (used by Cosign).

The retroactively signed checksum files of `0.1.0` and `0.2.1` are verified against
`sign-existing-releases.yml@refs/heads/main`; this identity is accepted only for those two versions.

The standalone installer on tachyk `main` verifies Cosign signatures by default and installs nothing if verification fails or Cosign is missing. `sh install.sh --sha256-only` explicitly opts out of signature verification and prints a warning. The installer published with tachyk `v0.5.1` requires `sh install.sh --verify-cosign` for signature verification. Terraform does not invoke that installer and always requires Cosign verification.

## Architecture

- **Root module (`tachyk/tachyk/null`)**: Provider-agnostic cloud-init generator for single-node and Raft HA (3/5-node) `tachyk` clusters. Installs the official release binary after Cosign signature verification of `SHA256SUMS`, writes systemd units for `tachyk serve` (mTLS on `:6443` and `:7443`, RBAC, audit logging, Raft consensus on `:7501`), `tachyk agent` (VXLAN/WireGuard overlay), and `tachyk net`.
- **Node Autoscaler submodule (`modules/node-autoscaler`)**: Renders `node-pools.yaml`, `tachyk-autoscaler.service`, and `#cloud-config` user-data for the pure-Rust `tachyk autoscaler` controller (with blank-OS Cloud-Init bootstrapping and Hetzner Cloud provisioning).
- **Cloud submodules (`modules/<cloud>`)**: 18 ready-to-use cloud modules (12 public clouds + 6 private/on-premises environments) that provision networking, firewalls, load balancers, and compute nodes using the shared root bootstrap module.

## Supported Clouds

### Public Clouds

| Cloud | Submodule Path | Provider |
| --- | --- | --- |
| AWS | `modules/aws` | `hashicorp/aws` |
| Google Cloud | `modules/gcp` | `hashicorp/google` |
| Microsoft Azure | `modules/azure` | `hashicorp/azurerm` |
| Hetzner Cloud | `modules/hcloud` | `hetznercloud/hcloud` |
| Scaleway | `modules/scaleway` | `scaleway/scaleway` |
| DigitalOcean | `modules/digitalocean` | `digitalocean/digitalocean` |
| Oracle Cloud (OCI) | `modules/oci` | `oracle/oci` |
| Akamai / Linode | `modules/linode` | `linode/linode` |
| Vultr | `modules/vultr` | `vultr/vultr` |
| OVHcloud Public Cloud | `modules/ovh` | `terraform-provider-openstack/openstack` |
| Alibaba Cloud | `modules/alicloud` | `aliyun/alicloud` |
| Exoscale | `modules/exoscale` | `exoscale/exoscale` |

### Private Clouds & On-Premises

| Platform | Submodule Path | Provider |
| --- | --- | --- |
| Proxmox VE | `modules/proxmox` | `bpg/proxmox` |
| VMware vSphere | `modules/vsphere` | `hashicorp/vsphere` |
| Private OpenStack | `modules/openstack` | `terraform-provider-openstack/openstack` |
| Nutanix AHV | `modules/nutanix` | `nutanix/nutanix` |
| KVM / Libvirt | `modules/libvirt` | `dmacvicar/libvirt` |
| Bare Metal / Linux SSH | `modules/bare-metal` | `hashicorp/null` |

## Quick Start

### Using a Cloud Submodule (Registry)

```hcl
module "tachyk" {
  source  = "tachyk/tachyk/null//modules/hcloud"
  version = "~> 0.1"

  cluster_name        = "prod-eu"
  tachyk_version      = "0.5.1"
  location            = "fsn1"
  control_plane_count = 3
  worker_count        = 2
  ssh_public_key      = file("~/.ssh/id_ed25519.pub")
}

output "api_endpoint" {
  value = module.tachyk.api_endpoint
}
```

### Using the Root Bootstrap Module Directly

```hcl
module "bootstrap" {
  source  = "tachyk/tachyk/null"
  version = "~> 0.1"

  cluster_name              = "prod-eu"
  tachyk_version            = "0.5.1"
  control_plane_count       = 3
  control_plane_private_ips = ["10.0.1.10", "10.0.1.11", "10.0.1.12"]
  api_endpoint_host         = "10.0.1.5"
}
```

## Required Ports

| Port | Protocol | Purpose |
| --- | --- | --- |
| `6443` | TCP | Kubernetes API compatibility listener (mTLS) |
| `7443` | TCP | tachyk native binary RPC API (internal) |
| `7501` | TCP | Raft peer-to-peer consensus (internal) |
| `4789` | UDP | VXLAN pod overlay (or `51820/udp` for WireGuard) |
| `30000-32767` | TCP | Kubernetes NodePort services |
| `22` | TCP | SSH administration (disabled by default unless `ssh_allowed_cidrs` is set) |

## Validation & Testing

```bash
tofu fmt -check -recursive
tofu init -backend=false && tofu validate
tofu test
```

## Contributing

Contributions are licensed under Apache-2.0. Sign off every commit under the [Developer Certificate of Origin](https://developercertificate.org); no contributor license agreement (CLA) is required. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Apache-2.0. See [LICENSE](LICENSE).

## Add-on Manifests

The root bootstrap module accepts an optional `addon_manifests` map (`map(string)`, default `{}`). Each entry is written to `/etc/tachyk/manifests/<name>` on the first control-plane node with mode `0600`. The bootstrap script checks `tachyk server --help` and `tachyk serve --help` for `--manifests-dir` and passes `--manifests-dir /etc/tachyk/manifests` when the installed release supports it. On releases without that flag, such as v0.3.0, it waits for the Kubernetes API to become ready and runs `kubectl apply -f /etc/tachyk/manifests/`, installing `kubectl` with checksum verification if it is missing.

The Hetzner Cloud and Scaleway modules use this mechanism for their opt-in Cloud Controller Manager, CSI driver, and Cluster Autoscaler add-ons.

## Feature Modules & Automated CI Sync

In addition to the 18 cloud and infrastructure provider modules, this repository includes composable feature modules:

- `modules/cloud-init-worker-join` — Bootstrap blank Linux VMs (Auto Scaling Groups, Hetzner/Scaleway Cloud-Init, bare metal) and automatically join them to a control plane via `tachyk join --url ... --token-file ...`.
- `modules/kernel-hardening` — Reusable Kernel Phase 1-4 hardening profile (`--pin-cores`, `--mlock`, `--secret-memory`, `--landlock`, `--seccomp`, workload `--seccomp`, `--disable-io-uring`, `--enable-io-uring`, `--strict-kernel`, `--apply-kernel-sysctls`, `--host-firewall` with configurable SSH ports, NodePort range, and extra cluster peers, `--durable-bindings`, eBPF `--sockmap`, plus `sysctl` and cgroup v2 systemd delegation drop-ins).

Every provider module also exposes those flags directly as first-class variables alongside `extra_serve_args` and `extra_agent_args`.

## Optional `tachyk net` L4 Proxy

Since `tachyk/tachyk` commit `dcd0131`, `tachyk net` no longer binds the L4 service proxy on port 8080 by default. The proxy stays disabled unless `--proxy-bind` is set or `--proxy-service` is provided; when only `--proxy-service` is set, `tachyk net` binds `127.0.0.1:8080`.

The root module, all 18 provider modules, and `modules/cloud-init-worker-join` expose two optional string variables that default to `""`, which keeps the product default (proxy disabled):

- `proxy_bind` — TCP bind address (`host:port`) passed as `tachyk net --proxy-bind <addr>`.
- `proxy_service` — target service (`<namespace>/<name>`) passed as `tachyk net --proxy-service <ns>/<name>`.

Each flag is appended to the generated `tachyk-net.service` `ExecStart` only when its variable is non-empty and `tachyk net --help` lists the flag, so older binaries that do not support these flags still boot.

```hcl
module "cluster" {
  source = "github.com/tachyk/terraform-null-tachyk"

  proxy_bind    = "127.0.0.1:8080"
  proxy_service = "default/web"
}
```

## In-Memory Cluster DNS (`tachyk net`)

The root module, all 18 provider modules, and `modules/cloud-init-worker-join` expose optional variables for the CoreDNS / Kubernetes DNS 1.1.0 compatible in-memory DNS server:

- `dns_upstreams` — list of upstream DNS resolver socket addresses (`host:port`) passed as repeatable `tachyk net --dns-upstream` flags. Empty (`[]`) discovers all nameservers from host `/etc/resolv.conf`.
- `dns_cache_size` — maximum entries in the bounded sharded LRU+TTL upstream cache passed as `tachyk net --dns-cache-size` (default `4096`; `0` disables caching).

### Automated Synchronization with `tachyk/tachyk`

`feature-manifest.json` tracks coverage of `tachyk` CLI flags across modules. Whenever CLI or feature changes merge into `tachyk/tachyk` `main`, its `terraform-module-sync.yml` workflow runs `cargo xtask terraform-manifest` and dispatches a `tachyk-feature-sync` event to this repository, which automatically opens a pull request listing any newly introduced flags.

### Optional Node-to-Node WireGuard Auto-Mesh & NAT Relay

The root module, all 18 provider modules, and `modules/cloud-init-worker-join` expose three optional variables that default to disabled (`false` / `""`), matching `tachyk`'s defaults:

- `enable_wg_auto_mesh` — enables automatic local X25519 key generation and control-plane peer discovery (`--wg-auto-mesh`).
- `enable_wg_relay` — enables optional control-plane UDP NAT relay fallback (`--wg-relay`, requires `enable_wg_auto_mesh = true`).
- `wg_relay_addr` — optional UDP bind or relay endpoint address (`--wg-relay-addr`, e.g. `0.0.0.0:51821` or `203.0.113.10:51821`).

```hcl
module "tachyk" {
  source = "github.com/tachyk/terraform-null-tachyk"

  enable_wg_auto_mesh = true
  enable_wg_relay     = true
  wg_relay_addr       = "0.0.0.0:51821"
}
```

## Built-in OCI Registry Mirror & Air-Gap Bundles

The root module and all 18 provider modules expose optional variables for the built-in OCI Distribution v2 pull-through cache / registry mirror. They default to disabled, matching `tachyk`'s defaults:

- `enable_registry_mirror` — runs `tachyk registry serve` as `tachyk-registry.service` on control-plane nodes (default `false`).
- `registry_mirror_bind` — TCP listen address passed as `--bind` (default `0.0.0.0:5000`).
- `registry_mirror_cache_dir` — content-addressed SHA-256 blob and manifest cache directory passed as `--cache-dir` (default `/var/lib/tachyk/registry-cache`).
- `registry_mirror_max_cache_bytes` — maximum disk cache size passed as `--max-cache-bytes` (default `10737418240`; `0` disables LRU eviction).
- `registry_mirror_upstreams` — list of `<host>=<http(s)://upstream>` rewrite rules passed as repeatable `--mirror` flags.
- `registry_mirror_offline` — runs the mirror in strict air-gap `--offline` mode with no outbound network calls (default `false`). Use `tachyk image export` / `tachyk image import` to preload OCI Image Layout bundles.


### Maintenance Windows and Automatic Upgrades

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `maintenance_window` | `string` | `""` | Maintenance window for opt-in automatic upgrades, for example `Sun 02:00-04:00 Europe/Berlin` or `Daily 23:30-01:00 UTC`. Empty leaves the cluster configuration unchanged. |
| `auto_upgrade` | `string` | `"none"` | Automatic upgrade policy inside the window: `none` (opt-in default), `patch`, or `minor`. |

The first control-plane node runs `tachyk-maintenance.service`, which evaluates the window every 60 seconds. Inside the window, and only when `auto_upgrade` is not `none`, it downloads a newer release, verifies the release (`tachyk` builds with Decision 018 layer 1 require a valid Sigstore signature; earlier builds check the release `SHA256SUMS` file), runs the upgrade pre-flight, and performs the rolling upgrade with automatic rollback. The default reload command restarts the local `tachyk-serve.service`; multi-node clusters should configure a reload command that restarts the node named in `TACHYK_UPGRADE_TARGET`.

### Cluster CA Rotation

CA rotation is a manual operation and requires a tachyk release that provides \`tachyk cert rotate-ca\`. It adds no install-time Terraform variables. On a control-plane node that holds the local CA key:

\`\`\`bash
sudo tachyk --addr 127.0.0.1:7443 --tls-ca /etc/tachyk/pki/ca.crt --tls-cert /etc/tachyk/pki/admin.crt --tls-key /etc/tachyk/pki/admin.key cert rotate-ca start --ca-dir /etc/tachyk/pki
sudo tachyk kubeconfig --ca-dir /etc/tachyk/pki --server https://<api-host>:6443 --out /etc/tachyk/kubeconfig
sudo tachyk --addr 127.0.0.1:7443 --tls-ca /etc/tachyk/pki/ca.crt --tls-cert /etc/tachyk/pki/admin.crt --tls-key /etc/tachyk/pki/admin.key cert rotate-ca status --ca-dir /etc/tachyk/pki
sudo tachyk --addr 127.0.0.1:7443 --tls-ca /etc/tachyk/pki/ca.crt --tls-cert /etc/tachyk/pki/admin.crt --tls-key /etc/tachyk/pki/admin.key cert rotate-ca complete --ca-dir /etc/tachyk/pki
\`\`\`

Adjust the ports to \`native_api_port\` and \`k8s_api_port\`, and use the cluster's original context name with \`--context\` when refreshing the kubeconfig. During the first phase both CAs are trusted; refresh every client kubeconfig before completing the rotation, then refresh them again to remove the old CA. The command changes the PKI directory on the host where it runs. Clusters provisioned with \`tls_ca_pem\`, \`tls_server_cert_pem\` and \`tls_client_cert_pem\` must also update those input values so that newly provisioned nodes receive the current certificates.

### Secrets Encryption at Rest

Current tachyk builds encrypt Kubernetes Secrets at rest by default and generate `<data-dir>/secrets.key` (mode `0600`) on first start unless `encryption_provider_config` or `secrets_encryption_key_file` is set. Back up whichever key is used.

| Variable | Type | Default | Description |
|---|---|---|---|
| `insecure_plaintext_secrets` | `bool` | `false` | Explicit opt-in to `tachyk serve --insecure-plaintext-secrets`, for isolated development and testing only. It cannot be combined with `encryption_provider_config` or `secrets_encryption_key_file`. The installed binary must support the flag when this option is enabled. |

### Scheduled Encrypted S3 Backups

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `s3_backup_endpoint` | `string` | `""` | Custom S3-compatible endpoint URL (AWS S3, Cloudflare R2, Hetzner, Scaleway, MinIO). |
| `s3_backup_bucket` | `string` | `""` | S3 bucket name for scheduled cluster backups (requires `s3_backup_interval`). |
| `s3_backup_region` | `string` | `"us-east-1"` | S3 region name for scheduled cluster backups. |
| `s3_backup_prefix` | `string` | `"tachyk-backups"` | Object key prefix for scheduled S3 cluster backups. |
| `s3_backup_interval` | `string` | `""` | Interval between scheduled S3 cluster backups (e.g. `1h`, `6h`, `24h`). |
| `s3_backup_retention` | `number` | `24` | Number of recent scheduled S3 backups to retain (`0` disables pruning). |
| `s3_backup_keep_last` | `number` | `null` | Tiered retention for scheduled S3 backups: always keep the N newest backups (any tiered variable replaces `s3_backup_retention`). |
| `s3_backup_keep_hourly` | `number` | `null` | Tiered retention: keep the newest backup in each of the N most recent UTC hours that contain a backup. |
| `s3_backup_keep_daily` | `number` | `null` | Tiered retention: keep the newest backup in each of the N most recent UTC days that contain a backup. |
| `s3_backup_keep_weekly` | `number` | `null` | Tiered retention: keep the newest backup in each of the N most recent ISO weeks (Monday 00:00 UTC) that contain a backup. |
| `s3_backup_object_lock_days` | `number` | `null` | Protect each scheduled S3 backup with S3 Object Lock retention for this many days (bucket must be created with Object Lock enabled). |
| `s3_backup_object_lock_mode` | `string` | `"GOVERNANCE"` | Object Lock retention mode for scheduled S3 backups: `GOVERNANCE` or `COMPLIANCE`. |
| `s3_backup_encryption_key_file` | `string` | `""` | Path on control-plane nodes to a 256-bit AEAD backup encryption key file. |
| `s3_credentials_file` | `string` | `""` | Path on control-plane nodes to an S3 credentials file (JSON or INI/env). |
| `s3_backup_ca_file` | `string` | `""` | Path on control-plane nodes to a PEM bundle with additional CA certificates trusted for scheduled S3 backups over HTTPS (`--s3-backup-ca-file`). Certificate and host name verification always remain enabled. |

### Strict Multi-Tenancy Isolation

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `multi_tenancy_isolation` | `bool` | `false` | Enables `tachyk serve --multi-tenancy-isolation` (default-deny cross-namespace Service/DNS discovery and traffic, plus baseline Pod Security Standards on tenant namespaces). |

### SIEM Audit Log Streaming

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `audit_webhook_url` | `string` | `""` | Optional Webhook SIEM sink URL for batched Kubernetes `audit.k8s.io/v1` EventList POSTs |
| `audit_otlp_endpoint` | `string` | `""` | Optional OpenTelemetry OTLP/HTTP JSON endpoint for SIEM audit log streaming (`/v1/logs`) |
| `audit_s3_bucket` | `string` | `""` | Optional S3 bucket name for partitioned JSONL SIEM audit log archival |
| `audit_s3_endpoint` | `string` | `""` | Optional custom S3-compatible endpoint URL (Cloudflare R2, MinIO, Hetzner/Scaleway S3) |
| `audit_s3_region` | `string` | `"us-east-1"` | AWS/S3 region used for SigV4 signing of S3 SIEM audit uploads |
| `audit_s3_prefix` | `string` | `"tachyk-audit"` | Key prefix for partitioned S3 JSONL SIEM audit objects |
| `audit_policy_file` | `string` | `""` | Optional path to a Kubernetes `audit.k8s.io/v1` Policy YAML/JSON file |
| `audit_policy_level` | `string` | `"metadata"` | Security audit policy level: `none`, `metadata`, `request`, or `request-response`. Passed to `tachyk serve --audit-policy-level` when the installed binary supports it. |
| `audit_log_max_size` | `number` | `100` | Maximum audit log file size in MiB before rotation. |
| `audit_log_max_backups` | `number` | `10` | Maximum number of rotated audit log backup files to retain. |
| `audit_log_max_age` | `number` | `30` | Maximum age in days for rotated audit log backup files. |
| `pod_security_default_level` | `string` | `"restricted"` | Cluster-wide default Pod Security Admission level (`restricted`, `baseline`, or `privileged`). |
| `pod_security_exempt_namespaces` | `string` | `"kube-system,kube-public,kube-node-lease,tachyk-system"` | Comma-separated namespaces exempted from the cluster-wide Pod Security Admission default. |
| `default_seccomp_runtime_default` | `bool` | `true` | Apply `seccompProfile.type=RuntimeDefault` when a pod specifies none. |
| `default_user_namespaces` | `string` | `"auto"` | Set `hostUsers=false` on non-exempt pods when the kernel supports user namespaces (`auto`, `always`, or `never`). |

- `registry_mirror` — optional mirror URL (e.g. `http://10.0.0.10:5000`) passed as `--registry-mirror` to `tachyk agent` and, through `modules/cloud-init-worker-join`, to `tachyk join`.

Each flag is only passed when the installed `tachyk` binary lists it in `--help`, so older releases still boot.

```hcl
module "tachyk" {
  source = "github.com/tachyk/terraform-null-tachyk"

  enable_registry_mirror    = true
  registry_mirror_upstreams = ["docker.io=https://registry-1.docker.io"]
  registry_mirror           = "http://10.0.0.10:5000"
}
```

### Zero-Config Pod-to-Pod mTLS (SPIFFE)

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `spiffe_trust_domain` | `string` | `"cluster.local"` | SPIFFE trust domain for the built-in workload identity CA (`--spiffe-trust-domain`). |
| `spiffe_svid_ttl` | `string` | `"1h"` | Default lifetime for issued pod X.509-SVIDs and JWT-SVIDs (`--spiffe-svid-ttl`). |
| `enable_pod_mtls` | `bool` | `false` | Automatically project SPIFFE X.509-SVID and JWT-SVID bundles into all pods (`--enable-pod-mtls`). |

## Failure Domains for Raft HA

`control_plane_failure_domains` assigns a failure domain (zone, site, or rack) to each control-plane server, indexed like the control-plane nodes, for example `["zone-a", "zone-b", "zone-c"]` for three servers. `worker_failure_domain` sets the domain of the worker pool. The bootstrap passes the value as `--failure-domain` to `tachyk serve` and `tachyk agent` when the installed binary supports the flag. `modules/cloud-init-worker-join` exposes `failure_domain` for `tachyk join --failure-domain`. The domains are operator-supplied; nothing is read from a cloud metadata service. `tachyk doctor` warns when Raft voters are concentrated in one failure domain. See the tachyk documentation on Raft high availability.

## Remediation Safety Brake

The safety brake pauses **all** automatic remediation stages (cordon, drain, self-heal, and replacement) while the cluster view is unreliable. The brake engages when too many nodes are unhealthy at once, when Raft has no leader or no quorum, or when the control plane cannot reach the probe target. Recovery handling (uncordoning nodes that became healthy again) is never blocked.

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `remediation_max_unhealthy` | `string` | `"30%"` | Pause automatic remediation while more than this percentage, or at least this count, of the registered nodes are NotReady or have a stale heartbeat, for example 30% or 3 (--remediation-max-unhealthy). In percentage mode the brake also engages when three or more nodes are unhealthy at once, and it never engages for a single unhealthy node. Recovery handling (uncordoning nodes that became healthy again) is never blocked. |
| `remediation_probe_target` | `string` | `""` | The control plane opens a TCP connection to this host:port or http(s) URL before each remediation evaluation; if the connection fails, remediation pauses because the control plane itself may be partitioned (--remediation-probe-target). Empty disables the probe. |

Both variables are available in the root module and all 18 provider modules. See [Remediation Safety Brake](https://github.com/tachyk/tachyk/blob/main/docs/node-health-remediation.md#remediation-safety-brake).
