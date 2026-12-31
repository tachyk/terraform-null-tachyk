variable "enable_pin_cores" {
  description = "Enable best-effort WAL writer CPU core pinning (--pin-cores)."
  type        = bool
  default     = true
}

variable "enable_mlock" {
  description = "Enable best-effort mlockall() process memory locking (--mlock)."
  type        = bool
  default     = true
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
  description = "Enable Linux Landlock LSM self-sandboxing (--landlock)."
  type        = bool
  default     = true
}

variable "enable_seccomp" {
  description = "Enable Linux Seccomp-BPF syscall filtering for tachyk serve (--seccomp)."
  type        = bool
  default     = true
}

variable "enable_workload_seccomp" {
  description = "Enable Linux Seccomp-BPF syscall filtering for spawned pod workloads in tachyk agent (--seccomp)."
  type        = bool
  default     = true
}

variable "disable_io_uring" {
  description = "Disable Linux io_uring WAL backend (--disable-io-uring)."
  type        = bool
  default     = false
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
  description = "Enable opt-in eBPF SOCKMAP/SK_MSG socket redirection in tachyk net (--sockmap)."
  type        = bool
  default     = true
}
