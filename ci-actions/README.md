# ci-actions/

Reusable GitHub Actions workflows for every scape-labs service.

This directory is the canonical home of what used to live in
`scape-labs/ci-actions`. Services consume them with
`uses: scape-labs/platform/.github/workflows/<name>@main`.

## Workflows

| File                                | Purpose                                |
| ----------------------------------- | -------------------------------------- |
| `reusable-go-ci.yml`                | build + test + lint for Go services    |
| `reusable-dsl-validate.yml`         | validate `service.yaml` (v0.8)         |
| `reusable-deploy-staging.yml`       | `dsl apply --env staging`              |
| `reusable-deploy-prod.yml`          | `dsl apply --env prod` + approval gate |
| `reusable-egress-validate.yml`      | check egress coverage in code          |
| `reusable-cron-lint.yml`            | lint cronfig literals                  |
| `reusable-alerts-validate.yml`      | validate `alerts.rules.yaml`           |
| `reusable-descriptor-validate.yml`  | validate descriptor block              |

## Owner

Platform team / DevEx.
