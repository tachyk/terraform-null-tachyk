variable "cluster_name" {
  description = "Name of the tachyk cluster."
  type        = string
  default     = "tachyk"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", var.cluster_name))
    error_message = "cluster_name must be 3-63 lowercase alphanumeric characters or hyphens."
  }
}

variable "tachyk_version" {
  description = "tachyk release version to install (without leading 'v')."
  type        = string
  default     = "0.5.1"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+(-[a-zA-Z0-9.-]+)?$", var.tachyk_version))
    error_message = "tachyk_version must be a valid semantic version such as 0.5.1."
  }
}

variable "arch" {
  description = "Target CPU architecture for release binaries (x86_64 or aarch64)."
  type        = string
  default     = "x86_64"

  validation {
    condition     = contains(["x86_64", "aarch64"], var.arch)
    error_message = "arch must be either x86_64 or aarch64."
  }
}

variable "control_plane_count" {
  description = "Number of control-plane nodes. Use 1 for single-node or an odd number (3, 5) for Raft HA."
  type        = number
  default     = 3

  validation {
    condition     = var.control_plane_count >= 1 && var.control_plane_count % 2 == 1
    error_message = "control_plane_count must be an odd positive integer (1, 3, 5)."
  }
}

variable "control_plane_private_ips" {
  description = "Optional static private IPv4 addresses for control-plane nodes (length must match control_plane_count when set)."
  type        = list(string)
  default     = []
}

variable "api_endpoint_host" {
  description = "Hostname or IP of the control-plane API endpoint (load balancer or first control-plane node) used by workers."
  type        = string
  default     = "127.0.0.1"
}

variable "kubeconfig_endpoint_host" {
  description = "Public Load Balancer IP or DNS name used in generated /etc/tachyk/kubeconfig and server certificate SANs. Falls back to api_endpoint_host or the node's IP when empty."
  type        = string
  default     = ""
}

variable "cluster_cidr" {
  description = "Cluster-wide IPv4 CIDR block for pod networking."
  type        = string
  default     = "10.244.0.0/16"
}

variable "node_cidr_mask_size" {
  description = "Prefix length of the per-node pod CIDR carved from cluster_cidr."
  type        = number
  default     = 24
}

variable "overlay_mode" {
  description = "Pod network overlay mode: vxlan, wireguard, or none."
  type        = string
  default     = "vxlan"

  validation {
    condition     = contains(["vxlan", "wireguard", "none"], var.overlay_mode)
    error_message = "overlay_mode must be one of: vxlan, wireguard, none."
  }
}

variable "overlay_port" {
  description = "UDP port used by the pod network overlay (4789 for VXLAN, 51820 for WireGuard)."
  type        = number
  default     = 4789
}

variable "raft_port" {
  description = "TCP port used for Raft peer-to-peer consensus RPCs."
  type        = number
  default     = 7501
}

variable "native_api_port" {
  description = "TCP port used for the native tachyk binary RPC API."
  type        = number
  default     = 7443
}

variable "k8s_api_port" {
  description = "TCP port used for the Kubernetes API compatibility listener."
  type        = number
  default     = 6443
}

variable "enable_rbac" {
  description = "Enable built-in in-memory RBAC enforcement on tachyk serve (required by default when --k8s-http is enabled)."
  type        = bool
  default     = true
}

variable "k8s_trust_proxy_headers" {
  description = "Trust X-Remote-User and X-Remote-Group headers from an authenticating reverse proxy (--k8s-trust-proxy-headers). Only takes effect when mTLS (--tls-client-ca) is configured."
  type        = bool
  default     = false
}

variable "insecure_cleartext_http" {
  description = "Explicitly opt in to --insecure-cleartext-http on tachyk serve (isolated local/dev testing only; never enable in production)."
  type        = bool
  default     = false
}

variable "enable_audit_log" {
  description = "Write non-blocking JSONL security audit logs to /var/log/tachyk/audit.jsonl."
  type        = bool
  default     = true
}

variable "audit_policy_level" {
  description = "Security audit policy level: none, metadata (default), request, or request-response."
  type        = string
  default     = "metadata"

  validation {
    condition     = contains(["none", "metadata", "request", "request-response"], var.audit_policy_level)
    error_message = "audit_policy_level must be none, metadata, request, or request-response."
  }
}

variable "audit_log_max_size" {
  description = "Maximum audit log file size in MiB before rotation."
  type        = number
  default     = 100

  validation {
    condition     = var.audit_log_max_size >= 0 && floor(var.audit_log_max_size) == var.audit_log_max_size && var.audit_log_max_size <= 2147483647
    error_message = "audit_log_max_size must be a non-negative integer no greater than 2147483647."
  }
}

variable "audit_log_max_backups" {
  description = "Maximum number of rotated audit log backup files to retain."
  type        = number
  default     = 10

  validation {
    condition     = var.audit_log_max_backups >= 0 && floor(var.audit_log_max_backups) == var.audit_log_max_backups && var.audit_log_max_backups <= 2147483647
    error_message = "audit_log_max_backups must be a non-negative integer no greater than 2147483647."
  }
}

variable "audit_log_max_age" {
  description = "Maximum age in days for rotated audit log backup files."
  type        = number
  default     = 30

  validation {
    condition     = var.audit_log_max_age >= 0 && floor(var.audit_log_max_age) == var.audit_log_max_age && var.audit_log_max_age <= 2147483647
    error_message = "audit_log_max_age must be a non-negative integer no greater than 2147483647."
  }
}

variable "pod_security_default_level" {
  description = "Cluster-wide default Pod Security Admission level (restricted, baseline, or privileged)."
  type        = string
  default     = "restricted"

  validation {
    condition     = contains(["restricted", "baseline", "privileged"], var.pod_security_default_level)
    error_message = "pod_security_default_level must be restricted, baseline, or privileged."
  }
}

variable "pod_security_exempt_namespaces" {
  description = "Comma-separated namespaces exempted from cluster-wide default Pod Security Admission."
  type        = string
  default     = "kube-system,kube-public,kube-node-lease,tachyk-system"

  validation {
    condition     = var.pod_security_exempt_namespaces == "" || (can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?(,[a-z0-9]([-a-z0-9]*[a-z0-9])?)*$", var.pod_security_exempt_namespaces)) && length(regexall("[^a-z0-9,-]", var.pod_security_exempt_namespaces)) == 0 && alltrue([for n in split(",", var.pod_security_exempt_namespaces) : length(n) <= 63]))
    error_message = "pod_security_exempt_namespaces must be empty or a comma-separated list of valid Kubernetes namespace names."
  }
}

variable "default_seccomp_runtime_default" {
  description = "Automatically apply seccompProfile.type=RuntimeDefault when a pod specifies none."
  type        = bool
  default     = true
}

variable "default_user_namespaces" {
  description = "Automatically set hostUsers=false on non-exempt pods when supported by the kernel (auto, always, or never)."
  type        = string
  default     = "auto"

  validation {
    condition     = contains(["auto", "always", "never"], var.default_user_namespaces)
    error_message = "default_user_namespaces must be auto, always, or never."
  }
}

variable "schedule_on_control_plane" {
  description = "Run tachyk agent on control-plane nodes so workloads can be scheduled on them."
  type        = bool
  default     = true
}

variable "tls_ca_pem" {
  description = "PEM-encoded cluster CA certificate for mTLS. If empty, nodes bootstrap local PKI via tachyk cert."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tls_server_cert_pem" {
  description = "PEM-encoded server certificate for mTLS on :6443 and :7443."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tls_server_key_pem" {
  description = "PEM-encoded server private key for mTLS."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tls_client_cert_pem" {
  description = "PEM-encoded client certificate for node agents and networking daemons."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tls_client_key_pem" {
  description = "PEM-encoded client private key for node agents and networking daemons."
  type        = string
  default     = ""
  sensitive   = true
}

variable "ssh_public_key" {
  description = "Optional SSH public key injected into cloud-init."
  type        = string
  default     = ""
}

variable "extra_serve_args" {
  description = "Additional CLI arguments appended to tachyk serve."
  type        = list(string)
  default     = []
}

variable "extra_agent_args" {
  description = "Additional CLI arguments appended to tachyk agent."
  type        = list(string)
  default     = []
}

variable "addon_manifests" {
  description = "Optional Kubernetes add-on manifests written to /etc/tachyk/manifests on the first control-plane node. Keys are file names (for example 10-hcloud-secret.yaml), values are manifest contents. Files are created with mode 0600."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for name in keys(var.addon_manifests) : can(regex("^[A-Za-z0-9][A-Za-z0-9._-]*$", name))])
    error_message = "addon_manifests keys must be plain file names without directory separators."
  }
}

variable "enable_pin_cores" {
  description = "Enable best-effort CPU core pinning for the dedicated WAL writer thread (--pin-cores)."
  type        = bool
  default     = false
}

variable "enable_mlock" {
  description = "Enable best-effort mlockall() to lock control-plane memory in RAM (--mlock)."
  type        = bool
  default     = false
}

variable "secret_memory" {
  description = "Storage backend for long-lived key material: auto, memfd-secret, or mmap (--secret-memory). auto uses memfd_secret(2) pages removed from the kernel direct map when available and falls back to mlock'ed memory excluded from core dumps."
  type        = string
  default     = "auto"

  validation {
    condition     = contains(["auto", "memfd-secret", "mmap"], var.secret_memory)
    error_message = "secret_memory must be one of auto, memfd-secret, or mmap."
  }
}

variable "enable_landlock" {
  description = "Enable Linux Landlock LSM self-sandboxing and PR_SET_NO_NEW_PRIVS on tachyk serve (--landlock)."
  type        = bool
  default     = false
}

variable "enable_seccomp" {
  description = "Enable Linux Seccomp-BPF syscall filtering on tachyk serve (--seccomp)."
  type        = bool
  default     = false
}

variable "enable_workload_seccomp" {
  description = "Enable Linux Seccomp-BPF syscall filtering for spawned pod workloads in tachyk agent (--seccomp)."
  type        = bool
  default     = false
}

variable "disable_io_uring" {
  description = "Disable Linux io_uring WAL backend and force pwrite+fdatasync (--disable-io-uring)."
  type        = bool
  default     = false
}


variable "enable_io_uring" {
  description = "Opt in to the Linux io_uring WAL backend (--enable-io-uring). Default false: tachyk uses pwrite+fdatasync, which reduces kernel attack surface and was faster for durable writes in the 2026-12-30 Hetzner cx23 benchmark."
  type        = bool
  default     = false
}

variable "strict_kernel" {
  description = "Refuse to start tachyk serve and tachyk agent when required Linux kernel security features are missing (--strict-kernel)."
  type        = bool
  default     = false
}

variable "apply_kernel_sysctls" {
  description = "Apply KSPP-aligned, Kubernetes-compatible kernel hardening sysctls at startup (--apply-kernel-sysctls)."
  type        = bool
  default     = false
}

variable "host_firewall" {
  description = "Install the nftables default-deny inbound host firewall on control-plane nodes (--host-firewall). TCP 6443 stays open; SSH and NodePorts are configurable; the native API (7443), Raft (7500-7599), and WireGuard (51820/51821) ports accept only cluster peers."
  type        = bool
  default     = false
}

variable "host_firewall_ssh_ports" {
  description = "Comma-separated SSH TCP ports allowed by host_firewall, or off (--host-firewall-ssh-ports)."
  type        = string
  default     = "22"
}

variable "host_firewall_node_ports" {
  description = "NodePort range allowed by host_firewall as START-END, or off (--host-firewall-node-ports)."
  type        = string
  default     = "30000-32767"
}

variable "host_firewall_peers" {
  description = "Additional cluster peer IP addresses allowed to reach peer-only ports through host_firewall (--host-firewall-peers)."
  type        = list(string)
  default     = []
}

variable "io_uring_net" {
  description = "Linux io_uring network receive with provided buffer rings mode: auto, on, or off (--io-uring-net). Default off, matching tachyk serve."
  type        = string
  default     = "off"

  validation {
    condition     = contains(["auto", "on", "off"], var.io_uring_net)
    error_message = "io_uring_net must be one of: auto, on, off."
  }
}

variable "ktls" {
  description = "Linux kernel TLS (kTLS) offload mode for tachyk serve (--ktls): off, auto, or on (always off in FIPS builds)."
  type        = string
  default     = "off"

  validation {
    condition     = contains(["off", "auto", "on"], var.ktls)
    error_message = "ktls must be one of: off, auto, on."
  }
}

variable "raft_mtls" {
  description = "Enable mutual TLS on Raft peer connections for tachyk serve (--raft-mtls). Default true: multi-member clusters refuse plaintext peer RPCs. Requires peer certificates whose SAN covers localhost."
  type        = bool
  default     = true
}

variable "raft_mtls_client_cert" {
  description = "Optional client certificate path presented on outgoing Raft peer connections when raft_mtls is true (--raft-mtls-client-cert). Empty uses the serve TLS certificate, or /etc/tachyk/pki/admin.crt when that file exists and the serve certificate is server-auth only."
  type        = string
  default     = ""
}

variable "insecure_raft_plaintext" {
  description = "Explicitly opt in to plaintext Raft peer RPCs on multi-member clusters (--insecure-raft-plaintext). Isolated test networks only; never enable in production. When true, raft_mtls is not enabled automatically."
  type        = bool
  default     = false
}

variable "raft_mtls_client_key" {
  description = "Optional private key path for raft_mtls_client_cert (--raft-mtls-client-key)."
  type        = string
  default     = ""
}

variable "enable_durable_bindings" {
  description = "Wait for fdatasync durability on every scheduler binding batch (--durable-bindings)."
  type        = bool
  default     = false
}

variable "enable_sockmap" {
  description = "Enable opt-in eBPF SOCKMAP/SK_MSG socket redirection in tachyk net with splice(2) fallback (--sockmap)."
  type        = bool
  default     = false
}

variable "enable_ebpf_lb" {
  description = "Enable eBPF Service load balancing (cgroup/connect4, connect6, sockops) on tachyk net (--ebpf-lb) with automatic fallback to netlink nf_tables."
  type        = bool
  default     = false
}

variable "enable_ebpf_policy" {
  description = "Enable eBPF NetworkPolicy enforcement on TCX/TC or cgroup hooks on tachyk net (--ebpf-policy) with automatic fallback."
  type        = bool
  default     = false
}


variable "enable_xdp_nodeport" {
  description = "Enable the opt-in XDP NodePort and ClusterIP ingress fast path on tachyk net (--xdp-nodeport) with automatic native/generic XDP detection and fallback to the existing service proxy path."
  type        = bool
  default     = false
}

variable "xdp_iface" {
  description = "Optional uplink network interface name for XDP NodePort attachment (tachyk net --xdp-iface). Empty auto-detects the default-route uplink."
  type        = string
  default     = ""

  validation {
    condition     = var.xdp_iface == "" || can(regex("^[A-Za-z0-9_.:-]{1,15}$", var.xdp_iface))
    error_message = "xdp_iface must be empty or a Linux interface name of at most 15 characters."
  }
}

variable "proxy_bind" {
  description = "Optional TCP bind address (host:port) for the tachyk net L4 service proxy (--proxy-bind). Empty keeps the proxy disabled unless proxy_service is set; when only proxy_service is set, tachyk net binds 127.0.0.1:8080."
  type        = string
  default     = ""

  validation {
    condition     = var.proxy_bind == "" || can(regex("^\\[?[0-9A-Fa-f:.]+\\]?:[0-9]{1,5}$", var.proxy_bind))
    error_message = "proxy_bind must be empty or a host:port socket address such as 127.0.0.1:8080 or [::1]:8080."
  }
}

variable "proxy_service" {
  description = "Optional target service (<namespace>/<name>) that the tachyk net L4 service proxy routes traffic to (--proxy-service). Empty leaves the proxy target unset."
  type        = string
  default     = ""

  validation {
    condition     = var.proxy_service == "" || can(regex("^[a-z0-9]([-a-z0-9.]*[a-z0-9])?/[a-z0-9]([-a-z0-9.]*[a-z0-9])?$", var.proxy_service))
    error_message = "proxy_service must be empty or <namespace>/<name> using lowercase DNS-label characters."
  }
}

variable "dns_upstreams" {
  description = "Optional list of upstream DNS resolver socket addresses (host:port) passed as repeatable tachyk net --dns-upstream flags. Empty defaults to all nameservers in host /etc/resolv.conf."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for u in var.dns_upstreams : can(regex("^\\[?[0-9A-Fa-f:.]+\\]?:[0-9]{1,5}$", u))])
    error_message = "Every entry in dns_upstreams must be a host:port socket address such as 1.1.1.1:53 or [2606:4700:4700::1111]:53."
  }
}

variable "dns_cache_size" {
  description = "Maximum entries in the in-memory upstream DNS TTL cache passed as tachyk net --dns-cache-size (0 disables caching, default 4096)."
  type        = number
  default     = 4096

  validation {
    condition     = var.dns_cache_size >= 0 && floor(var.dns_cache_size) == var.dns_cache_size
    error_message = "dns_cache_size must be a non-negative integer."
  }
}

variable "agent_runtime" {
  description = "Container isolation backend passed to tachyk agent --runtime: auto, oci, linux-ns, or sandbox."
  type        = string
  default     = "auto"

  validation {
    condition     = contains(["auto", "oci", "linux-ns", "sandbox"], var.agent_runtime)
    error_message = "agent_runtime must be one of: auto, oci, linux-ns, sandbox."
  }
}

variable "pod_mtu" {
  description = "Optional MTU in bytes for pod interfaces, veth pairs, and the pod bridge (--pod-mtu). Null detects the MTU automatically from the uplink."
  type        = number
  default     = null

  validation {
    condition     = var.pod_mtu == null ? true : try(var.pod_mtu >= 68 && var.pod_mtu <= 65535 && floor(var.pod_mtu) == var.pod_mtu, false)
    error_message = "pod_mtu must be null or an integer between 68 and 65535."
  }
}

variable "overlay_mtu" {
  description = "Optional MTU in bytes for the VXLAN or WireGuard overlay device (--overlay-mtu). Null detects the MTU automatically from the uplink."
  type        = number
  default     = null

  validation {
    condition     = var.overlay_mtu == null ? true : try(var.overlay_mtu >= 68 && var.overlay_mtu <= 65535 && floor(var.overlay_mtu) == var.overlay_mtu, false)
    error_message = "overlay_mtu must be null or an integer between 68 and 65535."
  }
}

variable "overlay_interface" {
  description = "Optional underlay parent network interface for VXLAN overlay (--overlay-interface)."
  type        = string
  default     = ""
}

variable "overlay_wg_key_file" {
  description = "Optional path to the local WireGuard private key file (--overlay-wg-key-file, required when overlay_mode is wireguard)."
  type        = string
  default     = ""
}

variable "cni_mode" {
  description = "Pod CNI provider mode: builtin (tachyk-net) or external (Bring-Your-Own-CNI for Cilium, Calico/BGP, Flannel, Multus)."
  type        = string
  default     = "builtin"

  validation {
    condition     = contains(["builtin", "external"], var.cni_mode)
    error_message = "cni_mode must be builtin or external."
  }
}

variable "cni_conf_dir" {
  description = "Directory containing external CNI configuration files (.conflist/.conf/.json) passed to --cni-conf-dir."
  type        = string
  default     = "/etc/cni/net.d"
}

variable "cni_bin_dir" {
  description = "Directory containing external CNI plugin binaries (CNI_PATH) passed to --cni-bin-dir."
  type        = string
  default     = "/opt/cni/bin"
}

variable "image_store" {
  description = "Container image rootfs storage driver passed to --image-store: auto (composefs/EROFS with overlayfs fallback), composefs, or overlayfs."
  type        = string
  default     = "auto"

  validation {
    condition     = contains(["auto", "composefs", "overlayfs"], var.image_store)
    error_message = "image_store must be one of: auto, composefs, overlayfs."
  }
}

variable "enable_wg_auto_mesh" {
  description = "Enable optional node-to-node WireGuard auto-mesh key exchange and peer discovery (--wg-auto-mesh). Off by default."
  type        = bool
  default     = false
}

variable "enable_wg_relay" {
  description = "Enable optional control-plane UDP relay fallback for NAT-traversed WireGuard mesh peers (--wg-relay). Off by default."
  type        = bool
  default     = false
}

variable "wg_relay_addr" {
  description = "Optional UDP bind or endpoint address for the WireGuard mesh relay (--wg-relay-addr, e.g. 0.0.0.0:51821 or 203.0.113.10:51821). Leave empty to use the CLI default."
  type        = string
  default     = ""

  validation {
    condition     = var.wg_relay_addr == "" || can(regex("^[a-zA-Z0-9._:\\[\\]-]+$", var.wg_relay_addr))
    error_message = "wg_relay_addr must be empty or a valid host:port address without whitespace or shell metacharacters."
  }
}

variable "gateway_bind" {
  description = "Optional built-in Gateway API L7 HTTP reverse proxy listen address (host:port, e.g. 0.0.0.0:80) passed as tachyk serve --gateway-bind. Empty disables the HTTP gateway listener."
  type        = string
  default     = ""

  validation {
    condition     = var.gateway_bind == "" || can(regex("^\\[?[0-9A-Fa-f:.]+\\]?:[0-9]{1,5}$", var.gateway_bind))
    error_message = "gateway_bind must be empty or a host:port socket address such as 0.0.0.0:80."
  }
}

variable "gateway_https_bind" {
  description = "Optional built-in Gateway API L7 HTTPS (TLS SNI) reverse proxy listen address (host:port, e.g. 0.0.0.0:443) passed as tachyk serve --gateway-https-bind. Empty disables the HTTPS gateway listener."
  type        = string
  default     = ""

  validation {
    condition     = var.gateway_https_bind == "" || can(regex("^\\[?[0-9A-Fa-f:.]+\\]?:[0-9]{1,5}$", var.gateway_https_bind))
    error_message = "gateway_https_bind must be empty or a host:port socket address such as 0.0.0.0:443."
  }
}

variable "acme_email" {
  description = "Optional contact email for automatic ACME / Let's Encrypt TLS certificate registration passed as tachyk serve --acme-email."
  type        = string
  default     = ""

  validation {
    condition     = var.acme_email == "" || can(regex("^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$", var.acme_email))
    error_message = "acme_email must be empty or a valid email address."
  }
}

variable "acme_directory" {
  description = "Optional custom ACME v2 directory URL passed as tachyk serve --acme-directory (defaults to Let's Encrypt production, or staging when acme_staging is true)."
  type        = string
  default     = ""

  validation {
    condition     = var.acme_directory == "" || can(regex("^https?://[A-Za-z0-9._~:/?#%+=-]+$", var.acme_directory))
    error_message = "acme_directory must be empty or a valid http(s):// URL without whitespace."
  }
}

variable "acme_staging" {
  description = "Use Let's Encrypt staging ACME v2 directory for testing automatic TLS issuance (--acme-staging)."
  type        = bool
  default     = false
}

variable "acme_domains" {
  description = "Optional list of domain names for automatic ACME TLS provisioning passed as tachyk serve --acme-domains (in addition to Gateway HTTPS listener hostnames)."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for d in var.acme_domains : can(regex("^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?(\\.[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?)+$", d))])
    error_message = "Every entry in acme_domains must be a valid DNS hostname such as app.example.com."
  }
}

variable "encryption_provider_config" {
  description = "Optional path to a Kubernetes EncryptionConfiguration YAML/JSON file for Secrets encryption at rest passed as tachyk serve --encryption-provider-config."
  type        = string
  default     = ""

  validation {
    condition     = var.encryption_provider_config == "" || can(regex("^[A-Za-z0-9._/@:+-]+$", var.encryption_provider_config))
    error_message = "encryption_provider_config must be empty or a valid file path without whitespace or shell metacharacters."
  }
}

variable "secrets_encryption_key_file" {
  description = "Optional path to a 256-bit local KEK file for envelope encryption of Kubernetes Secrets at rest passed as tachyk serve --secrets-encryption-key-file."
  type        = string
  default     = ""

  validation {
    condition     = var.secrets_encryption_key_file == "" || can(regex("^[A-Za-z0-9._/@:+-]+$", var.secrets_encryption_key_file))
    error_message = "secrets_encryption_key_file must be empty or a valid file path without whitespace or shell metacharacters."
  }
}

variable "insecure_plaintext_secrets" {
  description = "Explicitly disable Secrets encryption at rest with --insecure-plaintext-secrets. Defaults to false; use only for isolated development and testing."
  type        = bool
  default     = false
  nullable    = false

  validation {
    condition     = var.insecure_plaintext_secrets == true || var.insecure_plaintext_secrets == false
    error_message = "insecure_plaintext_secrets must be true or false."
  }

  validation {
    condition     = !var.insecure_plaintext_secrets || (var.encryption_provider_config == "" && var.secrets_encryption_key_file == "")
    error_message = "insecure_plaintext_secrets cannot be enabled together with encryption_provider_config or secrets_encryption_key_file."
  }
}

variable "oidc_issuer_url" {
  description = "OpenID Connect issuer URL for kubectl/API SSO JWT authentication (passed to --oidc-issuer-url)."
  type        = string
  default     = ""
}

variable "oidc_client_id" {
  description = "Expected OpenID Connect client ID validated against the JWT aud claim (passed to --oidc-client-id)."
  type        = string
  default     = ""
}

variable "oidc_username_claim" {
  description = "JWT claim mapped to the Kubernetes username (passed to --oidc-username-claim, default sub)."
  type        = string
  default     = "sub"
}

variable "oidc_username_prefix" {
  description = "Optional prefix prepended to OIDC usernames (passed to --oidc-username-prefix, e.g. oidc:)."
  type        = string
  default     = ""
}

variable "oidc_groups_claim" {
  description = "Optional JWT claim mapped to Kubernetes RBAC groups (passed to --oidc-groups-claim)."
  type        = string
  default     = ""
}

variable "oidc_groups_prefix" {
  description = "Optional prefix prepended to each OIDC group name (passed to --oidc-groups-prefix, e.g. oidc:)."
  type        = string
  default     = ""
}

variable "oidc_required_claims" {
  description = "List of required JWT claims in key=value format (each passed as --oidc-required-claim)."
  type        = list(string)
  default     = []
}

variable "oidc_ca_file" {
  description = "Optional PEM CA certificate bundle path for TLS verification against the OIDC provider (passed to --oidc-ca-file)."
  type        = string
  default     = ""
}

variable "registry_mirror" {
  description = "Optional OCI image registry mirror URL (e.g. http://10.0.0.10:5000) passed to tachyk agent and tachyk join via --registry-mirror."
  type        = string
  default     = ""

  validation {
    condition     = var.registry_mirror == "" || can(regex("^https?://[A-Za-z0-9._:\\[\\]-]+$", var.registry_mirror))
    error_message = "registry_mirror must be empty or a valid http:// or https:// URL without spaces."
  }
}

variable "enable_registry_mirror" {
  description = "Run the built-in OCI Distribution v2 pull-through cache / registry mirror (tachyk registry serve) on control-plane nodes."
  type        = bool
  default     = false
}

variable "registry_mirror_bind" {
  description = "TCP listen address passed to tachyk registry serve --bind."
  type        = string
  default     = "0.0.0.0:5000"

  validation {
    condition     = can(regex("^\\[?[0-9A-Fa-f:.]+\\]?:[0-9]{1,5}$", var.registry_mirror_bind))
    error_message = "registry_mirror_bind must be a host:port socket address such as 0.0.0.0:5000."
  }
}

variable "registry_mirror_cache_dir" {
  description = "Directory for content-addressed SHA-256 blobs and manifest metadata passed to tachyk registry serve --cache-dir."
  type        = string
  default     = "/var/lib/tachyk/registry-cache"
}

variable "registry_mirror_max_cache_bytes" {
  description = "Maximum disk cache size in bytes passed to tachyk registry serve --max-cache-bytes (0 disables LRU eviction)."
  type        = number
  default     = 10737418240

  validation {
    condition     = var.registry_mirror_max_cache_bytes >= 0 && floor(var.registry_mirror_max_cache_bytes) == var.registry_mirror_max_cache_bytes
    error_message = "registry_mirror_max_cache_bytes must be a non-negative integer."
  }
}

variable "registry_mirror_upstreams" {
  description = "Repeatable <host>=<http(s)://upstream> rewrite rules passed to tachyk registry serve --mirror."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for m in var.registry_mirror_upstreams : can(regex("^[A-Za-z0-9._:-]+=https?://[A-Za-z0-9._:/\\[\\]-]+$", m))])
    error_message = "Every entry in registry_mirror_upstreams must be in <host>=<http(s)://upstream> format."
  }
}

variable "registry_mirror_offline" {
  description = "Run tachyk registry serve in strict air-gap --offline mode with zero outbound network calls."
  type        = bool
  default     = false
}

variable "s3_backup_endpoint" {
  description = "Optional custom S3-compatible endpoint URL for scheduled cluster backups (AWS S3, Cloudflare R2, Hetzner, Scaleway, MinIO)."
  type        = string
  default     = ""

  validation {
    condition     = var.s3_backup_endpoint == "" || can(regex("^https?://", var.s3_backup_endpoint))
    error_message = "s3_backup_endpoint must be empty or start with http:// or https://."
  }
}

variable "s3_backup_bucket" {
  description = "Optional S3 bucket name for scheduled cluster backups (enables background backup loop when set with s3_backup_interval)."
  type        = string
  default     = ""
}

variable "s3_backup_region" {
  description = "S3 region name for scheduled cluster backups (e.g. us-east-1, auto, eu-central-1, fr-par)."
  type        = string
  default     = "us-east-1"
}

variable "s3_backup_prefix" {
  description = "Object key prefix for scheduled S3 cluster backups."
  type        = string
  default     = "tachyk-backups"
}

variable "s3_backup_interval" {
  description = "Interval between scheduled S3 cluster backups (e.g. 15m, 1h, 6h, 24h). Requires s3_backup_bucket."
  type        = string
  default     = ""
}

variable "s3_backup_retention" {
  description = "Number of recent scheduled S3 backups to retain (0 disables automatic pruning)."
  type        = number
  default     = 24

  validation {
    condition     = var.s3_backup_retention >= 0
    error_message = "s3_backup_retention must be >= 0."
  }
}

variable "s3_backup_keep_last" {
  description = "Tiered retention for scheduled S3 backups: always keep the N newest backups. Setting any tiered retention variable replaces count-based s3_backup_retention. null leaves it unset."
  type        = number
  default     = null

  validation {
    condition     = var.s3_backup_keep_last == null || var.s3_backup_keep_last >= 0
    error_message = "s3_backup_keep_last must be null or >= 0."
  }
}

variable "s3_backup_keep_hourly" {
  description = "Tiered retention for scheduled S3 backups: keep the newest backup in each of the N most recent UTC hours that contain a backup. null leaves it unset."
  type        = number
  default     = null

  validation {
    condition     = var.s3_backup_keep_hourly == null || var.s3_backup_keep_hourly >= 0
    error_message = "s3_backup_keep_hourly must be null or >= 0."
  }
}

variable "s3_backup_keep_daily" {
  description = "Tiered retention for scheduled S3 backups: keep the newest backup in each of the N most recent UTC days that contain a backup. null leaves it unset."
  type        = number
  default     = null

  validation {
    condition     = var.s3_backup_keep_daily == null || var.s3_backup_keep_daily >= 0
    error_message = "s3_backup_keep_daily must be null or >= 0."
  }
}

variable "s3_backup_keep_weekly" {
  description = "Tiered retention for scheduled S3 backups: keep the newest backup in each of the N most recent ISO weeks (Monday 00:00 UTC) that contain a backup. null leaves it unset."
  type        = number
  default     = null

  validation {
    condition     = var.s3_backup_keep_weekly == null || var.s3_backup_keep_weekly >= 0
    error_message = "s3_backup_keep_weekly must be null or >= 0."
  }
}

variable "s3_backup_object_lock_days" {
  description = "Protect each scheduled S3 backup with S3 Object Lock retention for this many days (requires a bucket created with Object Lock enabled). null disables Object Lock."
  type        = number
  default     = null

  validation {
    condition     = var.s3_backup_object_lock_days == null || var.s3_backup_object_lock_days >= 1
    error_message = "s3_backup_object_lock_days must be null or >= 1."
  }
}

variable "s3_backup_object_lock_mode" {
  description = "S3 Object Lock retention mode for scheduled S3 backups: GOVERNANCE or COMPLIANCE (used with s3_backup_object_lock_days)."
  type        = string
  default     = "GOVERNANCE"

  validation {
    condition     = contains(["GOVERNANCE", "COMPLIANCE"], var.s3_backup_object_lock_mode)
    error_message = "s3_backup_object_lock_mode must be GOVERNANCE or COMPLIANCE."
  }
}

variable "s3_backup_encryption_key_file" {
  description = "Optional path on control-plane nodes to a 256-bit key file for client-side AEAD encryption of scheduled S3 backups."
  type        = string
  default     = ""
}

variable "s3_credentials_file" {
  description = "Optional path on control-plane nodes to an S3 credentials file (JSON or INI/env KEY=VALUE format) for scheduled S3 backups."
  type        = string
  default     = ""
}

variable "s3_backup_ca_file" {
  description = "Optional path on control-plane nodes to a PEM bundle with additional CA certificates trusted for the scheduled S3 backup endpoint over HTTPS (for example a private CA)."
  type        = string
  default     = ""
}

variable "maintenance_window" {
  description = "Optional maintenance window for opt-in automatic upgrades, for example \"Sun 02:00-04:00 Europe/Berlin\" or \"Daily 23:30-01:00 UTC\". Empty leaves the cluster maintenance configuration unchanged."
  type        = string
  default     = ""
}

variable "auto_upgrade" {
  description = "Automatic upgrade policy applied inside the maintenance window: none (default, opt-in), patch, or minor. Requires maintenance_window."
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "patch", "minor"], var.auto_upgrade)
    error_message = "auto_upgrade must be one of none, patch, or minor."
  }
}

variable "multi_tenancy_isolation" {
  description = "Enable cluster-wide strict multi-tenancy namespace isolation (blocks cross-namespace Service/DNS discovery and traffic by default and enforces baseline Pod Security Standards on tenant namespaces)."
  type        = bool
  default     = false
}

variable "enable_local_csi" {
  description = "Enable the built-in local-path CSI driver, default StorageClass (tachyk-local-path), and VolumeSnapshot controller (snapshot.storage.k8s.io/v1)."
  type        = bool
  default     = true
}

variable "local_storage_path" {
  description = "Local root directory for built-in local-path CSI persistent volumes and snapshots (--local-storage-path)."
  type        = string
  default     = "/var/lib/tachyk/local-path-provisioner"

  validation {
    condition     = length(trimspace(var.local_storage_path)) > 0 && startswith(var.local_storage_path, "/")
    error_message = "local_storage_path must be a non-empty absolute path."
  }
}

variable "audit_webhook_url" {
  description = "Optional Webhook SIEM sink URL for batched Kubernetes audit.k8s.io/v1 EventList POSTs."
  type        = string
  default     = ""

  validation {
    condition     = var.audit_webhook_url == "" || can(regex("^https?://", var.audit_webhook_url))
    error_message = "audit_webhook_url must be empty or start with http:// or https://."
  }
}

variable "audit_otlp_endpoint" {
  description = "Optional OpenTelemetry OTLP/HTTP JSON endpoint for SIEM audit log streaming (/v1/logs)."
  type        = string
  default     = ""

  validation {
    condition     = var.audit_otlp_endpoint == "" || can(regex("^https?://", var.audit_otlp_endpoint))
    error_message = "audit_otlp_endpoint must be empty or start with http:// or https://."
  }
}

variable "audit_s3_bucket" {
  description = "Optional S3 bucket name for partitioned JSONL SIEM audit log archival."
  type        = string
  default     = ""
}

variable "audit_s3_endpoint" {
  description = "Optional custom S3-compatible endpoint URL for SIEM audit log archival (Cloudflare R2, MinIO, Hetzner/Scaleway S3)."
  type        = string
  default     = ""

  validation {
    condition     = var.audit_s3_endpoint == "" || can(regex("^https?://", var.audit_s3_endpoint))
    error_message = "audit_s3_endpoint must be empty or start with http:// or https://."
  }
}

variable "audit_s3_region" {
  description = "AWS/S3 region used for SigV4 signing of S3 SIEM audit uploads."
  type        = string
  default     = "us-east-1"
}

variable "audit_s3_prefix" {
  description = "Key prefix for partitioned S3 JSONL SIEM audit objects (prefix/YYYY/MM/DD/HH/...jsonl.gz)."
  type        = string
  default     = "tachyk-audit"
}

variable "audit_policy_file" {
  description = "Optional path on control-plane nodes to a Kubernetes audit.k8s.io/v1 Policy YAML/JSON file."
  type        = string
  default     = ""
}

variable "spiffe_trust_domain" {
  description = "SPIFFE trust domain for the built-in workload identity CA and pod SVIDs (--spiffe-trust-domain)."
  type        = string
  default     = "cluster.local"
}

variable "spiffe_svid_ttl" {
  description = "Default lifetime for issued pod X.509-SVIDs and JWT-SVIDs (e.g. 30m, 1h, 24h) (--spiffe-svid-ttl)."
  type        = string
  default     = "1h"
}

variable "enable_pod_mtls" {
  description = "Automatically project SPIFFE X.509-SVID and JWT-SVID bundles into all pods for zero-config pod-to-pod mTLS (--enable-pod-mtls)."
  type        = bool
  default     = false
}

variable "enable_gpu_cdi" {
  description = "Enable zero-config NVIDIA CDI and host GPU auto-detection (--enable-gpu-cdi). Enabled by default with zero overhead on CPU-only hosts."
  type        = bool
  default     = true
}

variable "gpu_cdi_dir" {
  description = "Optional comma-separated CDI specification directories passed to --gpu-cdi-dir (defaults to /etc/cdi,/var/run/cdi when empty)."
  type        = string
  default     = ""

  validation {
    condition     = var.gpu_cdi_dir == "" || can(regex("^[a-zA-Z0-9._/,:-]+$", var.gpu_cdi_dir))
    error_message = "gpu_cdi_dir must be empty or a valid path list without whitespace or shell metacharacters."
  }
}

variable "gpu_time_slicing_replicas" {
  description = "Number of logical schedulable GPU replicas per physical GPU passed to --gpu-time-slicing-replicas (default 1)."
  type        = number
  default     = 1

  validation {
    condition     = var.gpu_time_slicing_replicas >= 1 && floor(var.gpu_time_slicing_replicas) == var.gpu_time_slicing_replicas
    error_message = "gpu_time_slicing_replicas must be an integer >= 1."
  }
}

variable "node_problem_detector" {
  description = "Enable built-in Node Problem Detector continuous health monitoring on nodes (--node-problem-detector). Enabled by default."
  type        = bool
  default     = true
}

variable "npd_interval_secs" {
  description = "Node Problem Detector evaluation interval in seconds (--npd-interval-secs)."
  type        = number
  default     = 30

  validation {
    condition     = var.npd_interval_secs >= 1 && floor(var.npd_interval_secs) == var.npd_interval_secs
    error_message = "npd_interval_secs must be an integer >= 1."
  }
}

variable "npd_disk_pressure_pct" {
  description = "Disk usage percentage threshold triggering DiskPressure (--npd-disk-pressure-pct, 1..=100)."
  type        = number
  default     = 85

  validation {
    condition     = var.npd_disk_pressure_pct >= 1 && var.npd_disk_pressure_pct <= 100 && floor(var.npd_disk_pressure_pct) == var.npd_disk_pressure_pct
    error_message = "npd_disk_pressure_pct must be an integer between 1 and 100."
  }
}

variable "npd_memory_pressure_pct" {
  description = "Memory usage percentage threshold triggering MemoryPressure (--npd-memory-pressure-pct, 1..=100)."
  type        = number
  default     = 90

  validation {
    condition     = var.npd_memory_pressure_pct >= 1 && var.npd_memory_pressure_pct <= 100 && floor(var.npd_memory_pressure_pct) == var.npd_memory_pressure_pct
    error_message = "npd_memory_pressure_pct must be an integer between 1 and 100."
  }
}

variable "npd_pid_pressure_pct" {
  description = "PID usage percentage threshold triggering PIDPressure (--npd-pid-pressure-pct, 1..=100)."
  type        = number
  default     = 85

  validation {
    condition     = var.npd_pid_pressure_pct >= 1 && var.npd_pid_pressure_pct <= 100 && floor(var.npd_pid_pressure_pct) == var.npd_pid_pressure_pct
    error_message = "npd_pid_pressure_pct must be an integer between 1 and 100."
  }
}

variable "npd_oom_burst_threshold" {
  description = "Number of OOM kills within the sliding window triggering FrequentOOM (--npd-oom-burst-threshold)."
  type        = number
  default     = 3

  validation {
    condition     = var.npd_oom_burst_threshold >= 1 && floor(var.npd_oom_burst_threshold) == var.npd_oom_burst_threshold
    error_message = "npd_oom_burst_threshold must be an integer >= 1."
  }
}

variable "auto_remediation" {
  description = "Enable control-plane automatic node remediation (cordon -> drain -> self-heal -> replace) via --auto-remediation. Off by default."
  type        = bool
  default     = false
}

variable "remediation_max_unavailable" {
  description = "Cluster-wide max-unavailable ceiling during automatic remediation (--remediation-max-unavailable, e.g. 1 or 25%)."
  type        = string
  default     = "1"

  validation {
    condition     = can(regex("^[0-9]+%?$", var.remediation_max_unavailable))
    error_message = "remediation_max_unavailable must be a non-negative integer count or percentage such as 1 or 25%."
  }
}

variable "remediation_cooldown" {
  description = "Per-node cooldown duration between automatic remediation escalations (--remediation-cooldown, e.g. 10m or 600s)."
  type        = string
  default     = "10m"

  validation {
    condition     = can(regex("^[0-9]+(ms|s|m|h)?$", var.remediation_cooldown))
    error_message = "remediation_cooldown must be a valid duration such as 30s, 10m, or 1h."
  }
}

variable "remediation_heartbeat_timeout" {
  description = "Node heartbeat staleness threshold before automatic remediation treats a node as unresponsive (--remediation-heartbeat-timeout)."
  type        = string
  default     = "60s"

  validation {
    condition     = can(regex("^[0-9]+(ms|s|m|h)?$", var.remediation_heartbeat_timeout))
    error_message = "remediation_heartbeat_timeout must be a valid duration such as 60s or 2m."
  }
}

variable "remediation_drain_grace_secs" {
  description = "Graceful pod eviction timeout in seconds during automatic node drain (--remediation-drain-grace-secs)."
  type        = number
  default     = 30

  validation {
    condition     = var.remediation_drain_grace_secs >= 0 && floor(var.remediation_drain_grace_secs) == var.remediation_drain_grace_secs
    error_message = "remediation_drain_grace_secs must be a non-negative integer."
  }
}

variable "remediation_provider" {
  description = "Cloud/provider hook for Stage 4 automatic node replacement (--remediation-provider: none, webhook, hetzner, scaleway, fly, bare-metal-ipxe)."
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "webhook", "hetzner", "scaleway", "fly", "bare-metal-ipxe"], var.remediation_provider)
    error_message = "remediation_provider must be one of: none, webhook, hetzner, scaleway, fly, bare-metal-ipxe."
  }
}

variable "remediation_webhook" {
  description = "Optional HTTP webhook URL invoked for Stage 4 automatic node replacement (--remediation-webhook)."
  type        = string
  default     = ""

  validation {
    condition     = var.remediation_webhook == "" || can(regex("^https?://[A-Za-z0-9._~:/?#%+=-]+$", var.remediation_webhook))
    error_message = "remediation_webhook must be empty or a valid http(s):// URL without whitespace."
  }
}

variable "remediation_dry_run" {
  description = "Run automatic node remediation in dry-run mode (--remediation-dry-run)."
  type        = bool
  default     = false
}

variable "remediation_max_unhealthy" {
  description = "Pause automatic remediation while more than this percentage, or at least this count, of the registered nodes are NotReady or have a stale heartbeat, for example 30% or 3 (--remediation-max-unhealthy). In percentage mode the brake also engages when three or more nodes are unhealthy at once, and it never engages for a single unhealthy node. Recovery handling (uncordoning nodes that became healthy again) is never blocked."
  type        = string
  default     = "30%"

  validation {
    condition     = can(regex("^([0-9]+|[0-9]{1,3}%)$", var.remediation_max_unhealthy))
    error_message = "remediation_max_unhealthy must be a non-negative count (e.g. 3) or a percentage (e.g. 30%)."
  }
}

variable "remediation_probe_target" {
  description = "The control plane opens a TCP connection to this host:port or http(s) URL before each remediation evaluation; if the connection fails, remediation pauses because the control plane itself may be partitioned (--remediation-probe-target). Empty disables the probe."
  type        = string
  default     = ""
}

variable "cloud_provider" {
  description = "Opt-in cloud provider integration (--cloud-provider: none or openstack; vendor-neutral default: none)."
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "openstack"], var.cloud_provider)
    error_message = "cloud_provider must be one of: none, openstack."
  }
}

variable "openstack_clouds_file" {
  description = "Optional path to OpenStack clouds.yaml for Nova/Keystone lifecycle integration (--openstack-clouds-file)."
  type        = string
  default     = ""

  validation {
    condition     = var.openstack_clouds_file == "" || can(regex("^[^[:space:]]+$", var.openstack_clouds_file))
    error_message = "openstack_clouds_file must be empty or a path without whitespace."
  }
}

variable "openstack_cloud" {
  description = "Optional cloud profile name inside OpenStack clouds.yaml (--openstack-cloud)."
  type        = string
  default     = ""

  validation {
    condition     = var.openstack_cloud == "" || can(regex("^[A-Za-z0-9._-]+$", var.openstack_cloud))
    error_message = "openstack_cloud must be empty or contain only alphanumeric characters, dots, underscores, or hyphens."
  }
}

variable "openstack_region" {
  description = "Optional OpenStack region name override for Keystone service catalog discovery (--openstack-region)."
  type        = string
  default     = ""

  validation {
    condition     = var.openstack_region == "" || can(regex("^[A-Za-z0-9._-]+$", var.openstack_region))
    error_message = "openstack_region must be empty or contain only alphanumeric characters, dots, underscores, or hyphens."
  }
}

variable "control_plane_failure_domains" {
  description = "Failure domain (zone, site, or rack) of each control-plane server, indexed like the control-plane nodes (tachyk serve --failure-domain, recorded in the Raft member metadata). Use an empty string for a node without a declared domain. Empty list disables the feature. tachyk never queries a cloud metadata service for this value."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.control_plane_failure_domains) == 0 || length(var.control_plane_failure_domains) == var.control_plane_count
    error_message = "control_plane_failure_domains must be empty or contain exactly one entry per control-plane node (control_plane_count)."
  }

  validation {
    condition     = alltrue([for d in var.control_plane_failure_domains : d == "" || can(regex("^[A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?$", d))])
    error_message = "Every control_plane_failure_domains entry must be empty or a valid Kubernetes label value (letters, digits, '-', '_', '.', at most 63 characters)."
  }
}

variable "worker_failure_domain" {
  description = "Failure domain (zone, site, or rack) of the worker node pool, stored as the node label topology.kubernetes.io/zone (tachyk agent --failure-domain and tachyk join --failure-domain). Empty leaves the label unset."
  type        = string
  default     = ""

  validation {
    condition     = var.worker_failure_domain == "" || can(regex("^[A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?$", var.worker_failure_domain))
    error_message = "worker_failure_domain must be empty or a valid Kubernetes label value (letters, digits, '-', '_', '.', at most 63 characters)."
  }
}
