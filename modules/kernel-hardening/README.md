# tachyk Kernel Hardening Profile Module

Produces validated CLI flags, Linux `sysctl` tuning, and cgroup v2 systemd drop-ins for `tachyk` Kernel Phase 1-4 features (`--pin-cores`, `--mlock`, `--landlock`, `--seccomp`, workload `--seccomp`, `--disable-io-uring`, `--durable-bindings`, and eBPF `--sockmap`).

## Usage

```hcl
module "hardening" {
  source = "github.com/tachyk/terraform-null-tachyk//modules/kernel-hardening"
}

module "cluster" {
  source           = "github.com/tachyk/terraform-null-tachyk//modules/hcloud"
  cluster_name     = "prod"
  extra_serve_args = module.hardening.serve_args
  extra_agent_args = module.hardening.agent_args
  enable_sockmap   = true
}
```
