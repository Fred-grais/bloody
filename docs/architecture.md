# Architecture

"Measured" facts come from experiments on Blood 0.0.25, Linux arm64, 10 cores, on 2026-12-27. Everything else is a proposal.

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
2. State can outlive an entry, but a trap kills the process it runs in, so that must not be the only copy.

## The prompt

| File | Role |
|---|---|
| `console/project.blood` | Finds the package, and its workspace |
| `console/environment.blood` | Reads the services of the chosen environment from `console.toml` |
| `console/mirror.blood` | Keeps a private copy of the project in `~/.cache/bloody` |
| `console/draft.blood` | Turns a line into a program and revises it when the compiler refuses. Pure functions |
| `console/repl.blood` | The loop: sync, compile, revise, run |
| `console/keyboard.blood` | Reads an entry from a terminal. Raw mode lasts only while typing |
| `console/editor.blood` | What each key does, and how the entry is drawn. No I/O |
| `console/complete.blood` | Tells code from text and comments, and whether an entry needs another line |
| `console/script.blood` | Reads the file for `bloody run` |
| `console/history.blood` | Earlier entries, on disk |
| `console/completion.blood` | What Tab can offer, given the names there are. No I/O |
| `console/symbols.blood` | Asks the compiler for those names, and keeps them until the project changes |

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

## Variables

| File | Role |
|---|---|
| `console/variables.blood` | Parses `let`, tracks each variable's name, type and handle, and adds our exported symbol to the copied manifest |
| `console/keeper.blood` | The keeper's source, and the console's side of the conversation |

```text
 console  -- path of a compiled line -->  keeper  -- fork -->  child runs the line
          <-- handle, failure or signal --                      and becomes the keeper if it succeeds
```

- `let x = ...` and any line that names a variable are compiled as a `dylib` and run in the keeper (ADR 0003). The rest run as programs of their own. `Draft.is_kept` decides.
- The generated code takes each variable out of its `std.hot` box, runs the line, and puts it back only if the line succeeded.
- A variable must be `std.Storable`. A value borrowed from another variable is cloned.
- The keeper starts with the first variable and exits when the console's end of the socket closes, even if the console is killed. The socket's folder in `/tmp` is private and is removed as soon as they have connected.

## Completion

Names come from `blood --json map --sig 'ROOT.*'`, one package at a time, when Tab first needs it: about 0.5 s for a small project or for `std` (measured on 0.0.25), then from memory. A struct's fields come from `blood --json show`. Nothing the user typed is compiled or run, so Tab has no side effects. Types are followed from a variable, or from what a function says it returns, through fields, methods and the items of lists. Other generic types, such as `Option`, are not looked into.

## Scripts

`bloody run` opens the same session as a console, compiles the file as one entry (`Draft.script_source`), and runs it once. Declarations go to the top level of the generated file and statements into its `main` (`split_script`); each part keeps an empty line for every line of the other, so that errors can point into the script. A script differs from a line in three ways: the value isn't printed, it gets our standard input, and an unqualified name is completed only where the compiler reports it, since the same name can be a variable further on.

## Ctrl-C and other signals

While a line runs, the terminal sends the interrupt to every process in the console's group. The console watches for it instead of dying, the compiler or the line dies, the keeper ignores it, and the guard is in a group of its own. If a line was stopped, the console writes `stop` to the guard, which opens a second connection to cancel the query (`sql.pg` can't, and `sql.Db` can't be shared between threads).

SIGTERM is passed on to the running program, and `bloody` ends after it with status 143. It is only watched while something runs, so that it ends an idle console as usual. SIGHUP isn't watched, because that would undo `nohup`. The keeper notices by itself that the console is gone, and ends the line it was running.

When input isn't a terminal, entries are single lines and an interrupt ends the console.

## The database

```text
 line  -- sql.Db calls, bridge/ -->  guard: policy  -->  database
```

| File | Role |
|---|---|
| `console/database.blood` | Chooses the mode, starts the guard, gives lines the bridge and hides the address from them |
| `guard/process.blood` | The guard: connects, then serves lines until the console ends |
| `guard/policy.blood` | The read-only and sandbox rules, as layers around the connection |

A sandbox is a transaction the guard begins when a line connects, and rolls back when no line has for `idle_seconds`. After each line it checks that the transaction is still there. Either way, the next line that uses the database is refused, and the one after it gets a new sandbox.

ADR 0004 says why, and `docs/safety.md` what it guarantees.

## The bridge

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

## Production

Compiling entries needs the Blood toolchain, Clang and the project's source. Most production hosts have none of these, so the first target is to run the console on a developer machine or bastion and reach the database through a tunnel. Running on the production host itself is a later question.
