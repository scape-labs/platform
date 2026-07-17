# Argo Rollouts — Canary Deployment Support

## Overview

Argo Rollouts provides advanced deployment strategies (canary, blue-green, progressive delivery) as a Kubernetes controller and CRDs. This setup deploys the controller into the `argo-rollouts` namespace and configures ArgoCD to understand Rollout health status.

## What's Included

- **Argo Rollouts controller** (`applications/base/argo-rollouts/`) — deployed to the `operations` cluster via ArgoCD ApplicationSet auto-discovery
- **ArgoCD health check integration** — Lua-based health assessment for `Rollout` resources so ArgoCD correctly reports sync/health status
- **Sample canary rollout** (`applications/base/rollout-demo/`) — demonstrates the canary pattern with staged traffic shifting

## Converting a Deployment to a Rollout

1. Change `apiVersion` from `apps/v1` to `argoproj.io/v1alpha1`
2. Change `kind` from `Deployment` to `Rollout`
3. Add a `strategy` block with your desired rollout strategy
4. Create separate stable and canary `Service` resources

```yaml
# Before (Deployment)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
spec:
  replicas: 5
  selector:
    matchLabels:
      app: my-app
  template:
    # ... same as before

# After (Rollout)
apiVersion: argoproj.io/v1alpha1
kind: Rollout
metadata:
  name: my-app
spec:
  replicas: 5
  selector:
    matchLabels:
      app: my-app
  template:
    # ... same as before
  strategy:
    canary:
      canaryService: my-app-canary
      stableService: my-app-stable
      steps:
        - setWeight: 20
        - pause: {}          # manual gate
        - setWeight: 40
        - pause: {duration: 60s}
        - setWeight: 60
        - pause: {duration: 60s}
        - setWeight: 80
        - pause: {duration: 60s}
```

## Canary Strategy Explained

The canary strategy gradually shifts traffic from the stable version to the new version:

| Step | Weight | Behavior |
|------|--------|----------|
| 1 | 20% | Initial canary traffic — observe metrics |
| 2 | pause | **Manual gate** — run `kubectl argo rollouts promote <name>` to continue |
| 3 | 40% | Increased canary traffic |
| 4-6 | 60%→80%→100% | Automated with timed pauses |

## Managing Rollouts

```bash
# Install the kubectl plugin
brew install argoproj/tap/kubectl-argo-rollouts
# or: kubectl krew install argo-rollouts

# Watch rollout status
kubectl argo rollouts get rollout <name> -n <namespace> --watch

# Promote past a pause step
kubectl argo rollouts promote <name> -n <namespace>

# Abort a rollout (reverts to stable)
kubectl argo rollouts abort <name> -n <namespace>

# Retry a failed rollout
kubectl argo rollouts retry rollout <name> -n <namespace>
```

## Next Steps

- Add analysis templates for automated canary analysis (metrics-based promotion)
- Integrate with Prometheus for canary success rate monitoring
- Add notification triggers for rollout events
