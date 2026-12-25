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

variable "zone" {
  description = "Scaleway availability zone."
  type        = string
  default     = "fr-par-1"
}

variable "region" {
  description = "Scaleway region."
  type        = string
  default     = "fr-par"
}

variable "control_plane_type" {
  description = "Scaleway instance type for control-plane nodes."
  type        = string
  default     = "DEV1-L"
}

variable "worker_type" {
  description = "Scaleway instance type for worker nodes."
  type        = string
  default     = "DEV1-L"
}

variable "image" {
  description = "Scaleway OS image slug."
  type        = string
  default     = "ubuntu_noble"
}

variable "enable_ccm" {
  description = "Deploy the Scaleway Cloud Controller Manager (Service type LoadBalancer and node lifecycle). Disabled by default."
  type        = bool
  default     = false
}

variable "enable_csi" {
  description = "Deploy the Scaleway CSI driver and the scw-bssd StorageClass. Disabled by default."
  type        = bool
  default     = false
}

variable "enable_cluster_autoscaler" {
  description = "Deploy the Cluster Autoscaler with the Scaleway provider, which scales Kapsule node pools of the cluster given by scw_kapsule_cluster_id. Disabled by default."
  type        = bool
  default     = false
}

variable "worker_min_count" {
  description = "Minimum number of worker nodes recorded for Cluster Autoscaler scaling."
  type        = number
  default     = 1

  validation {
    condition     = var.worker_min_count >= 0 && floor(var.worker_min_count) == var.worker_min_count
    error_message = "worker_min_count must be a non-negative integer."
  }
}

variable "worker_max_count" {
  description = "Maximum number of worker nodes recorded for Cluster Autoscaler scaling."
  type        = number
  default     = 5

  validation {
    condition     = var.worker_max_count >= var.worker_min_count && floor(var.worker_max_count) == var.worker_max_count
    error_message = "worker_max_count must be an integer greater than or equal to worker_min_count."
  }
}

variable "project_id" {
  description = "Scaleway Project ID stored in the kube-system/scaleway-secret Secret for the CCM and CSI driver. Required when enable_ccm or enable_csi is true."
  type        = string
  default     = ""

  validation {
    condition     = !(var.enable_ccm || var.enable_csi) || length(var.project_id) > 0
    error_message = "project_id must be set when enable_ccm or enable_csi is true."
  }
}

variable "scw_access_key" {
  description = "Scaleway API access key stored in the kube-system/scaleway-secret Secret. Required when enable_ccm, enable_csi, or enable_cluster_autoscaler is true."
  type        = string
  default     = ""
  sensitive   = true

  validation {
    condition     = !(var.enable_ccm || var.enable_csi || var.enable_cluster_autoscaler) || (length(var.scw_access_key) > 0 && length(var.scw_secret_key) > 0)
    error_message = "scw_access_key and scw_secret_key must be set when enable_ccm, enable_csi, or enable_cluster_autoscaler is true."
  }
}

variable "scw_secret_key" {
  description = "Scaleway API secret key stored in the kube-system/scaleway-secret Secret. Required when enable_ccm, enable_csi, or enable_cluster_autoscaler is true."
  type        = string
  default     = ""
  sensitive   = true
}

variable "scw_kapsule_cluster_id" {
  description = "Scaleway Kapsule cluster ID whose node pools the Cluster Autoscaler manages. Required when enable_cluster_autoscaler is true, because the Scaleway autoscaler provider scales Kapsule pools rather than Instances."
  type        = string
  default     = ""

  validation {
    condition     = !var.enable_cluster_autoscaler || length(var.scw_kapsule_cluster_id) > 0
    error_message = "scw_kapsule_cluster_id must be set when enable_cluster_autoscaler is true."
  }
}
