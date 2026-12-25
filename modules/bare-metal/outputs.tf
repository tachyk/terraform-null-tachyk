output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint."
  value       = "https://${local.api_host}:6443"
}

output "control_plane_ips" {
  description = "IPv4 addresses or hostnames of bare-metal control-plane nodes."
  value       = var.control_plane_hosts
}

output "worker_ips" {
  description = "IPv4 addresses or hostnames of bare-metal worker nodes."
  value       = var.worker_hosts
}

output "control_plane_user_data" {
  description = "Rendered cloud-init YAML payloads for bare-metal control-plane nodes (for PXE/Matchbox/iPXE)."
  value       = module.bootstrap.control_plane_user_data
  sensitive   = true
}

output "worker_user_data" {
  description = "Rendered cloud-init YAML payload for bare-metal worker nodes."
  value       = module.bootstrap.worker_user_data
  sensitive   = true
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh ${var.ssh_user}@${var.control_plane_hosts[0]} sudo cat /etc/tachyk/kubeconfig"
}
