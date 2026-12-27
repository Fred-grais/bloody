# 0002: An environment's services are compiled into each entry

- Status: accepted. Supersedes [0001](0001-drivers-stay-out-of-entries.md)
- Date: 2026-12-27
- Measured on: Blood 0.0.25, Linux arm64, 10 cores, `--dev` builds

## Context

ADR 0001 kept database drivers out of entries because each one took about 9 s to compile with SQLite. That was wrong as a general claim. Measured again in fresh folders, with a changed entry each time:

| Provided in the entry | First compile, empty compiler cache | Each changed entry after |
|---|---|---|
| `sql.sqlite.Memory` | about 16 s | 1.1 to 1.4 s |
| `sql.pg.Open` (never connected) | about 5 s | 0.45 to 0.55 s |
| `http.ClientFetch` | about 5 s, cache not empty | 0.4 to 0.6 s |

In the folder used for ADR 0001, every changed entry really did take 9 s, several times in a row. That stopped during these experiments and we couldn't reproduce it, so the cause is unknown and it may come back.

## Decision

A project lists its services in `console.toml`, per environment, as ordinary Blood layers. The console compiles them into each entry. This works for any service, not only databases, and needs no code in the project beyond the layers it already has.

The file is TOML because a Blood `bundle` can't hold layers that take arguments, such as a path or a pool size.

## Consequences

- Every service works the same way, including driver-specific ones such as `sql.sqlite.Sqlite`.
- Services start afresh for each line. An in-memory database is empty every time, and a transaction can't span lines.
- With SQLite, a line typed in the console took 1.8 to 3.6 s, because each revision of the draft is another compile. The first line took 14 s. Services with cheaper drivers should be faster, but weren't timed in the console.
- The entry holds the credentials, so nothing can enforce a safety policy against it. That isn't acceptable for production databases. `bridge/` still exists for that, and for transactions that span lines (roadmap step 5).
