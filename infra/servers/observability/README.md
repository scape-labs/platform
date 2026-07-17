# observability — LGTM POC

**Owner:** platform team
**Runtime:** Mimir + Loki + Grafana on Podman/Quadlet, provisioned on Proxmox
**Topology:** single VM `obs-01` at `10.0.12.20` (operations subnet)
**Status:** POC / MVP — single-node, filesystem storage, no alert routing.

## What runs here

| Container | Image                   | Port | Purpose                        |
|-----------|-------------------------|------|--------------------------------|
| grafana   | grafana/grafana:13.0.1  | 3000 | UI (Mimir/Loki/Alertmanager datasources auto-provisioned) |
| mimir     | grafana/mimir:2.17.10   | 9009 | metrics + ruler + alertmanager |
| loki      | grafana/loki:3.7.1      | 3100 | logs                           |

All three use `Network=host` and bind on the VM's internal IP. Reach over Netbird:

- Grafana UI: <http://10.0.12.20:3000> (admin / admin — change on first login)
- Mimir / Alertmanager: <http://10.0.12.20:9009>
- Loki: <http://10.0.12.20:3100> (mostly for testing pushes)

## How it bootstraps

1. **`proxmox-vm`** — clones the `ubuntu-cloud-md` template, applies the static IP via cloud-init, starts the VM.
2. **Baseline** — `os-baseline`, `os-tuning`, `scape-deploy-user`.
3. **`setup-podman`** — installs Podman 4.4+ and prepares `/etc/containers/systemd/`.
4. **`observability-stack`** — renders Quadlet `.container` units and component configs, daemon-reloads, starts services.

## Bootstrap

```bash
cd infra
ansible-playbook servers/observability/playbook.yaml \
  -i servers/observability/hosts.yml \
  --private-key ~/.ssh/bootstrap \
  -u ubuntu
```

## Required env / secrets

| Var                                                 | Purpose                                 |
|-----------------------------------------------------|-----------------------------------------|
| `PROXMOX_API_TOKEN_ID` / `PROXMOX_API_TOKEN_SECRET` | Proxmox API auth for the VM clone       |
| `BOOTSTRAP_SSH_PUBLIC_KEY`                          | SSH key injected into the VM via cloud-init |

## Out of scope for the POC

- No object storage — Mimir & Loki use the filesystem backend
- No Tempo, no tracing
- No Postgres — Grafana uses sqlite
- No backups — Proxmox snapshots only
- No TLS, no DNS — internal IP over Netbird
- No alert routing — Alertmanager has a `null` receiver; alerts are visible in Grafana's Alerting UI

## Bringing the operations cluster onto this stack

Once the VM is up and Grafana is reachable, edit `applications/base/alloy/values.yaml` in a separate, reversible PR:

- Switch `loki.write` endpoint to `http://10.0.12.20:3100/loki/api/v1/push`
- Enable + point `prometheus.remote_write` at `http://10.0.12.20:9009/api/v1/push`
- Add `prometheus.operator.rules` pointing at `http://10.0.12.20:9009/prometheus/config/v1/rules` for the DSL CRD bridge

## POC success criteria

1. Operations cluster logs queryable in Grafana
2. Operations cluster metrics queryable in Grafana
3. One DSL-emitted `PrometheusRule` CRD applied to operations → fires → visible in Grafana's Alerting UI

## Phase 2 (after POC)

- External S3-compatible object store (MinIO on a separate VM, or Backblaze/Hetzner) for Mimir & Loki blocks
- OIDC for Grafana
- Real Alertmanager receivers (Slack, PagerDuty)
- Tempo + tracing
- Restic backups for buckets + Grafana state
- Onboard staging + production
- Decommission Grafana Cloud destinations
