output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint."
  value       = "https://${openstack_compute_instance_v2.control_plane[0].access_ip_v4}:6443"
}

output "control_plane_ips" {
  description = "IPv4 addresses of control-plane instances."
  value       = openstack_compute_instance_v2.control_plane[*].access_ip_v4
}

output "worker_ips" {
  description = "IPv4 addresses of worker instances."
  value       = openstack_compute_instance_v2.worker[*].access_ip_v4
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh ubuntu@${openstack_compute_instance_v2.control_plane[0].access_ip_v4} sudo cat /etc/tachyk/kubeconfig"
}
