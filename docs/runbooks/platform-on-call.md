# Platform on-call runbook

## Pager alerts

### PlatformKitDown

A kit-using service is returning 5xx at a rate above its SLO budget.

1. Check `manifests/monitoring/grafana.yaml` dashboards for the affected
   service.
2. Cross-reference with recent changes in the platform monorepo.
3. Roll back via `git revert` on the platform repo and re-tag.

### EgressCoverageDrop

A service has gained outbound traffic to a host not declared in its
`egress` block. The default NetworkPolicy will start dropping it.

1. Identify the host from the violation message.
2. Ask the service owner to add it to `service.yaml#egress`.
3. Re-run `dsl apply` to refresh the NetworkPolicy.

## TODOs

- [ ] Add Prometheus alert templates.
