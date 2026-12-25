output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via GCP external TCP load balancer."
  value       = "https://${google_compute_address.api.address}:6443"
}

output "control_plane_ips" {
  description = "External IP addresses of control-plane nodes."
  value       = [for i in google_compute_instance.control_plane : i.network_interface[0].access_config[0].nat_ip]
}

output "worker_ips" {
  description = "External IP addresses of worker nodes."
  value       = [for i in google_compute_instance.worker : i.network_interface[0].access_config[0].nat_ip]
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh ubuntu@${google_compute_instance.control_plane[0].network_interface[0].access_config[0].nat_ip} sudo cat /etc/tachyk/kubeconfig"
}
