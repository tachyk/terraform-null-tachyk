variable "pools" {
  description = "List of declarative tachyk NodePool specifications managed by the pure-Rust Cluster Node Autoscaler."
  type = list(object({
    name                      = string
    provider                  = optional(string, "hetzner")
    min_nodes                 = optional(number, 0)
    max_nodes                 = optional(number, 10)
    server_type               = string
    location                  = string
    image                     = optional(string, "ubuntu-24.04")
    ssh_keys                  = optional(list(string), [])
    network_id                = optional(string, null)
    network_ids               = optional(list(string), [])
    port_ids                  = optional(list(string), [])
    security_groups           = optional(list(string), [])
    server_group_id           = optional(string, null)
    config_drive              = optional(bool, true)
    openstack_clouds_file     = optional(string, null)
    openstack_cloud           = optional(string, null)
    openstack_region          = optional(string, null)
    join_url                  = string
    join_token_env            = optional(string, "TACHYK_JOIN_TOKEN")
    tachyk_version            = optional(string, "v0.5.1")
    download_base_url         = optional(string, null)
    sha256_amd64              = optional(string, null)
    sha256_arm64              = optional(string, null)
    runtime                   = optional(string, "auto")
    enable_seccomp            = optional(bool, false)
    enable_landlock           = optional(bool, false)
    overlay_mode              = optional(string, "none")
    labels                    = optional(map(string), {})
    taints                    = optional(list(string), [])
    scale_down_cooldown_secs  = optional(number, 300)
    provisioning_timeout_secs = optional(number, 300)
    node_cpu_millis           = optional(number, 2000)
    node_memory_mib           = optional(number, 4096)
  }))

  validation {
    condition     = length(var.pools) > 0
    error_message = "At least one node pool must be configured."
  }
}

variable "api_url" {
  description = "Kubernetes HTTP/JSON API endpoint watched by tachyk autoscaler run (--api)."
  type        = string
  default     = "http://127.0.0.1:8080"
}

variable "interval_secs" {
  description = "Reconciliation interval in seconds (--interval-secs)."
  type        = number
  default     = 15

  validation {
    condition     = var.interval_secs >= 1
    error_message = "interval_secs must be >= 1."
  }
}

variable "dry_run" {
  description = "Run the autoscaler in dry-run mode without creating or deleting cloud VMs (--dry-run)."
  type        = bool
  default     = false
}

variable "config_path" {
  description = "Filesystem path where node-pools.yaml is written on the host."
  type        = string
  default     = "/etc/tachyk/node-pools.yaml"
}

variable "env_file_path" {
  description = "Filesystem path to the 0600 systemd EnvironmentFile holding cloud provider credentials (e.g. HCLOUD_TOKEN and TACHYK_JOIN_TOKEN)."
  type        = string
  default     = "/etc/tachyk/autoscaler.env"
}
