# 0001: Database drivers stay out of compiled entries

- Status: superseded by [0002](0002-services-are-compiled-into-entries.md). The measurement below doesn't hold in general
- Date: 2026-12-27
- Measured on: Blood 0.0.25, Linux arm64, 10 cores, `--dev` builds

## Context

The console compiles every entry. The obvious way to give an entry a database is to wrap it in `provide { sql.sqlite.Open(...) }` and run it.

After a one-character change to the entry, `blood run --dev` took:

- about 9.3 s with `sql.sqlite` provided in the entry
- about 0.23 s with only the `sql` interface and a test layer

`sql.pg` was not measured.

## Decision

Code compiled for each entry may depend on `sql`, never on `sql.sqlite`, `sql.pg` or another driver. A long-lived process owns the driver and the connection, and entries reach it through a layer that implements `sql.Db`.

## Consequences

- Entries stay fast, and one connection and transaction can span many entries.
- Credentials stay out of the code the user runs, and the safety policy has one home.
- We must maintain the forwarding layer in `bridge/`. It was unproven when this was decided; it has since been built, and a changed entry takes about 0.3 s through it.
- If a later Blood release makes linking drivers cheap, revisit this.
