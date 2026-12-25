output "cluster_name" {
  description = "Name of the tachyk cluster."
  value       = var.cluster_name
}

output "control_plane_user_data" {
  description = "List of cloud-init user-data YAML strings, one per control-plane node."
  value       = local.control_plane_user_data
  sensitive   = true
}

output "worker_user_data" {
  description = "Cloud-init user-data YAML string for worker nodes."
  value       = local.worker_user_data
  sensitive   = true
}

output "raft_peers" {
  description = "Formatted Raft peer list string (empty for single-node or dynamic IPs)."
  value       = local.raft_peers
}

output "firewall_ports" {
  description = "Required TCP/UDP port definitions for tachyk clusters."
  value       = local.firewall_ports
}
