# applications

This directory is the Argo CD plumbing: ApplicationSets and the root
app-of-apps that bootstraps them.

## Layout

```text
applications/
  applications.yaml       Root app-of-apps Application
  appsets/
    operations.yaml        Operations environment applications
    staging.yaml           Staging environment applications
    production.yaml        Production environment applications
    preview.yaml           Per-PR preview environments
    *.yaml.disabled        Disabled reference AppSets
```

App manifests live in the top-level `applications/apps/` directory.

## App-of-apps flow

1. `applications/applications.yaml` points Argo CD at `applications/appsets`.
2. Each environment AppSet uses a git generator for its own overlays.
3. Each discovered overlay becomes an Argo CD Application in the matching
   AppProject and cluster.

## Adding a new cluster

Add a new AppSet under `appsets/`:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: ApplicationSet
metadata:
  name: new-cluster-applications
  namespace: argocd
spec:
  generators:
    - git:
        repoURL: git@github.com:scape-labs/infrastructure.git
        revision: main
        files:
          - path: "applications/apps/*/new-cluster/kustomization.yaml"
```

Also add the ArgoCD cluster Secret and AppProject under `applications/apps/argocd/operations/`.

## Adding a new app

Single-service:

```text
applications/apps/<app>/
  base/
    kustomization.yaml
    deployment.yaml
  <env>/
    kustomization.yaml
```

Grouped service:

```text
applications/apps/<domain>/<service>/
  base/
    kustomization.yaml
  <env>/
    kustomization.yaml
```

Variant overlay:

```text
applications/apps/<app>/
  <env>/
    <variant>/
      kustomization.yaml
```

## Disabling overlays

Rename `kustomization.yaml` → `kustomization.yaml.disabled`. The git
generator only matches files named exactly `kustomization.yaml`.

To disable an ApplicationSet without deleting it, rename it to
`<name>.yaml.disabled`. Argo CD directory rendering ignores that extension.

## Validation

```bash
# Check for broken YAML
find applications/apps/ -name '*.yaml' -exec python3 -c "
import yaml, sys
for f in sys.argv[1:]:
    list(yaml.safe_load_all(open(f)))
" {} +

# Render a specific overlay
kustomize build applications/apps/ewz-demo/ewz-mtr/
```
