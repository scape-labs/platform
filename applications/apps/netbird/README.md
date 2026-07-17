# netbird production router

This app runs NetBird routing peers inside the production Kubernetes cluster.
It does not store setup keys in Git.

Before syncing the app, create the setup-key Secret in the production cluster:

```bash
kubectl -n netbird create secret generic netbird-router-setup-key \
  --from-literal=setupKey="$NETBIRD_PRODUCTION_K8S_ROUTER_SETUP_KEY"
```

The key should come from `infra/netbird/config/setup_keys.yml` and auto-assign
the peer to `cluster-production` and `router-production-k8s`.
