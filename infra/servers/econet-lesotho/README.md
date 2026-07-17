# Econet Lesotho — app nodes

**Owner:** platform team
**Runtime:** podman + systemd (Quadlet)
**Network reach:** behind the Econet FortiGate SSL VPN. These VMs sit on the LAN; CI runners enter via FortiClient at deploy time. **No VPN agent is installed on the VMs themselves.**

## What runs here
Services deployed by `scape-labs/nofunds` (and future tenants pointing here).

## Bootstrap
```
cd infra
ansible-playbook servers/econet-lesotho/playbook.yaml \
  -i servers/econet-lesotho/hosts.yml \
  --private-key ~/.ssh/bootstrap \
  -u <cloud-init-user>
```
Or trigger `ci-bootstrap.yml` with tenant=econet-lesotho.

## Replace before first run
- `hosts.yml` → real `ansible_host` IPs
- `infra/ansible/roles/scape-deploy-user/files/scape-deploy.pub` → the real public key
- Repo secret: `BOOTSTRAP_SSH_PRIVATE_KEY`
