# Git Workflow Standard

## Purpose

`main` is always releasable and history is readable.

## Scope

All repositories.

## Rules

| ID | Level | Rule |
| --- | --- | --- |
| GIT-1 | MUST | `main` is protected; changes land through pull requests |
| GIT-2 | MUST | PRs merge only with green CI |
| GIT-3 | SHOULD | Commit messages and PR titles follow Conventional Commits |
| GIT-4 | SHOULD | PRs land as merge commits, which keep their atomic commits; squash a PR whose separate commits are not worth keeping |
| GIT-5 | SHOULD | Branch names follow `type/short-description` (e.g. `feat/elevation-fill`) |

## Enforcement

| Rule | Check | Where |
| --- | --- | --- |
| GIT-1 | `Main` ruleset: PRs only, no force push or deletion | GitHub settings |
| GIT-2 | `Main` ruleset: required checks listed in the CI Standard | GitHub settings |
| GIT-3 | PR title check (`pr-title / check`) | reusable `pr-title.yml` |
| GIT-4 | Repo merge settings | GitHub settings |
| GIT-5 | Review | PR |

## Exceptions

* `ultra-tools` (GIT-1, GIT-2): private, and GitHub's free plan has no rulesets or branch
  protection for private repositories. Changes still go through PRs by convention, and
  `make check` passes before each push (CI-7). CI is started by hand (CI-5).
* Repository admins may bypass the `Main` ruleset in an emergency. A bypass also skips the
  required checks.

## Rationale

* ADR-0020: Check the apps monorepo locally and start its CI by hand (the `ultra-tools` exception)
* No ADR for the rest: these rules follow common GitHub practice. Write one if a rule is contested.

## Last reviewed

2026-12-20
