# Platform architecture (overview)

The scape-labs platform monorepo is the cross-cutting layer every service
depends on. It is intentionally separate from the services monorepo (Phase 2)
so that service repositories stay small and focused.

## Top-level pieces

```
   ┌─────────────────────────────────────────┐
   │  services monorepo (Phase 2, future)    │
   │  imports kit/ from this repo            │
   └─────────────┬───────────────────────────┘
                 │ go.mod replace
                 ▼
   ┌─────────────────────────────────────────┐
   │  platform monorepo (this repo)          │
   │  ┌───────┐ ┌─────┐ ┌────────┐ ┌──────┐  │
   │  │  kit  │ │ dsl │ │ protos │ │ ...  │  │
   │  └───────┘ └─────┘ └────────┘ └──────┘  │
   └─────────────────────────────────────────┘
```

## Boundaries

- **`kit/`** — Go framework. Service code only ever imports from here, never
  from `services-sibling` packages.
- **`dsl/`** — standalone Go program. Reads `service.yaml`, emits K8s YAML.
- **`protos/`** — language-agnostic contracts. Both Go services and Python
  workers may consume them.
- **`codegen/`** — Go tools that produce Go/JSON/K8s artefacts.
- **`ci-actions/`** — GitHub Actions reusable workflows.
- **`manifests/`** — hand-written K8s YAML for cross-cutting concerns.
