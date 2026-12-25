output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via DigitalOcean Load Balancer."
  value       = "https://${digitalocean_loadbalancer.api.ip}:6443"
}

output "control_plane_ips" {
  description = "Public IPv4 addresses of control-plane droplets."
  value       = digitalocean_droplet.control_plane[*].ipv4_address
}

output "worker_ips" {
  description = "Public IPv4 addresses of worker droplets."
  value       = digitalocean_droplet.worker[*].ipv4_address
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh root@${digitalocean_droplet.control_plane[0].ipv4_address} cat /etc/tachyk/kubeconfig"
}
