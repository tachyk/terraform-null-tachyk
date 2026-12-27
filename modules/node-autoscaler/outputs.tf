output "node_pools_yaml" {
  description = "Rendered node-pools.yaml configuration for tachyk autoscaler run --config."
  value       = local.node_pools_yaml
}

output "systemd_unit" {
  description = "Rendered systemd unit file for tachyk-autoscaler.service."
  value       = local.systemd_unit
}

output "cloud_init_write_files" {
  description = "Cloud-Init write_files entries for installing node-pools.yaml and tachyk-autoscaler.service."
  value       = local.cloud_init_write_files
}

output "user_data" {
  description = "Standalone #cloud-config user-data payload that installs and starts tachyk-autoscaler.service."
  value       = local.user_data
}

output "pool_names" {
  description = "Names of all configured autoscaled worker node pools."
  value       = [for p in var.pools : p.name]
}
