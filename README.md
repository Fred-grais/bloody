# bloody

An interactive console for [Blood](https://blood-lang.org) projects, in the spirit of `rails console`. The goal is to type Blood code and run it against your own modules and a real database, while developing or when debugging production.

**Status:** early scaffold. The console is not built yet; see the [roadmap](docs/roadmap.md).

This is the kind of session it is meant to support (illustrative):

```text
$ bloody console --env production
production (read-only)> let u = User.find(42)?
production (read-only)> u.email
=> "ada@example.com"
```

## Set up

The dev container does this for you. Elsewhere, on Linux with glibc or macOS 15+ on Apple Silicon:

```sh
sh tools/setup.sh
export PATH="$HOME/.blood/bin:$PATH"
sh tools/check.sh
```

## Docs

- [Architecture](docs/architecture.md): how a compiled language gets a console
- [Safety](docs/safety.md): rules for connecting to real databases
- [Roadmap](docs/roadmap.md): what to build, in order
- [Decisions](docs/decisions/): why things are the way they are
- [Blood notes](docs/blood-notes.md): language surprises found along the way
- [AGENTS.md](AGENTS.md): instructions for coding agents

Blood is pre-alpha, and its authors say not to use its cryptography and TLS in production. Read [Safety](docs/safety.md) before connecting to a database you care about.
