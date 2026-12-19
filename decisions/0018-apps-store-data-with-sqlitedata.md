---
status: accepted
date: 2026-12-19
decision-makers: Jorge
---

# Store app data with SQLiteData and sync it through iCloud

## Context and Problem Statement

The apps record personal data (tasks, diary entries, gym sets) on an iPhone and a Mac. The data
must work offline, stay in step on both devices and outlive the prototype that first records it.
There is no server by default. How do the apps store and sync data?

## Decision Drivers

* Works fully offline
* iPhone and Mac show the same data
* No server to run or pay for
* Data stays readable and exportable when an app is rewritten

## Considered Options

* SQLiteData (`pointfreeco/sqlite-data`) with its CloudKit `SyncEngine`
* SwiftData with CloudKit
* A SQL database on AWS

## Decision Outcome

Chosen option: "SQLiteData with CloudKit", because it keeps a real local SQLite database, syncs
it through the user's own iCloud and fits TCA (ADR-0017). The schema follows its sync rules from
the first table:

* Every table has a UUID primary key
* No `UNIQUE` constraints other than the primary key
* Columns are never removed or renamed, and tables are never renamed; new columns are nullable or
  have a default

### Consequences

* Good, because the app works the same with or without a connection
* Good, because the data is plain SQLite, which other tools can read
* Bad, because conflicts always resolve as "last edit wins" per column, and that can't be changed
* Bad, because a poor table or column name is permanent once synced
* Bad, because iCloud needs a paid Apple Developer membership, even for development

### Confirmation

Review of every migration against the three rules. `SyncEngine` validates the schema when it is
created, so a test that creates it catches a unique constraint.

## Pros and Cons of the Options

### SQLiteData with CloudKit

* Good, because the sync engine can be added to an existing database
* Good, because tables to sync are listed explicitly, so caches can stay local
* Bad, because it is a third-party package at the centre of every app

### SwiftData with CloudKit

* Good, because it is Apple's own framework, with no dependency
* Bad, because it hides the SQL and the schema, which this data should outlive
* Bad, because it is built around SwiftUI views rather than reducers

### A SQL database on AWS

* Good, because the data could be used outside Apple platforms, and it is a wanted learning topic
* Bad, because it needs an API, accounts, backups and a monthly bill before there are users
* Bad, because offline use would still need a local database and custom sync

## More Information

Licence: MIT. Latest release when written: 1.13.0.

Not decided here: several apps syncing through one shared iCloud container. Apple allows it for
apps of the same team, but SQLiteData's behaviour with two apps on one container is untested. It
gets its own ADR after a prototype.
