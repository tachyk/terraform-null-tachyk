# Proxmox VE 3-Node HA Example

Clones 3 control-plane VMs and 2 worker VMs from a cloud-init template on Proxmox VE.

```bash
tofu init
tofu apply -var="ssh_public_key=$(cat ~/.ssh/id_ed25519.pub)"
```
