output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via Alibaba Cloud SLB."
  value       = "https://${alicloud_slb_load_balancer.api.address}:6443"
}

output "control_plane_ips" {
  description = "Public IPv4 addresses of control-plane ECS instances."
  value       = alicloud_instance.control_plane[*].public_ip
}

output "worker_ips" {
  description = "Public IPv4 addresses of worker ECS instances."
  value       = alicloud_instance.worker[*].public_ip
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh root@${alicloud_instance.control_plane[0].public_ip} cat /etc/tachyk/kubeconfig"
}
