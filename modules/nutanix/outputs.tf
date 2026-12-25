output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "api_endpoint" {
  description = "HTTPS Kubernetes API endpoint."
  value       = "https://${nutanix_virtual_machine.control_plane[0].nic_list_status[0].ip_endpoint_list[0].ip}:6443"
}

output "control_plane_ips" {
  description = "IPv4 addresses of control-plane VMs."
  value       = [for vm in nutanix_virtual_machine.control_plane : vm.nic_list_status[0].ip_endpoint_list[0].ip]
}

output "worker_ips" {
  description = "IPv4 addresses of worker VMs."
  value       = [for vm in nutanix_virtual_machine.worker : vm.nic_list_status[0].ip_endpoint_list[0].ip]
}

output "kubeconfig_command" {
  description = "Command to fetch kubeconfig from the first control-plane node."
  value       = "ssh ubuntu@${nutanix_virtual_machine.control_plane[0].nic_list_status[0].ip_endpoint_list[0].ip} sudo cat /etc/tachyk/kubeconfig"
}
