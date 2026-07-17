# ewz-wvl — k3s cluster on Proxmox

**Purpose:** West-side leg of the ewz cross-DC failover POC. Pairs with `ewz-mtr` behind the shared keepalived VIP at 10.0.99.10.
**Topology:** Single-node k3s — server + workloads on `ewz-wvl-k3s-01` (10.0.20.20).

Single-node is intentional: the POC measures cross-DC failover, not in-cluster HA. Add agents later by populating `k3s_cluster.children.agent.hosts` in `hosts.yml`.

## How it bootstraps

The playbook runs six phases, identical to `staging` except the agent play no-ops:

1. **`proxmox-vm`** — Clones the VM from template, configures cloud-init, starts, waits for IP.
2. **Baseline** — `os-baseline`, `scape-deploy-user` on every node.
3. **Netbird** — Joins the node to the Netbird mesh.
4. **K3s prep** — `k3s.orchestration.prereq` on every node.
5. **K3s** — `k3s.orchestration.k3s_server` (then `k3s_agent`, which is a no-op here).
6. **Registry credentials** — `k3s-registries` writes `/etc/rancher/k3s/registries.yaml` so containerd authenticates to ghcr.io.

Argo CD wiring is intentionally not part of this cluster yet — the operations cluster is the Argo control plane and will register `ewz-wvl` as a managed cluster via `applications/apps/argocd/operations/clusters/`.

## Secrets

Same set as `staging`. The Netbird setup key value differs per cluster but it's read from the generic `NETBIRD_SETUP_KEY` env var (CI workflow swaps in the right one based on the changed path).

| Secret | Purpose |
|---|---|
| `PROXMOX_API_TOKEN_ID` / `PROXMOX_API_TOKEN_SECRET` | Proxmox API token |
| `BOOTSTRAP_SSH_PUBLIC_KEY` | SSH public key injected via cloud-init |
| `K3S_CLUSTER_TOKEN` | k3s cluster join token |
| `NETBIRD_SETUP_KEY` | Netbird mesh join key for `ewz-wvl` |
| `GHCR_USERNAME` / `GHCR_TOKEN` | ghcr.io read credentials |

## Accessing the cluster

```bash
ssh ubuntu@10.0.20.20 sudo cat /etc/rancher/k3s/k3s.yaml \
  | sed "s|server: https://127.0.0.1:6443|server: https://10.0.20.20:6443|" \
  > ~/.kube/ewz-wvl
export KUBECONFIG=~/.kube/ewz-wvl
kubectl get nodes
```

## Companion components

- **DB:** `infra/servers/ewz-postgres/` — stretched Patroni cluster (this cluster's app talks to it via `10.0.99.10:5000` / `:5001`).
- **LB:** `infra/servers/ewz-lb/` — keepalived/HAProxy pair fronting both this cluster and `ewz-mtr` on the shared VIP.
- **Sibling:** `infra/clusters/ewz-mtr/` — east-side leg of the same POC.
