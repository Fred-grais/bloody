# Roadmap

The goal is a console for the whole application, like `rails console`. The database is one service among others.

Each step should be usable or should settle a question. Tick items as they land.

- [x] Scaffold: package, setup and check scripts, docs
- [x] **2. Prove the database bridge.** Rows, errors, transactions, savepoints and batches cross between processes, and a changed entry takes about 0.3 s. The code is in `bridge/`; try it with `sh tools/time-entry.sh`. PostgreSQL is untested and comes with step 5.
- [x] **1. Generic prompt.** `bloody console` calls any public function of a project and prints the value, the failure or the compiler's error. Edits apply to the next line. Nothing in it is about databases.
- [ ] **3. The project's environment.** The project declares once which services the console provides (config, cache, HTTP clients, its own services, the database), with variants for development and production. Until then, a function that needs a project service can't be called from the prompt. Done when a sample project's own service and `sql.Db` both work, and a line still takes under 0.5 s. Find out early whether HTTP and TLS clients slow every line as SQLite did; if so, the bridge needs a general form.
- [ ] **4. Session variables.** `let` survives to the next entry through `std.hot`. Done when a trap loses the variables but not the console.
- [ ] **5. PostgreSQL and safety.** Everything in `safety.md`, tested against a disposable server. No production use before this lands.
- [ ] **6. Scripts.** Run a file in the same environment: `bloody run FILE --env NAME`.
- [ ] **7. Comfort.** Multi-line input, line editing, history, completion, and Ctrl-C stopping a line without closing the console. Look at the `tui` and `terminal` packages first.

## Open questions

- Can the prompt reach `priv` functions? Entries live in their own namespace, so not today.
- Should the console work in packages whose `caps` leave out `.Stdio`, as many libraries do? It can't print there today.
- How does a project tell the console which services to provide and which environments exist?
- Does the console need to run on production hosts, or is a developer machine with a tunnel enough?
