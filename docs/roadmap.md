# Roadmap

Each step should be usable or should settle a question. Tick items as they land.

- [x] Scaffold: package, setup and check scripts, docs
- [ ] **1. Stateless console.** Read a line, compile it with the project's modules in scope, print the value or the compiler's error. Done when public functions of a sample project can be called from the prompt.
- [ ] **2. Prove the database bridge.** An entry calls `sql"...".query_as<T>()` and the console process runs it on `sql.sqlite.Memory`. Done when a row, an error and a transaction all cross correctly, and a changed entry still takes under 0.5 s. This is the riskiest assumption, so do it before polishing step 1.
- [ ] **3. Session variables.** `let` survives to the next entry through `std.hot`. Done when a trap loses the variables but not the console.
- [ ] **4. PostgreSQL and safety.** Everything in `safety.md`, tested against a disposable server. No production use before this lands.
- [ ] **5. Scripts.** Run a file in the same environment: `bloody run FILE --env NAME`.
- [ ] **6. Comfort.** Multi-line input, line editing, history, `reload`, completion. Look at the `tui` and `terminal` packages first.

## Open questions

- How does a project tell the console which services to provide and which environments exist?
- Does the console need to run on production hosts, or is a developer machine with a tunnel enough?
