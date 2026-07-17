# operations — k3s cluster on Proxmox

**Owner:** platform team  
**Purpose:** Production operations cluster for CI/CD runners, GitOps, and infrastructure tooling.  
**Topology:** 1 server (10.0.12.10) + 1 agent (10.0.12.11) on Proxmox.

## How it bootstraps

The playbook runs four phases:

1. **`proxmox-vm`** — Creates VMs on Proxmox via API (clone from template, configure, start, wait for SSH)
2. **Baseline** — Runs `os-baseline`, `os-tuning`, `scape-deploy-user` on every node
3. **K3s** — Installs the cluster with `k3s.orchestration`
4. **Argo CD bootstrap** — Fetches the server kubeconfig to the Ansible controller, installs External Secrets, installs Argo CD, then applies the app-of-apps root Application

All via CI: push to `infra/clusters/operations/**` → `ci-infrastructure.yaml` detects the change → sets up Netbird VPN → runs the playbook.

## Secrets (GitHub repo secrets)

| Secret | Purpose |
|--------|---------|
| `PROXMOX_API_TOKEN_ID` | Proxmox API token ID (e.g. `ci`) |
| `PROXMOX_API_TOKEN_SECRET` | Proxmox API token secret (UUID) |
| `BOOTSTRAP_SSH_PUBLIC_KEY` | SSH public key injected via cloud-init |
| `K3S_CLUSTER_TOKEN` | k3s cluster join token |
| `NETBIRD_PRODUCTION_SETUP_KEY` | Netbird VPN setup key |

## First-time setup

1. Add the GitHub repo secrets above
2. Ensure the CI runner or local Ansible controller has the Argo CD bootstrap prerequisites below
3. Push this directory to `main`
4. CI will provision the VMs, bootstrap K3s, and bootstrap Argo CD automatically

## Argo CD bootstrap

The operations playbook runs this automatically after K3s is provisioned. To re-run the same bootstrap manually after the cluster exists and your kubeconfig points at it:

```bash
./infra/clusters/operations/bootstrap-argocd.sh
```

Prerequisites on the machine running the script:

- `kubectl`
- `helm`
- either standalone `kustomize` or a `kubectl` build with `kubectl kustomize --enable-helm`

The bootstrap script applies the existing GitOps sources in dependency order:

1. `applications/apps/external-secrets/operations` — installs External Secrets CRDs used by the Argo CD overlay
2. `applications/apps/argocd/operations` — installs Argo CD, projects, repository credentials, cluster secrets, ingress, and config patches
3. `applications/applications.yaml` — creates the app-of-apps root Application so Argo CD can reconcile `applications/apps`

Use `--yes` or `BOOTSTRAP_ARGOCD_YES=true` to skip the interactive kube-context confirmation in automation.

After this first bootstrap, Argo CD should self-manage future changes from Git.

## Accessing the cluster

```bash
ssh ubuntu@10.0.12.10 sudo cat /etc/rancher/k3s/k3s.yaml \
  | sed "s|server: https://127.0.0.1:6443|server: https://10.0.12.10:6443|" \
  > ~/.kube/operations
export KUBECONFIG=~/.kube/operations
kubectl get nodes
```
