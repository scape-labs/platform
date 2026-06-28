# Adding a new service

## 1. Choose a name and tier

Pick a kebab-case name (`wirepay`, `bulksms`, `admin-tool`) and a tier
(`0`, `1`, or `2`). See `dsl/docs/tier-rules.md` for what each tier means.

## 2. Add a `service.yaml`

Copy the closest reference from `dsl/examples/` and edit it. v0.8 is
required.

## 3. Import kit

Add a `replace github.com/scape-labs/kit => github.com/scape-labs/platform`
directive to your service's `go.mod` (until kit is published as its own
module).

## 4. Wire CI

In your service's `.github/workflows/ci.yml`, add the reusable workflows
as job steps (each as a separate `- uses:` entry under `jobs.<id>.steps`):

```yaml
steps:
  - uses: scape-labs/platform/.github/workflows/reusable-go-ci.yml@main
  - uses: scape-labs/platform/.github/workflows/reusable-dsl-validate.yml@main
```

## 5. Open a PR

Once green, the platform on-call will review and approve the deploy to
staging.
