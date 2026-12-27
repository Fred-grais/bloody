# bloody

A generic interactive console for Blood projects, in the spirit of `rails console`: type Blood code and have it run with your whole application in reach, in development and in production. The database is one service among others; don't let it shape everything.

Status: `bloody console` evaluates one entry at a time (`console/`), and `bloody run` a whole file the same way. It provides the services a project lists in `console.toml` and keeps variables between lines. A guard process (`guard/`) holds the database connection and enforces read-only and sandbox modes; lines reach it through `bridge/`. Pick work from `docs/roadmap.md`.

"Blood" here is Anomaly's language ([anomalyco/blood](https://github.com/anomalyco/blood), blood-lang.org). `jkindrix/blood` is an unrelated language with the same name; ignore its docs and syntax.

## Before writing Blood

Blood is newer than most training data and breaks compatibility between releases, so look things up instead of guessing.

- Load the `blood` skill. `tools/setup.sh` links it to the copy shipped with the pinned toolchain, so it matches the compiler.
- `blood guide list`, then `blood guide <topic>`: offline docs for this exact version.
- `blood map --sig 'std.text.*'` and `blood show --docs NAME`: real signatures. For packages not yet added, grep `.claude/skills/blood/pkg.sig`.
- Before writing a helper, check that `std` or a first-party package doesn't already have it.

## Commands

| Task | Command |
|---|---|
| Install the pinned toolchain, Clang and the skill | `sh tools/setup.sh` |
| Inner loop | `blood test` |
| Try the console on the sample project | `blood run -- console examples/shop` |
| Test a whole console session | `sh tools/test-console.sh` |
| Test a session that uses variables | `sh tools/test-variables.sh` |
| Test a session that uses a database | `sh tools/test-services.sh` |
| Run scripts the way a shell does | `sh tools/test-scripts.sh` |
| Type into a console through a pseudo-terminal | `sh tools/test-terminal.sh` |
| Install into a temporary folder and use the command | `sh tools/test-install.sh` |
| Test safety on a real PostgreSQL, if installed | `sh tools/test-postgres.sh` |
| Copy `bridge/` into the console after changing it | `sh tools/embed-bridge.sh` |
| Time a changed entry; run after touching `bridge/` | `sh tools/time-entry.sh` |
| Redraw the README's pictures after changing what the console prints | `python3 tools/make-images.py` |
| Finish gate, required before calling work done | `sh tools/check.sh` |

`blood` lives in `~/.blood/bin`. GitHub runs the finish gate on every push, and fails if a test was skipped. There is no formatter yet; match the surrounding code.

## Read before changing

| Touching | Read |
|---|---|
| Evaluation, processes, sessions | `docs/architecture.md`, `docs/decisions/` |
| Databases, credentials, anything that runs in production | `docs/safety.md` |
| A confusing compiler error | `docs/blood-notes.md`, then `blood guide traps` |

## Rules

- Database rules belong in `guard/policy.blood`, never in code compiled with the line, which could remove them.
- Never copy a project's data into the mirror. It holds only files the compiler reads.
- Never run a line more than once. Retry only code the compiler refused.
- Never re-run earlier entries to rebuild state. They may have written to a real database.
- Never print, log or store a database URL or password, including in history files and error messages.
- Tests use `sql.sqlite.Memory`, `sql.Recorder` or a disposable database, never one named by the developer's environment.
- `caps` in `package.blood` lists the host access we use. Widen it only in the change that needs it.
- Tests go in a sibling `*_tests.blood`. Put logic in functions that take services through `needs`, so tests can replace them.

## Keeping docs true

- A decision that is costly to reverse gets a numbered file in `docs/decisions/`.
- Mark claims about Blood's behaviour as measured (with version) or as unverified. Re-measure after a toolchain upgrade.
- Add a surprise to `docs/blood-notes.md` only if the official guide doesn't cover it.
- Update `docs/roadmap.md` when an item lands.
