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

variable "control_plane_count" {
  description = "Number of control-plane nodes (1, 3, or 5)."
  type        = number
  default     = 3

  validation {
    condition     = var.control_plane_count >= 1 && var.control_plane_count % 2 == 1
    error_message = "control_plane_count must be an odd positive integer."
  }
}

variable "worker_count" {
  description = "Number of worker nodes."
  type        = number
  default     = 2
}

variable "ssh_public_key" {
  description = "SSH public key installed on cluster nodes."
  type        = string
}

variable "ssh_allowed_cidrs" {
  description = "CIDR blocks allowed to reach SSH (port 22). Empty disables public SSH."
  type        = list(string)
  default     = []
}

variable "api_allowed_cidrs" {
  description = "CIDR blocks allowed to reach the Kubernetes API (port 6443)."
  type        = list(string)
  default     = ["0.0.0.0/0"]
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

variable "tags" {
  description = "Extra tags or labels applied to cluster resources."
  type        = map(string)
  default     = {}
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
