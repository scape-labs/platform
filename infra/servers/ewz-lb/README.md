# ewz-lb

Cross-DC LB pair for the ewz failover POC. Two HAProxy nodes, one keepalived/VRRP pair, one shared floating VIP.

## Topology

| Host | IP | Role | VRRP priority |
|---|---|---|---|
| `ewz-wvl-lb-01` | 10.0.20.10 | initial MASTER | 150 |
| `ewz-mtr-lb-01` | 10.0.21.10 | BACKUP | 100 |
| **floating VIP** | **10.0.99.10** | follows MASTER | — |

VRRP via **multicast** on the flat /16 (single Proxmox → automatic L2 reachability). For true L3-separated DCs, switch to unicast peers in `keepalived_instances`.

## Frontends (all bind to the VIP)

| Port | Backend | Mode | Notes |
|---|---|---|---|
| `5000` | `pg_writes_be` | TCP | `option httpchk OPTIONS /primary` → routes only to current Patroni leader |
| `5001` | `pg_reads_be` | TCP | `option httpchk OPTIONS /replica` → routes to standbys, roundrobin |
| `80` | `k3s_ingress_be` | HTTP | leastconn across both K3s clusters (traefik via servicelb) |

PG backends use `check port 8008` so the HTTP health probe hits the Patroni REST API while the data path stays on `:5432`. This is the standard Patroni-with-HAProxy pattern.

## Implementation

- **`vitabaks.autobase.keepalived`** (collection pinned in `infra/ansible/requirements.yml`) — installs keepalived, sets `net.ipv4.ip_nonlocal_bind=1`, renders the VRRP config from `keepalived_instances` per host.
- **`haproxy-loadbalancer`** (local role) — installs HAProxy, renders `/etc/haproxy/haproxy.cfg` from `haproxy_frontends` / `haproxy_backends`. Recently extended with optional `httpchk` (backend) and `check_port` (server) for the Patroni-aware backends here.

## POC assumptions

- Single Proxmox / flat /16 → VIP (10.0.99.10) overlays the single host NIC. No second NIC required.
- HAProxy stats on `:9000/stats`. Set `HAPROXY_STATS_PASSWORD` env var before running the playbook.
- VRRP `auth_pass` is the literal `ewzpoc01` (keepalived's `PASS` auth tops out at 8 chars and isn't security-critical anyway). Rotate for prod.
- Depends on `infra/servers/ewz-postgres/` being deployed first (or in parallel) — the HAProxy backends reference Patroni nodes that won't yet exist otherwise. HAProxy will simply mark them DOWN until they come up.

## Run

```
cd infra/servers/ewz-lb
ansible-galaxy collection install -r ../../ansible/requirements.yml
ansible-playbook -i hosts.yml playbook.yaml
```

Required env: `PROXMOX_API_TOKEN_ID`, `PROXMOX_API_TOKEN_SECRET`, `BOOTSTRAP_SSH_PUBLIC_KEY`, `NETBIRD_SETUP_KEY`, `HAPROXY_STATS_PASSWORD`.

## Day-2 ops

```
# Where is the VIP right now?
ssh ewz-wvl-lb-01 -- ip addr show | grep 10.0.99.10
ssh ewz-mtr-lb-01 -- ip addr show | grep 10.0.99.10

# Force VIP to the BACKUP node
sudo systemctl stop keepalived          # on the MASTER
# … verify takeover, then:
sudo systemctl start keepalived         # MASTER reclaims the VIP

# HAProxy stats (which backends are UP/DOWN, current leader)
curl -u admin:$HAPROXY_STATS_PASSWORD http://10.0.99.10:9000/stats

# Verify Patroni-aware routing
psql "host=10.0.99.10 port=5000 user=postgres dbname=postgres" -c "select pg_is_in_recovery();"
#   → expect "f" (false): writes always reach the primary
psql "host=10.0.99.10 port=5001 user=postgres dbname=postgres" -c "select pg_is_in_recovery();"
#   → expect "t" (true):  reads served by a standby
```
