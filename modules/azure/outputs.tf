output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via Azure Standard Load Balancer."
  value       = "https://${azurerm_public_ip.lb.ip_address}:6443"
}

output "control_plane_ips" {
  description = "Public IP addresses of control-plane nodes."
  value       = azurerm_public_ip.cp[*].ip_address
}

output "worker_ips" {
  description = "Public IP addresses of worker nodes."
  value       = azurerm_public_ip.worker[*].ip_address
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.cp[0].ip_address} sudo cat /etc/tachyk/kubeconfig"
}
