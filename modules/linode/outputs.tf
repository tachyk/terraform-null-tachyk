output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via Linode NodeBalancer."
  value       = "https://${linode_nodebalancer.api.ipv4}:6443"
}

output "control_plane_ips" {
  description = "Public IPv4 addresses of control-plane instances."
  value       = linode_instance.control_plane[*].ip_address
}

output "worker_ips" {
  description = "Public IPv4 addresses of worker instances."
  value       = linode_instance.worker[*].ip_address
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh root@${linode_instance.control_plane[0].ip_address} cat /etc/tachyk/kubeconfig"
}
