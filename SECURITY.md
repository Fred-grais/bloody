# Security

## Report a problem

Please report it privately, not in a public issue: open the [Security tab](https://github.com/Fred-grais/bloody/security), then choose **Report a vulnerability**. If you don't see that button, open an issue that only asks for a private contact, without details.

Say which commit you use, what you did and what happened. Never include a real database address or password.

This is an early project looked after by one person, so there is no promised response time. Fixes go to `main`, the only supported version.

## What counts

The console runs code you type, with your own rights, so a line that reads a file or starts a program is expected. These are problems:

- a write reaches a database in read-only mode, or survives a sandbox
- a database address or password appears in output, an error message or the history file
- a line runs more than once
- another user of the machine can read or take over a session
- opening a console on a project does something harmful before you type anything

[docs/safety.md](docs/safety.md) lists what is enforced, and the limits already known.

## Known risk

Blood is pre-alpha, and its cryptography and TLS are unaudited. The PostgreSQL client relies on them. Report problems in Blood itself to [its own project](https://github.com/anomalyco/blood).
