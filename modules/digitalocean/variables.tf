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

variable "region" {
  description = "DigitalOcean region slug (fra1, nyc3, sfo3, sgp1, ams3)."
  type        = string
  default     = "fra1"
}

variable "vpc_cidr" {
  description = "DigitalOcean VPC CIDR range."
  type        = string
  default     = "10.24.0.0/20"
}

variable "control_plane_size" {
  description = "Droplet size slug for control-plane nodes."
  type        = string
  default     = "c-2"
}

variable "worker_size" {
  description = "Droplet size slug for worker nodes."
  type        = string
  default     = "c-4"
}

variable "image" {
  description = "Droplet image slug."
  type        = string
  default     = "ubuntu-24-04-x64"
}
