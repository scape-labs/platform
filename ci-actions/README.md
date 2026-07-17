# ci-actions

Composite GitHub Actions shared across scape-labs repos live here
(`ci-actions/<action-name>/action.yml`), callable as:

```yaml
uses: scape-labs/platform/ci-actions/<action-name>@v1
```

> **Note:** the *reusable workflows* that used to live under
> `ci-actions/.github/workflows/` moved to this repo's root
> [`.github/workflows/`](../.github/workflows/) — GitHub can only resolve
> cross-repo `workflow_call` from that location. See `WORKFLOWS.md` for the
> catalogue and monorepo ADR 0002 for the restructure.

No composite actions exist yet; add one when a step sequence repeats across
two or more workflows (setup-go + cache, docker build/push, argo sync-wait).
