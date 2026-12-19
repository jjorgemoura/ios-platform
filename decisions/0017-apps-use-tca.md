---
status: proposed
date: 2026-12-19
decision-makers: Jorge
---

# Build the apps with the Composable Architecture

## Context and Problem Statement

`ultra-tools` will hold several apps that share features through local packages, starting with the
Daybook prototype. They need one way to structure state, side effects and navigation, so that a
feature can move between apps and be tested without UI. Which architecture do the apps use?

## Decision Drivers

* Features are packages that more than one app can compose
* Logic is testable without running the UI
* The owner already knows the approach and has used it (TrailBookz)
* Third-party dependencies are kept few, and each has an ADR (API-3)

## Considered Options

* The Composable Architecture (TCA, `pointfreeco/swift-composable-architecture`)
* Plain SwiftUI with `@Observable` models

## Decision Outcome

Chosen option: "TCA", because composing features from packages is its main purpose, and the owner
wants every app to share it. It applies to the apps in `ultra-tools` only. The public libraries
don't depend on it.

### Consequences

* Good, because every app and feature has the same shape, so features can be shared
* Good, because reducers are tested exhaustively with `TestStore`
* Bad, because every app depends on a large third-party package and its release cycle
* Bad, because macros and transitive dependencies lengthen clean builds in CI

### Confirmation

Review: feature logic in `ultra-tools` lives in reducers. No public library lists TCA in its
`Package.swift`.

## Pros and Cons of the Options

### TCA

* Good, because it has one answer for state, effects, dependencies and navigation
* Good, because it works with SQLiteData (ADR-0018), from the same authors
* Bad, because it has a learning curve and adds ceremony to small screens

### Plain SwiftUI with `@Observable` models

* Good, because it needs no third-party architecture dependency
* Good, because small screens take less code
* Bad, because composition, effects and navigation conventions would have to be invented and
  enforced by review

## More Information

Licence: MIT. Latest release when written: 1.27.0.
