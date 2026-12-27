# Roadmap

The goal is a console for the whole application, like `rails console`. The database is one service among others.

Each step should be usable or should settle a question. Tick items as they land.

- [x] Scaffold: package, setup and check scripts, docs
- [x] **2. Prove the database bridge.** Rows, errors, transactions, savepoints and batches cross between processes, and a changed entry takes about 0.3 s. The code is in `bridge/`; try it with `sh tools/time-entry.sh`. PostgreSQL is untested and comes with step 5.
- [x] **1. Generic prompt.** `bloody console` calls any public function of a project and prints the value, the failure or the compiler's error. Edits apply to the next line. Nothing in it is about databases.
- [x] **3. The project's environment.** `console.toml` lists the services the console provides, per environment; `--env NAME` picks one. The sample shop's own service and a SQLite database both work. Lines that use no service, or only a light one, take 0.15 to 0.7 s. Lines that use SQLite take 1.4 to 2.4 s, more than the 0.5 s we aimed for, and only the bridge would fix that; PostgreSQL and HTTP drivers compile in about 0.5 s, but neither has been used from the console yet.
- [x] **4. Session variables.** `let` lasts until the console closes, and a line that fails or crashes leaves variables as they were. Lines that use C code from the project itself can't use variables.
- [x] **5. PostgreSQL and safety.** A guard process holds the connection. Outside development the database is read-only unless `--write` or `--sandbox` is given. Tested against PostgreSQL 17 without TLS. What is left is under "Not done" in `safety.md`.
- [x] **6. Scripts.** `bloody run FILE --env NAME` runs a file of statements in the same environment. A script can declare functions and types of its own.
- [x] **7. Comfort.** Multi-line entries, line editing, history, and Ctrl-C stopping a line without closing the console.
- [x] **8. Completion**, and Ctrl-R to search the history. What it leaves out is step 13.

- [x] **9. Installing.** `sh tools/install.sh` builds `bloody` and puts it on the `PATH`, to use on any project.
- [ ] **10. A record of what was run** (skipped for now) outside development: time, environment, mode, entry and whether it succeeded. Never results or addresses. To settle first: other secrets typed into an entry would be recorded too.
- [x] **11. Safer sessions.** An idle sandbox is undone after 15 minutes, since it holds locks. Killing `bloody` stops what it was running, with the exceptions under "Not done" in `safety.md`.
- [x] **12. Checks on GitHub.** `.github/workflows/check.yml` runs `tools/check.sh` on every push, on x86-64 and arm64, with PostgreSQL and TLS. About 5 minutes per run.
- [x] **13. The rest of completion:** `a.b.`, `list[0].`, names inside `Type { ... }`, and commands. Not completed: the variants of an enum, what an `Option` or another generic type holds, and values in brackets such as `(1 + 2).`

## Open questions

- Can the prompt reach `priv` functions? Entries live in their own namespace, so not today.
- Should the console work in packages whose `caps` leave out `.Stdio`, as many libraries do? It can't print there today.
- Does the console need to run on production hosts, or is a developer machine with a tunnel enough?
