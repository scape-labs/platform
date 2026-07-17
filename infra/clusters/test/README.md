# test — k3s cluster

**Owner:** platform team
**Purpose:** sandbox k3s cluster for experimenting with new manifests, ArgoCD tests, and anything that shouldn't touch production.
**Topology:** single-node server (control plane + workloads). Add more entries under `server:` (HA) or `agent:` (worker-only) in `hosts.yml` when you scale past one node.

## How it bootstraps

Uses the upstream [k3s-io/k3s-ansible](https://github.com/k3s-io/k3s-ansible) collection (`k3s.orchestration`) for the cluster install. Our own playbook runs a scape-labs baseline (`os-baseline`, `os-tuning`, `scape-deploy-user`) against every node first, then `import_playbook`s the upstream `site` playbook.

The collection is installed via `infra/ansible/requirements.yml`. Pinned by version — bump it there when a new release lands.

## Bootstrap (manually)

```
cd infra
# One-time: install the upstream collection from the pinned ref
ansible-galaxy collection install -r ansible/requirements.yml

K3S_CLUSTER_TOKEN=<shared-cluster-secret> \
  ansible-playbook clusters/test/playbook.yaml \
    -i clusters/test/hosts.yml \
    --private-key ~/.ssh/bootstrap \
    -u ubuntu
```

Or via CI: Actions → bootstrap → Run workflow → target=`cluster:test`.

## Replace before first run

- `hosts.yml` → real `ansible_host`, real `--tls-san` in `extra_server_args`.
- Repo secrets:
  - `BOOTSTRAP_SSH_PRIVATE_KEY` — same cloud-init key the server/*/* targets use.
  - `K3S_CLUSTER_TOKEN` — secret string used by k3s-ansible as the cluster join token; any random 32+ char string works (`openssl rand -hex 32`). Must stay the same across server + all agents.

## Accessing the cluster

After bootstrap, k3s-ansible writes a local kubeconfig if `k3s_ansible_fetch_kubeconfig: true` (opt-in via hosts.yml). Otherwise pull it manually:

```
ssh <user>@kubernetes-control-plane-01 \
  sudo cat /etc/rancher/k3s/k3s.yaml \
  | sed "s|server: https://127.0.0.1:6443|server: https://<public-addr>:6443|" \
  > ~/.kube/test
export KUBECONFIG=~/.kube/test
kubectl get nodes
```

## Upgrading k3s

Bump `k3s_version` in `hosts.yml` and run the playbook again. k3s-ansible handles in-place upgrades.

## Pinning upstream

`infra/ansible/requirements.yml` pins `k3s.orchestration` by git tag. Bump:

```yaml
- name: k3s.orchestration
  source: https://github.com/k3s-io/k3s-ansible.git
  type: git
  version: 1.2.0    # change this
```
