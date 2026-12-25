output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via Hetzner Load Balancer."
  value       = "https://${hcloud_load_balancer.api.ipv4}:6443"
}

output "control_plane_ips" {
  description = "Public IPv4 addresses of control-plane nodes."
  value       = hcloud_server.control_plane[*].ipv4_address
}

output "worker_ips" {
  description = "Public IPv4 addresses of worker nodes."
  value       = hcloud_server.worker[*].ipv4_address
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh root@${hcloud_server.control_plane[0].ipv4_address} cat /etc/tachyk/kubeconfig"
}

output "addon_manifests" {
  description = "Kubernetes add-on manifests written to /etc/tachyk/manifests on the first control-plane node, keyed by file name. Empty when all cloud add-ons are disabled."
  value       = local.addon_manifests
  sensitive   = true
}
