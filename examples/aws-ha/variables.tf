variable "region" {
  description = "AWS region."
  type        = string
  default     = "eu-central-1"
}

variable "ssh_public_key" {
  description = "SSH public key for node administration."
  type        = string
}
