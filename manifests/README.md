# manifests — shared Kubernetes resources

Cluster-wide manifests applied to every environment.

## Layout

```
manifests/
├── base/         # namespaces, default NetworkPolicies, RBAC
├── monitoring/   # Prometheus, Grafana, Alertmanager
└── secrets/      # Vault Agent injector, sealed-secrets fallback
```

These are applied **once per cluster** by the platform team, not per service.
Services declare their own resources (Deployment, Service, NetworkPolicy) in
their own `service.yaml` (dsl v0.8).
