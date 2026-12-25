output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint on the first control-plane node."
  value       = "https://${var.control_plane_ips[0]}:6443"
}

output "control_plane_ips" {
  description = "IPv4 addresses of control-plane VMs."
  value       = var.control_plane_ips
}

output "worker_ips" {
  description = "IPv4 addresses of worker VMs."
  value       = var.worker_ips
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh ubuntu@${var.control_plane_ips[0]} sudo cat /etc/tachyk/kubeconfig"
}
