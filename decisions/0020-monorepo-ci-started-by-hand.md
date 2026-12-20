---
status: proposed
date: 2026-12-20
decision-makers: Jorge
---

# Check the apps monorepo locally and start its CI by hand

## Context and Problem Statement

`ultra-tools` is private, so its macOS CI minutes are not free like the libraries' are. On
2026-12-19, its CI used about $8.83 of a $12 monthly limit in one day. Each push to a pull request
started a full run: lint, tests, and every package and app built for iOS and macOS, about 27 macOS
minutes or $1.70. How do we keep checking changes without running out of minutes?

## Decision Drivers

* CI costs stay inside the monthly limit
* Every change is still checked before it merges
* A CI result shows on the pull request
* Little new CI code to maintain

## Considered Options

* `make check` locally, and a smaller CI started by hand
* Keep CI on every push to a pull request
* Use the owner's Mac as a self-hosted runner
* Pay for extra minutes

## Decision Outcome

Chosen option: "`make check` locally, and a smaller CI started by hand", because the local run is
free and covers more than CI does, and CI is still there when a clean machine matters.

* `make check` runs before every push: lint, tests, and the apps built for iOS and macOS. The
  libraries get the same command, with a build for every declared platform.
* `make ci` starts CI on a pushed branch, for a risky pull request and before a release. It uses
  `workflow_dispatch`.
* CI in the monorepo runs lint, tests and the iOS app build, estimated at 9 macOS minutes or $0.60.
* The libraries' CI does not change: it is free and runs on every pull request.

### Consequences

* Good, because a push costs nothing except the pull request title check
* Good, because problems show up before the push
* Bad, because a pull request can merge without CI; nothing on GitHub enforces `make check`
* Bad, because only `make check` builds the macOS app. This changes the confirmation in ADR-0019,
  which says CI builds both platforms
* Bad, because nothing builds iOS code that no app uses yet, unless someone runs
  `make build PLATFORM=iOS`
* Bad, because Dependabot pull requests get no CI and need a local `make check`

### Confirmation

`ci.yml` in `ultra-tools` has only the `workflow_dispatch` trigger. Review checks that
`make check` passed.

## Pros and Cons of the Options

### `make check` locally, and a smaller CI started by hand

* Good, because `workflow_dispatch` reports its checks on the branch's latest commit, with no extra
  code. A "run CI" comment would have to check out the pull request and post the status itself, and
  a label has to be removed and added again for each run
* Bad, because it depends on remembering to run it
* Bad, because it tests the branch, not its merge with `main`

### Keep CI on every push to a pull request

* Good, because nobody has to remember anything
* Bad, because the monthly limit covers about seven full runs

### Use the owner's Mac as a self-hosted runner

* Good, because the minutes are free
* Bad, because the owner rejected it

### Pay for extra minutes

* Good, because nothing changes in the workflow
* Bad, because the owner does not want to pay for them

## More Information

Rules: CI-3, CI-5 and CI-7 in `standards/ci.md`, and the PLAT-3 exception in
`standards/platforms.md`. They were changed on 2026-12-20, before this ADR was written.

Review if the repo becomes public, the GitHub plan changes, or a change that passed `make check`
breaks on another machine.
