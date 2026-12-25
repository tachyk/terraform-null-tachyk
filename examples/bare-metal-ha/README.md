# Bare Metal 3-Node HA Example

Renders cloud-init payloads (or provisions directly over SSH when `provision_via_ssh = true`) for physical Linux servers.

```bash
tofu init
tofu apply -var="ssh_public_key=$(cat ~/.ssh/id_ed25519.pub)"
```
