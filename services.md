# Services using this platform

This file enumerates every scape-labs service deployed by this repo's
workflows and GitOps state. Services live in the
[monorepo](https://github.com/scape-labs/monorepo); kit/dsl moved there too
(monorepo ADR 0002). Updated by the platform team on each new on-boarding.

| Service | Repo | Tier | Owner |
|---|---|---|---|
| bulksms | scape-labs/monorepo (services/service-bulksms) | 1 | @team/messaging |
| wirepay | scape-labs/monorepo (services/service-wirepay) | 0 | @team/payments |
| dura | scape-labs/monorepo (services/service-dura) | 0 | @team/lending |
| flow | scape-labs/monorepo (services/service-flow) | 1 | @team/flows |
| flow-ussd | scape-labs/monorepo (services/service-flow-ussd) | 1 | @team/flows |

## Adding a new service

1. File a [platform onboarding issue](#) using the `onboarding/new-service` template.
2. Wait for the platform team to assign a team-of-record and tier.
3. Create `services/service-<your-service>/` in the monorepo using the scaffold in `docs/onboarding/new-service.md`.
4. Add a row to this table.
