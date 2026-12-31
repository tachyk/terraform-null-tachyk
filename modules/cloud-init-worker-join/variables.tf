variable "control_plane_url" {
  description = "Control-plane native API endpoint for tachyk join --url (e.g. 10.0.1.10:7443)."
  type        = string

  validation {
    condition     = length(trimspace(var.control_plane_url)) > 0
    error_message = "control_plane_url must not be empty."
  }
}

variable "join_token" {
  description = "Optional cluster join token passed to tachyk join --token."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tachyk_version" {
  description = "Release version of tachyk to download and verify with Cosign and SHA-256 (without leading v)."
  type        = string
  default     = "0.5.0"
}

variable "arch" {
  description = "Target CPU architecture: x86_64 or aarch64."
  type        = string
  default     = "x86_64"

  validation {
    condition     = contains(["x86_64", "aarch64"], var.arch)
    error_message = "arch must be x86_64 or aarch64."
  }
}

variable "node_name" {
  description = "Optional worker node name override (defaults to host FQDN at boot)."
  type        = string
  default     = ""
}

variable "runtime" {
  description = "Container isolation backend: auto, oci, linux-ns, or sandbox."
  type        = string
  default     = "auto"

  validation {
    condition     = contains(["auto", "oci", "linux-ns", "sandbox"], var.runtime)
    error_message = "runtime must be one of: auto, oci, linux-ns, sandbox."
  }
}

variable "overlay_mode" {
  description = "Pod network overlay mode: none, vxlan, or wireguard."
  type        = string
  default     = "vxlan"

  validation {
    condition     = contains(["none", "vxlan", "wireguard"], var.overlay_mode)
    error_message = "overlay_mode must be none, vxlan, or wireguard."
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
  description = "Optional underlay parent interface for VXLAN overlay (--overlay-interface)."
  type        = string
  default     = ""
}

variable "overlay_port" {
  description = "Overlay UDP port (VXLAN: 4789/8472; WireGuard: 51820)."
  type        = number
  default     = 4789
}

variable "overlay_wg_key_file" {
  description = "Path to the WireGuard private key file on the worker node."
  type        = string
  default     = ""
}

variable "enable_sockmap" {
  description = "Enable opt-in eBPF SOCKMAP/SK_MSG socket redirection in tachyk net (--sockmap)."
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

variable "enable_seccomp" {
  description = "Enable Linux Seccomp-BPF syscall filtering for spawned pod workloads in tachyk join (--seccomp)."
  type        = bool
  default     = false
}

variable "enable_landlock" {
  description = "Enable Linux Landlock LSM filesystem confinement for spawned pod workloads in tachyk join (--landlock)."
  type        = bool
  default     = false
}

variable "node_labels" {
  description = "Extra Kubernetes node labels passed to tachyk join as repeatable --label KEY=VALUE flags."
  type        = map(string)
  default     = {}
}

variable "tls_ca_pem" {
  description = "Optional PEM-encoded cluster CA certificate for mTLS."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tls_client_cert_pem" {
  description = "Optional PEM-encoded client certificate for mTLS."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tls_client_key_pem" {
  description = "Optional PEM-encoded client private key for mTLS."
  type        = string
  default     = ""
  sensitive   = true
}

variable "ssh_public_key" {
  description = "Optional SSH public key injected into cloud-init."
  type        = string
  default     = ""
}

variable "extra_join_args" {
  description = "Additional CLI arguments appended to tachyk join."
  type        = list(string)
  default     = []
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

variable "registry_mirror" {
  description = "Optional OCI image registry mirror URL (e.g. http://10.0.0.10:5000) passed to tachyk join via --registry-mirror."
  type        = string
  default     = ""

  validation {
    condition     = var.registry_mirror == "" || can(regex("^https?://[A-Za-z0-9._:\\[\\]-]+$", var.registry_mirror))
    error_message = "registry_mirror must be empty or a valid http:// or https:// URL without spaces."
  }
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
  description = "Enable built-in Node Problem Detector continuous health monitoring on this worker (--node-problem-detector). Enabled by default."
  type        = bool
  default     = true
}

variable "npd_interval_secs" {
  description = "Node Problem Detector evaluation interval in seconds (--npd-interval-secs)."
  type        = number
  default     = 30
}

variable "npd_disk_pressure_pct" {
  description = "Disk usage percentage threshold triggering DiskPressure (--npd-disk-pressure-pct, 1..=100)."
  type        = number
  default     = 85
}

variable "npd_memory_pressure_pct" {
  description = "Memory usage percentage threshold triggering MemoryPressure (--npd-memory-pressure-pct, 1..=100)."
  type        = number
  default     = 90
}

variable "npd_pid_pressure_pct" {
  description = "PID usage percentage threshold triggering PIDPressure (--npd-pid-pressure-pct, 1..=100)."
  type        = number
  default     = 85
}

variable "npd_oom_burst_threshold" {
  description = "Number of OOM kills within the sliding window triggering FrequentOOM (--npd-oom-burst-threshold)."
  type        = number
  default     = 3
}

variable "cloud_provider" {
  description = "Opt-in cloud provider metadata discovery (--cloud-provider: none or openstack; default: none)."
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "openstack"], var.cloud_provider)
    error_message = "cloud_provider must be one of: none, openstack."
  }
}

variable "failure_domain" {
  description = "Failure domain (zone, site, or rack) of this worker, stored as the node label topology.kubernetes.io/zone (tachyk join --failure-domain). Empty leaves the label unset."
  type        = string
  default     = ""

  validation {
    condition     = var.failure_domain == "" || can(regex("^[A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?$", var.failure_domain))
    error_message = "failure_domain must be empty or a valid Kubernetes label value (letters, digits, '-', '_', '.', at most 63 characters)."
  }
}
