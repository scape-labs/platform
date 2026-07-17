# Netbird mesh design

This document describes how Netbird is structured across our infrastructure:
which peers join the mesh, what groups they belong to, and which traffic flows
are allowed between them. It is the source of truth for the layout — when you
add a new peer or write a new policy, update this file in the same change.

## Why Netbird

Netbird gives every peer a stable mesh IP and a private overlay between sites
that have no shared LAN — Hetzner production, the homelab Proxmox host, and
human laptops. Without it, ops cluster nodes cannot reach the prod Kubernetes
API, and admins cannot ssh into anything from outside the homelab LAN.

Same-LAN traffic does **not** transit the mesh. k3s nodes inside one cluster
talk to each other over the Proxmox bridge using their LAN IPs. Mesh policies
exist for cross-site reachability, not intra-cluster.

## Topology

```
   HOMELAB (Proxmox)                       HETZNER
   ┌─────────────────────────────┐         ┌────────────────────────┐
   │                             │         │                        │
   │  ┌──────────────────────┐   │         │  ┌──────────────────┐  │
   │  │ infra-proxmox        │   │         │  │ cluster-         │  │
   │  │   pm-01    (today)   │   │         │  │ production       │  │
   │  │   pm-02    (future)  │   │         │  │   srv-01 ... N   │  │
   │  └──────────────────────┘   │         │  └──────────────────┘  │
   │                             │         │                        │
   │  ┌──────────────────────┐   │         └────────────────────────┘
   │  │ cluster-operations   │   │
   │  │   + role-ci-egress   │   │         REMOTE
   │  │   ops-k3s-server-01  │   │         ┌────────────────────────┐
   │  │   ops-k3s-agent-01   │   │         │                        │
   │  └──────────────────────┘   │         │  ┌──────────────────┐  │
   │                             │         │  │ admins           │  │
   │  ┌──────────────────────┐   │         │  │   <SSO peers>    │  │
   │  │ cluster-staging      │   │         │  └──────────────────┘  │
   │  │   staging-k3s-srv-01 │   │         │                        │
   │  │   staging-k3s-agt-01 │   │         └────────────────────────┘
   │  └──────────────────────┘   │
   │                             │
   │  ┌──────────────────────┐   │
   │  │ cluster-test         │   │
   │  │   kubernetes-cp-01   │   │
   │  └──────────────────────┘   │
   │                             │
   └─────────────────────────────┘

   ════════════════════ all peers connected via Netbird wireguard ═════════════
```

ARC runners do **not** appear above — they are pods scheduled on
`cluster-operations` nodes and egress through the node's mesh peer. Their
effective group membership is whatever the operations nodes are in
(`cluster-operations` + `role-ci-egress`).

## Groups

Flat, kebab-case names. Each peer is in one *environment* group and zero or
more *role* groups. Policies bind to whichever expresses intent best.

| Group                 | Purpose                                       | Members |
|-----------------------|-----------------------------------------------|---------|
| `cluster-operations`  | Ops cluster nodes (CI/CD, GitOps, tooling)    | `ops-k3s-server-01`, `ops-k3s-agent-01` |
| `cluster-staging`     | Staging cluster nodes                         | `staging-k3s-server-01`, `staging-k3s-agent-01` |
| `cluster-test`        | Sandbox cluster                               | `kubernetes-control-plane-01` |
| `cluster-production`  | Hetzner prod k3s nodes                        | (managed in Hetzner repo) |
| `infra-proxmox`       | Proxmox hypervisor host(s)                    | `pm-01` (and future `pm-02`) |
| `router-homelab`      | Routing peers for homelab resources           | `pm-01` |
| `router-production-k8s` | Routing peers inside production Kubernetes  | `netbird-router-*` pods |
| `role-ci-egress`      | Overlay group on peers that carry CI traffic  | same nodes as `cluster-operations` (today) |
| `admins`              | Human peers                                   | individual SSO/JWT joins |

```
                              ┌─────────────────────┐
                              │       admins        │
                              └─────────────────────┘

   ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
   │ cluster-         │  │ cluster-         │  │ cluster-         │
   │ operations       │  │ staging          │  │ test             │
   │   ┌────────────┐ │  └──────────────────┘  └──────────────────┘
   │   │ role-ci-   │ │
   │   │ egress     │ │  ┌──────────────────┐  ┌──────────────────┐
   │   └────────────┘ │  │ cluster-         │  │ infra-proxmox    │
   └──────────────────┘  │ production       │  │                  │
                         └──────────────────┘  └──────────────────┘
```

`role-ci-egress` exists as a separate group from `cluster-operations` so that
CI policies can be written against a stable role label even if CI later moves
to dedicated runner peers (separate from the ops control plane).

## Setup keys

Each setup key auto-tags the joining peer with one or more groups. Reusable
keys are checked into `ci-infrastructure.yaml` as repo secrets and selected
per component.

| Setup key                          | Auto-groups                              | Reusable |
|------------------------------------|------------------------------------------|----------|
| `NETBIRD_OPERATIONS_SETUP_KEY`     | `cluster-operations`, `role-ci-egress`   | yes |
| `NETBIRD_STAGING_SETUP_KEY`        | `cluster-staging`                        | yes |
| `NETBIRD_TEST_SETUP_KEY`           | `cluster-test`                           | yes |
| `NETBIRD_PRODUCTION_SETUP_KEY`     | `cluster-production`                     | yes |
| `NETBIRD_PRODUCTION_K8S_ROUTER_SETUP_KEY` | `cluster-production`, `router-production-k8s` | yes, ephemeral |
| `NETBIRD_INFRA_PROXMOX_SETUP_KEY`  | `infra-proxmox`, `router-homelab`        | yes |

Humans (`admins` group) join via the Netbird console with personal
SSO-authenticated peers — no setup key.

> Note: `ci-infrastructure.yaml` selects setup keys per component. Operations,
> staging, Proxmox, and production must each have their matching repo secret
> present before their playbooks are dispatched.

## Policies

Default deny. Allow rules listed below are the complete allowlist.

| Source              | Destination          | Ports        | Reason |
|---------------------|----------------------|--------------|--------|
| `admins`            | `*`                  | all          | Humans need ssh, kubectl, web UIs, emergency access |
| `cluster-operations`| `cluster-production` | 6443/tcp     | ArgoCD on ops registers prod as a managed cluster |
| `role-ci-egress`    | `cluster-staging`    | 22, 6443/tcp | CI provisions VMs and applies manifests |
| `role-ci-egress`    | `cluster-test`       | 22, 6443/tcp | Same, for sandbox |
| `role-ci-egress`    | `infra-proxmox`      | 8006/tcp     | CI calls Proxmox API to clone VMs |

```
   admins ─────────────────── * ─────────────▶  (every group, every port)


   cluster-operations ──── 6443 ─────────────▶  cluster-production
       (ArgoCD)


   role-ci-egress ──────── 22, 6443 ─────────▶  cluster-staging
                  ──────── 22, 6443 ─────────▶  cluster-test
                  ──────── 8006     ─────────▶  infra-proxmox


   <everything else>            default deny
```

Notable non-rules:

- **No** `cluster-staging → cluster-production` — staging must not touch prod.
- **No** `cluster-test → *` — sandbox is isolated. Humans reach it via `admins`.
- **No** `role-ci-egress → cluster-production` — prod deploys flow through git
  and ArgoCD, not directly from CI runners.
- **No** intra-cluster rules — same-LAN traffic doesn't use the mesh.

## Routes & DNS

Routed resources are declared in `infra/netbird/config/networks.yml`.

- `pm-01` is the homelab routing peer. It advertises selected homelab
  resources through `router-homelab`, including the Proxmox API host and the
  operations/staging VM subnets.
- Production Kubernetes runs the `applications/apps/netbird/production`
  router Deployment. It advertises the production Kubernetes API through
  `router-production-k8s`.
- Use NetBird Networks, not legacy Network Routes, so resources require both
  resource groups and policies before traffic is allowed.
- Enable Netbird's nameserver group so peers resolve
  `<hostname>.netbird.cloud`. ArgoCD cluster registrations may then use
  hostnames instead of IPs, which survives an IP change.

## Posture checks (recommended)

Optional but cheap to add:

- `os == linux` on `cluster-*` and `infra-proxmox` (rejects a stray laptop
  that accidentally used a server key).
- `netbird_version >= <pinned floor>` to keep agents fresh; bump quarterly.
- Geo-fence `admins` if all team members work from known regions.

## Migration plan

Ordered low-risk → high-risk. Each step is independently revertable.

1. Create new groups + setup keys in the Netbird console (no traffic change).
2. Install Netbird on the homelab Proxmox host and join `infra-proxmox` plus
   `router-homelab`.
3. Add `netbird-peer` to `infra/clusters/test/playbook.yaml` (currently
   declared but not installed) and reprovision the test node.
4. Ensure repo secrets exist for `NETBIRD_OPERATIONS_SETUP_KEY`,
   `NETBIRD_STAGING_SETUP_KEY`, `NETBIRD_INFRA_PROXMOX_SETUP_KEY`, and
   `NETBIRD_PRODUCTION_SETUP_KEY`.
5. Deploy the production Kubernetes router app and seed its setup-key Secret
   from `NETBIRD_PRODUCTION_K8S_ROUTER_SETUP_KEY`.
6. Re-tag existing Hetzner prod peers into `cluster-production` (rotate via
   re-join with the new key, or relabel in-place via the console).
7. Tighten policies last, after every peer is in the right group.

## Adding a new peer

1. Decide which environment group it belongs to (`cluster-*` /
   `infra-proxmox` / etc.). If it doesn't fit, add a new group here first.
2. Use the corresponding reusable setup key (`NETBIRD_*_SETUP_KEY`) — don't
   mint per-peer keys for fleet members.
3. If the new peer needs a flow that isn't in the policy table, add a row
   here in the same PR that adds the peer.
4. For one-off peers that don't fit any fleet group (a colleague's home
   server, a vendor jumpbox), prefer a single-use key + manual group
   assignment rather than expanding the fleet groups.

## Future scope (not in current design)

- **App servers** (`mtn-zambia`, future MTN-region hosts, `econet-lesotho`):
  not yet in the mesh. When onboarded, expect a new `app-servers` group plus
  a policy `app-servers → cluster-production:5432,443` for prod DB/API
  reachability. `econet-lesotho` may stay out of the mesh permanently because
  it's gated behind a customer FortiClient VPN.
- **Dedicated CI runner peers**: if ARC runners move off the ops cluster onto
  their own VMs, those VMs would join `role-ci-egress` directly (and likely
  drop out of `cluster-operations`).
