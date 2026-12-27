# Safety

The console runs arbitrary code against real databases, so mistakes are expensive. These are requirements for the design. None is implemented yet. `--env production` only picks another list of services from `console.toml`: it has no read-only mode, no confirmation and no audit, and the entry opens the database itself.

## Blood itself is a risk

Blood is pre-alpha. Its authors say its cryptography and TLS are unaudited and must not be used in production, and that the ownership checker has known gaps. The PostgreSQL client uses that cryptography for SCRAM password authentication even without TLS, and for TLS itself.

Until that changes, treat production use as a risk the operator accepts knowingly. Prefer a tunnel made by an audited tool, such as SSH, with the console connecting to the local end.

## Requirements

1. **Read-only by default** for any environment not marked as development. Writing needs an explicit flag.
2. **The database enforces read-only, not us.** `sql.ReadOnly` doesn't inspect SQL, so a write sent through a query call still runs. For PostgreSQL, use a role without write privileges, plus `default_transaction_read_only=on` in the connection's `options`. The setting alone isn't enough because a session can turn it off.
3. **Sandbox mode.** Like `rails console --sandbox`: everything runs in one transaction that is rolled back on exit. Tell the user it can't undo sequence increments, external calls or anything outside the database, and that it holds locks.
4. **The environment is always visible** in the prompt, including whether writes are allowed.
5. **Limits.** Set a statement timeout and cap the number of rows printed.
6. **Never replay.** Recovering from a crash must not re-run earlier entries.
7. **Credentials** come from the environment or a prompt, not from command-line arguments, which other users can see in the process list. Only the console process holds them. They never reach generated source, history or error output.
8. **History can contain personal data.** Create the file readable only by its owner, and make it possible to turn off, particularly for production.

## What this doesn't protect against

An entry is native code with the user's own privileges. It can read files, open sockets and start processes. The console guards against accidents, not against a hostile person at the keyboard.
