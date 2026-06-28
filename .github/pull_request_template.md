<!--
  Pull request template for the scape-labs/platform monorepo.

  Fill out every section. The reviewers will use this checklist to triage
  the PR, so keep it focused and link out to context (design docs, issues,
  ADRs) rather than duplicating them here.
-->

## Summary

<!-- 2-3 sentences: what does this PR change and why? Link the issue or
     design doc. Mention the modules touched (kit/, dsl/, codegen/, ...). -->

## Why

<!-- What problem does this solve? What is the user-visible impact? If this
     closes an issue, use "Closes #123" so GitHub auto-links it. -->

## Type of change

<!-- Pick one. Delete the rest. -->

- [ ] Bug fix (non-breaking change that fixes an issue)
- [ ] New feature (non-breaking change that adds functionality)
- [ ] Breaking change (fix or feature that would cause existing functionality to change)
- [ ] Refactor / chore (no user-facing change)
- [ ] Documentation / CI / infra only

## How tested

<!-- How did you verify the change? Tick all that apply and add a short
     note per item (commands run, outputs observed, links to CI runs). -->

- [ ] Unit tests added/updated
- [ ] Integration / end-to-end tests
- [ ] Manual verification (describe steps below)
- [ ] CI is green

<!-- Paste relevant command output, log snippets, or screenshots here. -->

## Documentation

- [ ] README / docs updated
- [ ] Inline / GoDoc comments updated
- [ ] No documentation change needed

## Checklist

- [ ] I have read the contributing guidelines
- [ ] My changes generate no new warnings
- [ ] I have added tests that prove my fix/feature works
- [ ] New and existing unit tests pass locally (`make test`)
- [ ] Lint passes locally (`make lint`)
