# 0004: A guard process owns the database connection

- Status: accepted. Narrows [0002](0002-services-are-compiled-into-entries.md), which still holds for every other service
- Date: 2026-12-27
- Measured on: Blood 0.0.25, Linux arm64, PostgreSQL 17

## Context

If a line opens the database itself, it holds the password, and no rule can bind it. `sql.ReadOnly` doesn't look at the SQL, so a write sent as a query passes.

## Decision

`database = "NAME"` in `console.toml` names an environment variable. The console starts a guard (`bloody guard`), which alone reads it, connects, and applies the mode. Lines get a `sql.Db` that forwards to the guard through `bridge/`.

Protected environments may not list a driver under `services`. The check looks for the drivers' names, so a project layer that hides one gets past it.

## Consequences

- The policy runs where a line can't remove it.
- Lines don't compile a driver: with PostgreSQL they take about 0.5 to 0.9 s, against 1.4 to 2.4 s with SQLite compiled in.
- The project needs only the `sql` package to use the console, not the driver.
- The client half of the bridge is compiled inside the project's package. Its source is copied into `console/bridge_source.blood` by `tools/embed-bridge.sh`, and the copied manifest gets the `.Net` capability.
- Driver-specific services, such as `sql.pg.Pg`, aren't available this way.
- Mode and address are fixed when the console opens. Changing them in `console.toml` needs a restart.
