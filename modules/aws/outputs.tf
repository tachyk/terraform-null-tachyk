output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint via AWS NLB."
  value       = "https://${aws_lb.api.dns_name}:6443"
}

output "control_plane_ips" {
  description = "Public IP addresses of control-plane nodes."
  value       = aws_instance.control_plane[*].public_ip
}

output "worker_ips" {
  description = "Public IP addresses of worker nodes."
  value       = aws_instance.worker[*].public_ip
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh ubuntu@${aws_instance.control_plane[0].public_ip} sudo cat /etc/tachyk/kubeconfig"
}
