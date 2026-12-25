output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via Exoscale NLB."
  value       = "https://${exoscale_nlb.api.ip_address}:6443"
}

output "control_plane_ips" {
  description = "Public IPv4 addresses of control-plane instances."
  value       = exoscale_compute_instance.control_plane[*].public_ip_address
}

output "worker_ips" {
  description = "Public IPv4 addresses of worker instances."
  value       = exoscale_compute_instance.worker[*].public_ip_address
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh ubuntu@${exoscale_compute_instance.control_plane[0].public_ip_address} sudo cat /etc/tachyk/kubeconfig"
}
