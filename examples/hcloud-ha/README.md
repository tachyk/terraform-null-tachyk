# Hetzner Cloud 3-Node HA Example

Deploys a 3-node Raft HA control plane (with spread placement group) and 2 workers on Hetzner Cloud.

```bash
export HCLOUD_TOKEN="..."
tofu init
tofu apply -var="ssh_public_key=$(cat ~/.ssh/id_ed25519.pub)"
```
