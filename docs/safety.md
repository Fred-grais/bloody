# Safety

The console runs arbitrary code against real databases, so mistakes are expensive. The protections below cover databases named by `database` in `console.toml`. Nothing protects other services: a mailer listed under `[production]` sends real mail, in every mode.

## Blood itself is a risk

Blood is pre-alpha. Its authors say its cryptography and TLS are unaudited and must not be used in production, and that the ownership checker has known gaps. The PostgreSQL client uses that cryptography for SCRAM password authentication even without TLS, and for TLS itself.

Until that changes, treat production use as a risk the operator accepts knowingly. Prefer a tunnel made by an audited tool, such as SSH, with the console connecting to the local end.

## What is enforced

`tools/test-postgres.sh` checks each of these against a real server, except where noted.

1. **Read-only by default** in every environment but `development`. `--write` allows changes, after the user types the environment's name. A script without a terminal needs `--confirm NAME` instead.
2. **Two barriers against writes.** The guard refuses anything `sql` marks as a write, and runs every other statement in its own read-only transaction, which it always rolls back. PostgreSQL also gets `default_transaction_read_only=on`. SQLite can't refuse a write disguised as a query, so there it runs and is undone.
3. **`--sandbox`** keeps the whole session in one transaction that is never committed. It can't undo sequence increments or anything outside the database. It starts with the first line that connects to the database, and holds locks from its first change. After 15 minutes without a line, or `idle_seconds` (0 for never), it is undone, and the next line that uses the database is refused with an explanation, because it may count on the changes. PostgreSQL also enforces this itself 30 s later, in case the computer sleeps or loses its network. That limit counts from the last statement, so it also ends a sandbox whose line or script computes that long without using the database.
4. **The prompt shows the environment and the mode**, with `WRITE` in capitals outside development (unit test).
5. **Limits.** A statement may take 30 s, or `timeout_seconds` (PostgreSQL only). A printed result is cut at 20,000 bytes.
6. **Never replayed.** A line runs once, and nothing re-runs earlier lines.
7. **Credentials stay in the guard.** `console.toml` holds only the name of an environment variable, and an address there is refused without being repeated. Lines run without that variable. Error messages leave out why a connection failed, because the reason could quote the address.

8. **Stopping.** Ctrl-C ends the line's process, and the guard cancels its query on the server. A write may already have been committed by then, and the console says so. A SQLite query can't be cancelled: it runs to its end, and the next line waits.
9. **History** is a file per project under `~/.local/state/bloody/history`, readable only by its owner. It holds what was typed, never results. Entries that start with a space or contain an address with a password aren't saved, but **other secrets aren't recognised**. `history = false` turns it off for an environment.

10. **TLS** always checks the server's certificate and name, whatever `sslmode` says, unless it is `disable`. Blood accepts only authorities in the system's store, so a server with a self-signed certificate, or one from a provider's private authority, is refused until that authority is installed there. `prefer`, the default, still falls back to no encryption when the server offers none: use `verify-full`.

A project shouldn't rely on this alone. **Use a database role that can't write**: a function that runs with its owner's rights, or a server-side effect such as `pg_terminate_backend`, isn't stopped by a read-only transaction.

## Not done

- Killing `bloody` with SIGKILL, or with SIGHUP sent to it alone, leaves a script or a line without variables running, though without its database: the guard ends with `bloody`. SIGTERM, Ctrl-C and closing the terminal stop both.
- There is no record of what was run.

## What this doesn't protect against

A line is native code with the user's own privileges. It can read files, open sockets and start processes, and could find the address by looking at the guard process. The console guards against accidents, not against a hostile person at the keyboard.
