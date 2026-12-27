# Roadmap

The goal is a console for the whole application, like `rails console`. The database is one service among others.

Each step should be usable or should settle a question. Tick items as they land.

- [x] Scaffold: package, setup and check scripts, docs
- [x] **2. Prove the database bridge.** Rows, errors, transactions, savepoints and batches cross between processes, and a changed entry takes about 0.3 s. The code is in `bridge/`; try it with `sh tools/time-entry.sh`. PostgreSQL is untested and comes with step 5.
- [x] **1. Generic prompt.** `bloody console` calls any public function of a project and prints the value, the failure or the compiler's error. Edits apply to the next line. Nothing in it is about databases.
- [x] **3. The project's environment.** `console.toml` lists the services the console provides, per environment; `--env NAME` picks one. The sample shop's own service and a SQLite database both work. SQLite lines take 1.8 to 3.6 s, far more than the 0.5 s we aimed for, because each revision of a line is another compile. Fewer revisions would help, for example by declaring the services' failure types up front; PostgreSQL and HTTP drivers compile in about 0.5 s, but neither has been used from the console yet.
- [ ] **4. Session variables.** `let` survives to the next entry through `std.hot`. Done when a trap loses the variables but not the console.
- [ ] **5. PostgreSQL and safety.** Everything in `safety.md`, tested against a disposable server. No production use before this lands.
- [ ] **6. Scripts.** Run a file in the same environment: `bloody run FILE --env NAME`.
- [ ] **7. Comfort.** Multi-line input, line editing, history, completion, and Ctrl-C stopping a line without closing the console. Look at the `tui` and `terminal` packages first.

## Open questions

- Can the prompt reach `priv` functions? Entries live in their own namespace, so not today.
- Should the console work in packages whose `caps` leave out `.Stdio`, as many libraries do? It can't print there today.
- Does the console need to run on production hosts, or is a developer machine with a tunnel enough?
