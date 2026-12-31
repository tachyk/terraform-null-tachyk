# tachyk Cloud-Init Worker Join Module

Generates cloud-init user-data (`#cloud-config`) to bootstrap a completely blank Linux VM (for example in an Auto Scaling Group, Hetzner Cloud-Init, Scaleway, or bare-metal provisioning) and join it automatically via `tachyk join --url ... --token-file ...`.

## Release verification

Before extracting tachyk, this module verifies the Cosign signature of the
release `SHA256SUMS` file using a pinned Cosign binary, requires the exact
release identity, and then checks the archive checksum. See
[Release verification](../../README.md#release-verification). Verification
failure stops the bootstrap.

## Usage

```hcl
module "worker_join" {
  source = "github.com/tachyk/terraform-null-tachyk//modules/cloud-init-worker-join"

  control_plane_url = "10.0.1.10:7443"
  join_token        = var.join_token
  overlay_mode      = "vxlan"
  enable_sockmap    = true
}
```

## Optional `tachyk net` L4 Proxy

`proxy_bind` (`--proxy-bind <host:port>`) and `proxy_service` (`--proxy-service <namespace>/<name>`) are optional and default to `""`, which leaves the L4 proxy disabled to match the `tachyk net` default since `tachyk/tachyk` commit `dcd0131`. When only `proxy_service` is set, `tachyk net` binds `127.0.0.1:8080`. Each flag is added to `tachyk-net.service` only when non-empty and supported by the installed binary (`tachyk net --help`).

## In-Memory Cluster DNS

`dns_upstreams` (`--dns-upstream <host:port>`, repeatable, default `[]`) and `dns_cache_size` (`--dns-cache-size <N>`, default `4096`) configure upstream forwarding and LRU+TTL caching for `tachyk-net.service`.

## Optional WireGuard Auto-Mesh & NAT Relay

`enable_wg_auto_mesh` (`--wg-auto-mesh`, default `false`), `enable_wg_relay` (`--wg-relay`, default `false`), and `wg_relay_addr` (`--wg-relay-addr`, default `""`) opt joining workers into automatic local X25519 key exchange, control-plane peer discovery, and optional UDP NAT relay fallback. Each flag is passed to `tachyk join` only when enabled and supported by the installed binary.
