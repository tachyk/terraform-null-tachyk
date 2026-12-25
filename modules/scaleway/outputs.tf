output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via Scaleway Load Balancer."
  value       = "https://${scaleway_lb_ip.api.ip_address}:6443"
}

output "control_plane_ips" {
  description = "Public IPv4 addresses of control-plane nodes."
  value       = scaleway_instance_ip.cp[*].address
}

output "worker_ips" {
  description = "Public IPv4 addresses of worker nodes."
  value       = scaleway_instance_ip.worker[*].address
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh ubuntu@${scaleway_instance_ip.cp[0].address} sudo cat /etc/tachyk/kubeconfig"
}

output "addon_manifests" {
  description = "Kubernetes add-on manifests written to /etc/tachyk/manifests on the first control-plane node, keyed by file name. Empty when all cloud add-ons are disabled."
  value       = local.addon_manifests
  sensitive   = true
}
