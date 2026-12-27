output "user_data" {
  description = "Cloud-init user-data (#cloud-config) that bootstraps a blank Linux VM and joins it to the tachyk control plane."
  value       = local.user_data
  sensitive   = true
}

output "bootstrap_script" {
  description = "Rendered standalone worker join shell script."
  value       = local.rendered_script
  sensitive   = true
}
