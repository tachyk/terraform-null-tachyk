output "serve_args" {
  description = "CLI flag list for tachyk serve."
  value       = local.serve_args
}

output "agent_args" {
  description = "CLI flag list for tachyk agent."
  value       = local.agent_args
}

output "net_args" {
  description = "CLI flag list for tachyk net."
  value       = local.net_args
}

output "sysctl_conf" {
  description = "Rendered /etc/sysctl.d/99-tachyk-hardening.conf content."
  value       = local.sysctl_conf
}

output "cloud_init_write_files" {
  description = "Cloud-init write_files entries for sysctl and cgroup v2 systemd delegation."
  value       = local.cloud_init_write_files
}
