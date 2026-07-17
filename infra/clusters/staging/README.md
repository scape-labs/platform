# staging — k3s cluster on Proxmox

**Owner:** platform team
**Purpose:** Staging cluster for pre-production validation of applications and infrastructure changes.
**Topology:** 1 server (10.0.13.10) + 1 agent (10.0.13.11) on Proxmox.

## How it bootstraps

The playbook runs six phases:

1. **`proxmox-vm`** — Creates VMs on Proxmox via API (clone from template, configure, start, wait for SSH)
2. **Baseline** — Runs `os-baseline`, `scape-deploy-user` on every node
3. **Netbird** — Joins each node to the Netbird mesh
4. **K3s prep** — `k3s.orchestration.prereq` on every node
5. **K3s** — Installs the server, then the agent
6. **Registry credentials** — `k3s-registries` writes `/etc/rancher/k3s/registries.yaml` on every node and restarts k3s so containerd authenticates to ghcr.io transparently

All via CI: push to `infra/clusters/staging/**` → `ci-infrastructure.yaml` detects the change → sets up Netbird VPN → runs the playbook.

> ArgoCD bootstrap is intentionally not part of this cluster yet. Wire it up later by mirroring `infra/clusters/operations/bootstrap-argocd.sh` and the corresponding play in that cluster's `playbook.yaml`.

## Secrets (GitHub repo secrets)

| Secret | Purpose |
|--------|---------|
| `PROXMOX_API_TOKEN_ID` | Proxmox API token ID (e.g. `ci`) |
| `PROXMOX_API_TOKEN_SECRET` | Proxmox API token secret (UUID) |
| `BOOTSTRAP_SSH_PUBLIC_KEY` | SSH public key injected via cloud-init |
| `K3S_CLUSTER_TOKEN` | k3s cluster join token |
| `NETBIRD_STAGING_SETUP_KEY` | Netbird VPN setup key for staging |
| `GHCR_USERNAME` | GitHub username (or app slug) used as the ghcr.io login |
| `GHCR_TOKEN` | Long-lived PAT or installation token with `read:packages` on `scape-labs/*` |

## First-time setup

1. Add the GitHub repo secrets above (in particular `NETBIRD_STAGING_SETUP_KEY` — the others are shared with operations)
2. Push this directory to `main`
3. CI will provision the VMs and bootstrap K3s automatically

## Accessing the cluster

```bash
ssh ubuntu@10.0.13.10 sudo cat /etc/rancher/k3s/k3s.yaml \
  | sed "s|server: https://127.0.0.1:6443|server: https://10.0.13.10:6443|" \
  > ~/.kube/staging
export KUBECONFIG=~/.kube/staging
kubectl get nodes
```

## Private registry (ghcr.io) credentials

### What `registries.yaml` does

`/etc/rancher/k3s/registries.yaml` is read by k3s at boot and handed to containerd. Once configured, containerd authenticates to the listed registries for *every* image pull on the node, so individual namespaces no longer need a `docker-registry` Secret + `imagePullSecrets` to pull `ghcr.io/scape-labs/*`.

The shape (placeholders, not credentials) is committed at `registries.yaml.tmpl`. The Ansible role `k3s-registries` renders it from the `GHCR_USERNAME` / `GHCR_TOKEN` environment variables exported by CI and writes the final file to each node with `0600` root:root. **k3s silently ignores the file if those permissions are wrong** — match them exactly when seeding manually.

### Rotating the ghcr token

1. Generate a new GitHub PAT (or app installation token) with `read:packages` scoped to `scape-labs/*`.
2. Update the `GHCR_TOKEN` repo secret on `scape-labs/infrastructure`.
3. Re-run the `ci-infrastructure` workflow against `clusters/staging` (Actions → ci-infrastructure → workflow_dispatch → `target = clusters/staging`). The role re-renders the file, the handler bounces `k3s` on the server and `k3s-agent` on each agent, and containerd reloads the new credentials within a few seconds.

If the cluster is up but a node missed the config (file empty, wrong perms, ansible was skipped because `GHCR_TOKEN` was unset), you can seed it manually:

```bash
ssh ubuntu@10.0.13.10 'sudo tee /etc/rancher/k3s/registries.yaml >/dev/null' <<EOF
configs:
  "ghcr.io":
    auth:
      username: "<github-user>"
      password: "<ghcr-token>"
EOF
ssh ubuntu@10.0.13.10 sudo chmod 600 /etc/rancher/k3s/registries.yaml
ssh ubuntu@10.0.13.10 sudo chown root:root /etc/rancher/k3s/registries.yaml
ssh ubuntu@10.0.13.10 sudo systemctl restart k3s        # on the server
ssh ubuntu@10.0.13.11 sudo systemctl restart k3s-agent  # on each agent
```

Repeat for every node. Then verify the pull works without any namespace-side secret:

```bash
ssh ubuntu@10.0.13.10 sudo /usr/local/bin/k3s crictl pull ghcr.io/scape-labs/bulksms:staging-latest
```

A successful pull prints the image digest. A 401 or `unauthorized` error means either the token is wrong, `read:packages` is missing, or the file's mode/owner is off.

### Vault as the token source (future)

The staging cluster already runs Vault at `vault.vault.svc.cluster.local:8200` (deployed via `applications/apps/vault/staging`). The natural follow-up is to store the ghcr credential at `secret/data/infra/ghcr-token` and have the role pull it via `community.hashi_vault.vault_kv_get_v2`. That conversion is intentionally not in this PR because of the chicken-and-egg: on a fresh cluster bootstrap, Vault doesn't exist yet, so the first registries.yaml has to come from CI-env on the runner. Once a cluster is established, the bootstrap path is to seed manually (above) and then rotate via Vault.

The Vault seed step itself is one-time:

```bash
kubectl -n vault exec vault-0 -- vault kv put secret/infra/ghcr-token \
  username=<github-user> \
  password=<ghcr-token>
```

When you do wire Vault into the role, point it at that path and read both fields, then leave the env-var fallback in place for the bootstrap case.
