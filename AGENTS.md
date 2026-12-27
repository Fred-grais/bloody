# bloody

An interactive console for Blood projects, in the spirit of `rails console`: type Blood code, have it run against your project's own modules and a real database, in development and in production.

Status: no console yet. `main.blood` parses `--help` and `--version`, and `bridge/` lets compiled entries use a database held by another process. Pick work from `docs/roadmap.md`.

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
| Run | `blood run -- --help` |
| Time a changed entry; run after touching `bridge/` | `sh tools/time-entry.sh` |
| Finish gate, required before calling work done | `sh tools/check.sh` |

`blood` lives in `~/.blood/bin`. There is no formatter yet; match the surrounding code.

## Read before changing

| Touching | Read |
|---|---|
| Evaluation, processes, sessions | `docs/architecture.md`, `docs/decisions/` |
| Databases, credentials, anything that runs in production | `docs/safety.md` |
| A confusing compiler error | `docs/blood-notes.md`, then `blood guide traps` |

## Rules

- Never link a database driver into the code compiled for each entry. It turns a 0.2 s entry into a 9 s one (ADR 0001).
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
