# Platforms Standard

## Purpose

Each library declares and builds exactly the platforms it supports.

## Scope

`Package.swift` of every library; the app's Xcode project.

## Rules

| ID | Level | Rule |
| --- | --- | --- |
| PLAT-1 | MUST | Libraries declare the 26 releases as minimum; the apps declare iOS 27 and macOS 26 |
| PLAT-2 | MUST | Each library declares all five platforms (iOS, macOS, watchOS, tvOS, visionOS) at the 26 release, except where the table below says No |
| PLAT-3 | MUST | Every declared platform builds in CI, one build per platform, and the CI `platforms` input matches `Package.swift` |
| PLAT-4 | SHOULD | Foundation-only libraries (gpx-swift, fit-swift) also build on Linux in CI |
| PLAT-5 | SHOULD | A library that cannot support a platform opts out in the table below and lists it under Exceptions |

| Library | iOS / iPadOS | macOS | watchOS | tvOS | visionOS | Linux (CI) |
| --- | --- | --- | --- | --- | --- | --- |
| gpx-swift | 26 | 26 | 26 | 26 | 26 | Yes |
| fit-swift | 26 | 26 | 26 | 26 | 26 | Yes |
| map-swift | 26 | 26 | 26 | 26 | 26 | No |
| gps-swift | 26 | 26 | 26 | 26 | 26 | No |
| audio-swift | 26 | 26 | 26 | 26 | 26 | No |

gpx-swift is the reference implementation; the other libraries are scaffolded. Review each row when its library gets real code, and mark a platform No where its frameworks are unavailable (for example CoreLocation features on tvOS).

## Enforcement

| Rule | Check | Where |
| --- | --- | --- |
| PLAT-1 | Review | `Package.swift` |
| PLAT-2 | Review against table | `Package.swift` |
| PLAT-3 | `build` matrix over the `platforms` input | reusable `ci.yml` |
| PLAT-4 | Linux build job | reusable `ci.yml` |
| PLAT-5 | Opt-outs recorded in this table | review |

## Exceptions

* `ultra-tools` (PLAT-3): CI runs the tests on macOS and builds the apps for iOS only, to limit
  paid minutes (CI-5). `make check` builds the apps for iOS and macOS locally (CI-7).

## Rationale

* ADR-0019: The apps target iOS 27 and macOS 26; the libraries stay on the 26 releases
* ADR-0020: Check the apps monorepo locally and start its CI by hand

## Last reviewed

2026-12-20
