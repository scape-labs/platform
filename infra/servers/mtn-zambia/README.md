# MTN Zambia — app nodes

**Owner:** platform team
**Runtime:** podman + systemd (Quadlet)
**Network reach:** via Netbird mesh (agent installed by bootstrap; CI runners join the mesh at deploy time)

## What runs here
Services deployed by `scape-labs/nofunds` (and any future Java/Go service whose tenant entry targets these hosts via `strategy: systemd`).

## Bootstrap
```
cd infra
ansible-playbook servers/mtn-zambia/playbook.yaml \
  -i servers/mtn-zambia/hosts.yml \
  --private-key ~/.ssh/bootstrap \
  -u <cloud-init-user>
```
Or trigger `ci-bootstrap.yml` with tenant=mtn-zambia.

## Replace before first run
- `hosts.yml` → real `ansible_host` IPs
- `infra/ansible/roles/scape-deploy-user/files/scape-deploy.pub` → the real public key
- Repo secrets: `BOOTSTRAP_SSH_PRIVATE_KEY`, `NETBIRD_SETUP_KEY`
