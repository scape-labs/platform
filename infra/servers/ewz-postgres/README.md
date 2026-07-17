# ewz-postgres

Stretched Patroni / PostgreSQL HA cluster for the ewz failover POC.

## Topology

| Host | IP | Role | Patroni | etcd |
|---|---|---|---|---|
| `ewz-wvl-pg-01` | 10.0.20.30 | initial primary, voter | yes | yes |
| `ewz-wvl-pg-02` | 10.0.20.31 | sync standby (same DC) | yes | no |
| `ewz-mtr-pg-01` | 10.0.21.30 | standby + voter (other DC) | yes | yes |
| `ops-etcd-witness` | 10.0.12.50 | etcd quorum tie-breaker | no | yes |

- **Patroni cluster size:** 3 PG members; one primary + two replicas.
- **etcd cluster size:** 3 voters across three logical locations.
- **Replication:** `synchronous_mode: true`, `synchronous_node_count: 1`, strict mode off — best-effort sync that auto-degrades to async if no sync peer is reachable.
- **VIP:** not handled here; the LB pair under `infra/servers/ewz-{wvl,mtr}-lb/` runs keepalived for the shared VIP and uses Patroni REST (`/primary`, `/replica` on :8008) for backend health.

## Implementation

This component is a thin wrapper around the upstream **`vitabaks.autobase`** v2.7.2 collection (pinned in `infra/ansible/requirements.yml`). The local `playbook.yaml`:

1. Provisions VMs on Proxmox (`proxmox-vm` role).
2. Applies the scape-labs baseline (`os-baseline`, `os-tuning`, `scape-deploy-user`).
3. Joins each VM to the Netbird mesh (`netbird-peer`).
4. Hands off to `vitabaks.autobase.deploy_pgcluster`, which installs etcd, Patroni, and PostgreSQL across the `etcd_cluster`, `master`, and `replica` groups defined in `hosts.yml`.

## POC assumptions to validate

- **Single Proxmox cluster.** All four VMs run on the existing Proxmox at `10.0.126.95` (per `infra/ansible/roles/proxmox-vm/defaults/main.yml`). This is a *logical* cross-DC POC — the network is the existing flat /16, so "stretched L2" is automatic and inter-DC failures must be simulated rather than physical. For a real cross-DC test, point each host's `proxmox_node` at the per-DC Proxmox cluster.
- **Netbird mesh** covers all four hosts (existing pattern; just register the new VMs).
- **Subnet ranges 10.0.20.0/24, 10.0.21.0/24, 10.0.12.50** are free.

## Run

```
cd infra/servers/ewz-postgres
ansible-galaxy collection install -r ../../ansible/requirements.yml
ansible-playbook -i hosts.yml playbook.yaml
```

Required environment variables:

| Var | Source |
|---|---|
| `PROXMOX_API_TOKEN_ID` / `PROXMOX_API_TOKEN_SECRET` | Proxmox API token (existing pattern) |
| `BOOTSTRAP_SSH_PUBLIC_KEY` | Cloud-init SSH key (existing pattern) |
| `NETBIRD_SETUP_KEY` | Netbird mesh join key (existing pattern) |

## Day-2 ops

```
patronictl -c /etc/patroni/patroni.yml list                  # cluster state
patronictl -c /etc/patroni/patroni.yml switchover            # controlled
patronictl -c /etc/patroni/patroni.yml failover              # forced
etcdctl --endpoints=http://10.0.20.30:2379 endpoint status   # etcd health
```
