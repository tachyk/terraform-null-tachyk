# Scaleway 3-Node HA Example

Deploys a 3-node Raft HA control plane and 2 workers on Scaleway with a private network and Load Balancer.

```bash
tofu init
tofu apply -var="ssh_public_key=$(cat ~/.ssh/id_ed25519.pub)"
```
