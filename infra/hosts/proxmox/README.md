# proxmox host

Installs the NetBird agent on `pm-01` (`10.0.126.95`) and enrolls it as the
homelab routing peer. The playbook connects directly as `root`, because this is
the Proxmox host itself, not a cloud-init VM.

Required environment:

```text
NETBIRD_SETUP_KEY
```

In CI this must be backed by `NETBIRD_INFRA_PROXMOX_SETUP_KEY`.

This component intentionally does not request a NetBird VPN for the runner.
The setup key is meant to enroll `pm-01` only; the runner must already have
network reachability to `10.0.126.95`. CI also skips Kubernetes tool setup for
this host-only playbook.
