output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via Vultr Load Balancer."
  value       = "https://${vultr_load_balancer.api.ipv4}:6443"
}

output "control_plane_ips" {
  description = "Public IPv4 addresses of control-plane instances."
  value       = vultr_instance.control_plane[*].main_ip
}

output "worker_ips" {
  description = "Public IPv4 addresses of worker instances."
  value       = vultr_instance.worker[*].main_ip
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh root@${vultr_instance.control_plane[0].main_ip} cat /etc/tachyk/kubeconfig"
}
