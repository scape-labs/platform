# codegen/

Code generators used across the platform:

- `cmd/protoc-gen-go/`  — thin wrapper around the buf-generated Go plugin
  (handy so we can pin our own options).
- `cmd/cronfig-gen/`   — turns `cronfig.Config` literals into JSON for the
  runtime cron registry.
- `cmd/dsl-gen/`       — batch `dsl apply` runner used by the deploy
  reusable workflows.

## Owner

Platform team.
