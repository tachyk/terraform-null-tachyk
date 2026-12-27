variable "cluster_name" {
  description = "Name of the tachyk cluster."
  type        = string
  default     = "tachyk"
}

variable "tachyk_version" {
  description = "tachyk release version to install (without leading 'v')."
  type        = string
  default     = "0.3.0"
}

variable "ssh_public_key" {
  description = "SSH public key installed on cluster nodes."
  type        = string
}

variable "cluster_cidr" {
  description = "Cluster-wide IPv4 pod CIDR."
  type        = string
  default     = "10.244.0.0/16"
}

variable "overlay_mode" {
  description = "Pod network overlay mode (vxlan, wireguard, or none)."
  type        = string
  default     = "vxlan"
}

variable "tls_ca_pem" {
  description = "Optional PEM-encoded cluster CA certificate for mTLS."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tls_server_cert_pem" {
  description = "Optional PEM-encoded server certificate for mTLS."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tls_server_key_pem" {
  description = "Optional PEM-encoded server private key for mTLS."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tls_client_cert_pem" {
  description = "Optional PEM-encoded client certificate for node agents."
  type        = string
  default     = ""
  sensitive   = true
}

variable "tls_client_key_pem" {
  description = "Optional PEM-encoded client private key for node agents."
  type        = string
  default     = ""
  sensitive   = true
}

variable "control_plane_hosts" {
  description = "IPv4 addresses or hostnames of bare-metal control-plane servers."
  type        = list(string)
}

variable "worker_hosts" {
  description = "IPv4 addresses or hostnames of bare-metal worker servers."
  type        = list(string)
  default     = []
}

variable "api_endpoint_host" {
  description = "Optional VIP or external load balancer hostname/IP for :6443. Defaults to first control-plane host."
  type        = string
  default     = ""
}

variable "ssh_user" {
  description = "SSH username with sudo privileges on bare-metal hosts."
  type        = string
  default     = "root"
}

variable "ssh_private_key" {
  description = "PEM-encoded SSH private key used to provision hosts when provision_via_ssh is true."
  type        = string
  default     = ""
  sensitive   = true
}

variable "provision_via_ssh" {
  description = "When true, push cloud-init payloads and execute tachyk bootstrap over SSH. When false, only render user-data outputs (e.g. for PXE/Matchbox)."
  type        = bool
  default     = false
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

variable "enable_durable_bindings" {
  description = "Wait for fdatasync durability on every scheduler binding batch (--durable-bindings)."
  type        = bool
  default     = false
}

variable "enable_sockmap" {
  description = "Enable opt-in eBPF SOCKMAP/SK_MSG socket redirection in tachyk net (--sockmap)."
  type        = bool
  default     = false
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

variable "overlay_interface" {
  description = "Optional underlay parent network interface for VXLAN overlay (--overlay-interface)."
  type        = string
  default     = ""
}

variable "overlay_wg_key_file" {
  description = "Optional path to the local WireGuard private key file (--overlay-wg-key-file)."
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
