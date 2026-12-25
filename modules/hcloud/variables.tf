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

variable "location" {
  description = "Hetzner Cloud location (fsn1, nbg1, hel1, ash, hil)."
  type        = string
  default     = "fsn1"
}

variable "network_zone" {
  description = "Hetzner private network zone (eu-central or us-east)."
  type        = string
  default     = "eu-central"
}

variable "network_cidr" {
  description = "Private network IPv4 CIDR."
  type        = string
  default     = "10.23.0.0/16"
}

variable "subnet_cidr" {
  description = "Private subnet IPv4 CIDR."
  type        = string
  default     = "10.23.1.0/24"
}

variable "control_plane_server_type" {
  description = "Hetzner server type for control-plane nodes."
  type        = string
  default     = "ccx13"
}

variable "worker_server_type" {
  description = "Hetzner server type for worker nodes."
  type        = string
  default     = "ccx23"
}

variable "image" {
  description = "OS image slug."
  type        = string
  default     = "ubuntu-24.04"
}
