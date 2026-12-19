---
status: proposed
date: 2026-12-19
decision-makers: Jorge
---

# The apps target iOS 27 and macOS 26; the libraries stay on the 26 releases

## Context and Problem Statement

ADR-0004 puts the app on the 27 releases, partly because it "has no older users to support". The
first app, Daybook, has one user, and that user's Mac runs macOS 26 and can't be upgraded before
late March 2027. macOS refuses to open an app that declares a newer minimum, so Daybook can't run
there, and it is needed from 1 January 2027. Which minimum OS versions do the apps declare?

## Decision Drivers

* Daybook runs on the owner's iPhone and Mac by 1 January 2027
* Use the newest APIs where possible
* Minimal availability checks in code

## Considered Options

* Apps on iOS 27 and macOS 26
* Apps on the 27 releases (ADR-0004)
* Apps on the 26 releases everywhere

## Decision Outcome

Chosen option: "Apps on iOS 27 and macOS 26", because it is the smallest change that lets the app
run on both devices. The libraries stay on the 26 releases, as in ADR-0004. Once accepted, this
ADR supersedes ADR-0004.

### Consequences

* Good, because Daybook opens on the owner's Mac
* Good, because iOS code still uses 27-only APIs freely
* Bad, because a 27-only API in code shared with the Mac needs an `@available` check
* Bad, because the two platforms have different minimums to remember

### Confirmation

Every `Package.swift` and app project in `ultra-tools` declares iOS 27 and macOS 26. CI builds
both, and the compiler rejects an unchecked macOS 27 API.

## Pros and Cons of the Options

### iOS 27 and macOS 26

* Good, because the Daybook code at the time of writing builds for macOS 26 with no change
* Bad, because shared SwiftUI code can't use macOS 27 APIs without a check

### The 27 releases

* Good, because there is one minimum and no availability checks
* Bad, because the app can't run on the Mac it is written for

### The 26 releases everywhere

* Good, because there is one minimum, shared with the libraries
* Bad, because it gives up iOS 27 APIs with no user who needs that

## More Information

Supersedes ADR-0004 once accepted. On acceptance, set the status of ADR-0004, and update PLAT-1
and the rationale in `standards/platforms.md`.

Review when the Mac can run macOS 27, not before late March 2027.
