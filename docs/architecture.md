# Architecture

The prompt with its environments (`console/`) and the database bridge (`bridge/`) are built but not yet joined; the rest is not built. "Measured" facts come from experiments on Blood 0.0.25, Linux arm64, 10 cores, on 2026-12-27. Everything else is a proposal.

## The problem

Blood is compiled ahead of time and has no `eval`. A console therefore has to compile each entry, run it, and keep variables alive for the next one.

## What we measured

| Experiment | Result |
|---|---|
| Compile and run a changed entry that calls the project's own functions (`blood run --dev`) | about 0.4 s |
| Same, using only the `sql` interface package | about 0.23 s |
| Same, with the SQLite engine (`sql.sqlite`) linked in | 1.1 to 1.4 s, after a first compile of 12 to 16 s. It was once 9 s every time (ADR 0002) |
| Same, with the PostgreSQL driver or an HTTP client linked in | about 0.5 s, after a first compile of about 5 s |
| Same, querying SQLite in another process through the bridge (`tools/time-entry.sh`) | about 0.3 s |
| Build a small hot-load image (`blood build --dev --emit dylib`) | about 0.3 s |
| Pass a struct holding a `Vec<str>` from one hot-loaded image to a second, separately built one via `std.hot` | works |
| Same, after changing the struct's fields | trap, process exits 101 |

Two consequences:

1. Entries are fast enough to compile one by one, even with a project's services in them. SQLite is the slowest we know of.
2. State can outlive an entry, but a trap kills the process that holds it.

## The prompt

| File | Role |
|---|---|
| `console/project.blood` | Finds the package, and its workspace |
| `console/environment.blood` | Reads the services of the chosen environment from `console.toml` |
| `console/mirror.blood` | Keeps a private copy of the project in `~/.cache/bloody` |
| `console/draft.blood` | Turns a line into a program and revises it when the compiler refuses. Pure functions |
| `console/repl.blood` | The loop: sync, compile, revise, run |

For each line:

1. Copy changed files to the mirror, so edits apply at once and nothing is written to the project. Only files the compiler reads are copied, so databases and `.env` files stay where they are. Blood refuses symbolic links, so it has to be a copy.
2. Generate `bloody_entry/entry.blood` in the mirrored package and build it.
3. If the compiler refuses, change the draft to answer its first message and build again: qualify a bare name, declare failure types and add `?`, give bare literals a type, or give up on printing a type without `Show`.
4. Run the program once, in the project's own folder.

**Only step 4 runs the user's code, and only once.** Keep building and running separate: `blood run` can't tell "refused" from "ran and failed", and retrying the second would repeat side effects.

A bare name is qualified only when the compiler suggests exactly `package.name`. Accepting a near miss could run a different function than the one typed.

The revisions read the compiler's messages, whose wording can change in any release. `tools/test-console.sh` covers each one; run it after an upgrade.

An entry is part of the project's package, so the package's `caps` apply to it.

## Environments

`console.toml` sits next to `package.blood`:

```toml
[development]
services = ['shop.Mailer.Print', 'sql.sqlite.Open("dev.db", .{})']

[production]
services = ['shop.Mailer.From(std.sys.Env.var("MAIL_FROM") ?? "")']
```

- `development` is used unless `--env NAME` is given. An unknown name is an error, never a fallback.
- Each string is a Blood layer, placed as written in the entry's `provide`. `std.sys.Host` is always there, so a layer's arguments can read environment variables.
- The file is read again for every line. Services start afresh for every line that uses one, so only what they store outside the process survives (ADR 0002).
- A line is first compiled with nothing but `std.sys.SystemStdio`. If the compiler says it needs any other service, the whole list is added. Offering all of `std.sys.Host` at first would be wrong: a line could silently get the real clock when the environment replaces it. The one gap is an environment that replaces `std.sys.Stdio`, which lines without other services ignore.
- Never write a secret in it. The text ends up in the generated source.
- A layer whose own `let` calls a failing service operation directly, such as `let t = std.sys.Fs.read_text(path)?`, doesn't compile in Blood 0.0.25 (`layer_step`). Move the call into a function.

## Proposed shape

```text
 console                     worker                      entry image
 terminal, history     <-->  loads images, holds   <--   one per entry, built by
 compiles entries            the session's variables     `blood build --emit dylib`
 owns the DB connection
 enforces the safety policy
```

- **Console.** Long-lived. Reads input, wraps it in a generated source file, calls `blood`, shows diagnostics. It is the only process with credentials and a driver.
- **Worker.** Loads each entry image with `dlopen` and keeps variables in `std.hot` handles. If an entry traps, the worker dies and variables are lost, but the console and its connection survive.
- **Entry image.** Contains the user's code and a small layer implementing `sql.Db` that forwards calls to the console. `sql.Db` is an ordinary Blood service, so project functions declared `needs { sql.Db }` run unchanged.

## The database bridge

| File | Role |
|---|---|
| `bridge/wire.blood` | Requests and replies as bytes. Raise `PROTOCOL` when an encoding changes |
| `bridge/frame.blood` | Length-prefixed frames over a socket, 64 MiB at most |
| `bridge/client.blood` | `Remote(path)`, the `sql.Db` layer an entry provides |
| `bridge/server.blood` | `serve(fd)`, which runs an entry's calls on the database in scope |

Behaviour to rely on:

- Neither side names a driver. Policy layers such as `sql.ReadOnly` go around `serve`, where the entry can't remove them.
- An entry can only use transactions it began on its own connection. Any still open when it disconnects are rolled back, and `serve` fails if that rollback does.
- After a transport failure, the entry's connection stays unusable and every call fails `Connection`. If that happens during a commit, the entry can't know whether it took effect.
- A result over 64 MiB fails with `Usage`, after the statement has run.

Limits so far: `serve` handles one connection and blocks while a query runs, so killing an entry doesn't cancel its query. Services specific to a driver, such as `sql.sqlite.Sqlite` or `sql.pg.Pg`, don't cross the bridge.

## Session variables

`let x = ...` must be visible to later entries, so the generated code has to store each variable and re-declare it with its type. A variable must be `std.Storable`: views, closures and slices can't be kept, and the console should say so clearly.

Changing the type of stored state makes `std.hot` trap. Compare the `--state-type` ABI sidecar file before loading, or give each variable its own handle so that adding one doesn't change the others.

## Unproven, in order of risk

1. Finding the type of `x` in `let x = expr` so it can be re-declared.
2. Running entries through the bridge from an environment, so that a production database is never opened by the entry itself.

## Production

Compiling entries needs the Blood toolchain, Clang and the project's source. Most production hosts have none of these, so the first target is to run the console on a developer machine or bastion and reach the database through a tunnel. Running on the production host itself is a later question.
