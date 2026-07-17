# scape-labs platform

The **deploy-time** repo for scape-labs: reusable CI workflows, GitOps state,
and infrastructure as code. This repo merged the old `scape-labs/infrastructure`
repo and handed its build-time code (`kit/`, `dsl/`, `protos/`, codegen) to the
[services monorepo](https://github.com/scape-labs/monorepo) — see monorepo
ADR 0002.

## Repository layout

```text
.github/workflows/   Reusable CI workflows (workflow_call) + this repo's own CI
  reusable-go-ci.yml          go build / test / lint for a module directory
  reusable-dsl-validate.yml   validates service.yaml with the caller's dsl CLI
  reusable-ui-build.yml       npm ci + build for a UI directory
  reusable-deploy-*.yml       Argo Rollouts deploys (staging, prod)
applications/        Argo CD plumbing (app-of-apps GitOps layout)
  applications.yaml    Root app-of-apps Application
  appsets/             ApplicationSet definitions per environment
  apps/<app>/          Each app: base at the dir root + <env>/ overlays
infra/               Ansible inventory, roles, and cluster/server playbooks
scripts/             Helper scripts for infrastructure operations
docs/                Platform runbooks, onboarding, architecture
```

## Split of responsibilities

| Concern | Lives in |
| --- | --- |
| `kit/` Go framework, `dsl/` toolchain, `protos/` | [`monorepo`](https://github.com/scape-labs/monorepo) `libraries/`, `protos/` |
| Reusable CI workflows | here — `.github/workflows/reusable-*.yml`, pinned by callers `@v1` |
| GitOps state (Argo CD apps, rendered manifests) | here — `applications/` |
| Cluster provisioning | here — `infra/` (Ansible) |

Callers reference workflows as:

```yaml
uses: scape-labs/platform/.github/workflows/reusable-go-ci.yml@v1
```

## GitOps structure

1. `applications/applications.yaml` points Argo CD at `applications/appsets`.
2. `applications/appsets/<environment>.yaml` discovers deployable overlays under `applications/apps/`.
3. Each app lives in `applications/apps/<app>/` — its base is at the root of
   that directory, and per-environment overlays are subdirectories
   (`applications/apps/<app>/<env>/`).

Use `kustomization.yaml.disabled` to keep an overlay in Git without letting
ApplicationSets deploy it.

Compiled `service.yaml` output from the monorepo lands under
`applications/apps/<app>/` via bot PR (the `cmp-dsl` render-at-sync plugin is
deprecated — one renderer, one version; see monorepo ADR 0002).

See `applications/README.md` for detailed application layout conventions.
