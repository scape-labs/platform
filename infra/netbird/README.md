# netbird — control-plane GitOps

Declarative source of truth for Netbird groups, setup keys, policies, and
posture checks. The design and rationale live in [`docs/netbird.md`](../../docs/netbird.md).

## Layout

```
infra/netbird/
├── playbook.yaml                  # imports community.ansible_netbird.safe_apply_netbird
├── config/
│   ├── settings.yml               # account-wide Netbird settings (empty by default)
│   ├── setup_keys.yml             # reusable enrollment keys → auto-groups
│   ├── networks.yml               # routed resources and routing peer groups
│   └── access_control/
│       ├── groups.yml             # group declarations
│       ├── policies.yml           # default-deny + allowlist
│       └── posture_checks.yml     # peer health gates (empty by default)
└── README.md
```

## Running it

The upstream collection (`community.ansible_netbird`) is pinned in
`infra/ansible/requirements.yml`. Install once:

```bash
cd infra
ansible-galaxy collection install -r ansible/requirements.yml
```

### Preview (default — read-only diff)

```bash
NETBIRD_API_URL=https://api.netbird.io \
NETBIRD_API_TOKEN=<service-account-token> \
ansible-playbook infra/netbird/playbook.yaml \
  -e "config_dir=$(pwd)/infra/netbird/config"
```

### Apply

```bash
NETBIRD_API_URL=... NETBIRD_API_TOKEN=... \
ansible-playbook infra/netbird/playbook.yaml \
  -e "config_dir=$(pwd)/infra/netbird/config apply=true"
```

### Strict mode (delete resources not in Git)

Off until the live state has been fully exported into this directory.
Once stable:

```bash
... -e "config_dir=... apply=true use_strict=true"
```

## CI

This component is dispatched through the standard `ci-infrastructure`
matrix because `component.yaml` is present. The reusable workflow at
`scape-labs/ci-actions/.github/workflows/ci-workflow-infra-configuration-ansible.yaml`
reads the per-step gates declared in `component.yaml`:

- `ssh.enabled: false` — skip the SSH key setup step
- `inventory.enabled: false` — run with `-i localhost, -c local`
- `apply.from_event: true` — forward `-e apply=<bool>` based on event
  (`true` on push to `main`, `false` on `pull_request`)

Auth comes from the `NETBIRD_API_TOKEN` repo secret and the
`NETBIRD_API_URL` repo variable, exported as env vars to the playbook.

## Setup-key values

The collection prints each setup key's `key` value only when the key is
*created*. After CI creates or rotates a key:

1. Find the value in the apply job log (or run with `-v` locally and
   capture).
2. Store it as the matching repo secret listed in `docs/netbird.md` →
   "Setup keys".
3. Existing playbooks (e.g. `infra/clusters/*/playbook.yaml`) read it via
   `ci-infrastructure.yaml`'s secrets block.

## First-time bootstrap

Before flipping `use_strict=true` we want the YAML in this directory to
match the live Netbird account exactly. To capture current state:

```bash
ansible-playbook community.ansible_netbird.export_netbird_config \
  -e "config_dir=$(pwd)/infra/netbird/config-export" \
  -e "netbird_api_url=... netbird_api_token=..."
diff -ru infra/netbird/config infra/netbird/config-export
```

Reconcile differences manually, then delete `config-export/`.
