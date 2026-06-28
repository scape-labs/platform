# scape-labs platform monorepo

This repository is the **platform monorepo** for scape-labs. It bundles every
non-service cross-cutting concern into one tree so that service repositories
can stay tiny and focus on business logic.

## What lives here

| Path          | Absorbed from        | Purpose                                                              |
| ------------- | -------------------- | -------------------------------------------------------------------- |
| `kit/`        | `scape-labs/kit`     | Shared Go framework: server, db, broker, auth, observability, …      |
| `dsl/`        | `scape-labs/dsl`     | Deployment DSL compiler (`service.yaml` → Kubernetes manifests)      |
| `protos/`     | (new)                | Shared `.proto` definitions (payments, ledger, common, auth, obs)    |
| `codegen/`    | (new)                | Code generators: protoc plugins, cronfig-gen, dsl-gen                |
| `ci-actions/` | `scape-labs/ci-actions` | Reusable GitHub Actions workflows                                |
| `manifests/`  | (new)                | Shared Kubernetes manifests (namespaces, monitoring, secrets)        |
| `docs/`       | (new)                | Architecture, onboarding, runbooks                                   |

## Relationship to the services monorepo

Phase 1 (this repo) covers the **platform**. Phase 2 will introduce a sibling
`scape-labs/services` monorepo that contains all application services and
imports `kit/` from this repo via a `replace` directive (or, later, a real
module path once `kit/` is cut into its own module).

See `docs/architecture/overview.md` for the full picture.

## Quick start

```bash
make build      # compile everything
make test       # run all tests
make lint       # run golangci-lint
make generate   # regenerate protos, codegen outputs
```

## Status

Proof-of-concept scaffold — every directory exists, every file is a stub.
Nothing here is production-ready yet. See each package's README for its
open TODOs.
