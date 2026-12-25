output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via OCI Network Load Balancer."
  value       = "https://${oci_network_load_balancer_network_load_balancer.api.ip_addresses[0].ip_address}:6443"
}

output "control_plane_ips" {
  description = "Public IPv4 addresses of control-plane instances."
  value       = oci_core_instance.control_plane[*].public_ip
}

output "worker_ips" {
  description = "Public IPv4 addresses of worker instances."
  value       = oci_core_instance.worker[*].public_ip
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh ubuntu@${oci_core_instance.control_plane[0].public_ip} sudo cat /etc/tachyk/kubeconfig"
}
