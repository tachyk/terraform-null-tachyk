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
