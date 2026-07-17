# edge-lb — HAProxy load balancer

**Owner:** platform team
**Runtime:** HAProxy on Ubuntu, provisioned on Proxmox
**Topology:** single VM `edge-lb-01` at `10.0.12.3` (operations subnet)

## How it bootstraps

1. **`proxmox-vm`** — clones the `ubuntu-cloud-md` template, applies the static IP via cloud-init, starts the VM.
2. **Baseline** — `os-baseline`, `os-tuning`, `scape-deploy-user`.
3. **`haproxy-loadbalancer`** — installs HAProxy, renders `/etc/haproxy/haproxy.cfg` from inventory, validates with `haproxy -c -f` before reload.

## Backends

`haproxy_frontends` and `haproxy_backends` in `hosts.yml` are empty placeholders. Add entries when there's a real workload to front. Shape:

```yaml
haproxy_frontends:
  - name: http-in
    bind: "*:80"
    default_backend: app
haproxy_backends:
  - name: app
    balance: roundrobin
    servers:
      - { name: app01, address: 10.0.12.10, port: 8080 }
```

## Bootstrap

```bash
cd infra
ansible-playbook servers/edge-lb/playbook.yaml \
  -i servers/edge-lb/hosts.yml \
  --private-key ~/.ssh/bootstrap \
  -u ubuntu
```

## Required env / secrets

| Var | Purpose |
|-----|---------|
| `PROXMOX_API_TOKEN_ID` / `PROXMOX_API_TOKEN_SECRET` | Proxmox API auth for the VM clone |
| `BOOTSTRAP_SSH_PUBLIC_KEY` | SSH key injected into the VM via cloud-init |
| `HAPROXY_STATS_PASSWORD` | Password for the HAProxy stats page on `:9000/stats` |
