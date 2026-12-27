# bloody

An interactive console for [Blood](https://blood-lang.org) projects, in the spirit of `rails console`. The goal is to type Blood code and run it with your whole application in reach, while developing or when debugging production.

```text
$ cd examples/shop
$ bloody console
shop (development)> total(pen(), 2)
=> 500
shop (development)> reserve(9)
failed: OutOfStock { wanted: 9 }
shop (development)> welcome("ada")
=> not sent to ada: Welcome!
shop (development)> let item = pen()
=> Item { name: pen, cents: 250 }
shop (development)> item.cents = 300
=> ()
shop (development)> total(item, 2)
=> 600
```

## Install

On Linux with glibc, or macOS 15+ on Apple Silicon (untested):

```sh
git clone https://github.com/Fred-grais/bloody.git
cd bloody
sh tools/setup.sh     # Blood 0.0.25 and Clang, if they are missing; uses sudo apt-get for Clang
sh tools/install.sh   # builds bloody into ~/.local/bin, or into $BLOODY_BIN
```

It says so if a folder is missing from your `PATH`. Then, in any folder of a Blood project:

```sh
bloody console
```

- Lines are compiled as you type them, so `bloody` needs `blood`, Clang and the project's source on the same machine.
- The first line of a project takes longer, up to 15 seconds or so if it uses SQLite.
- To upgrade, run `git pull` and then both scripts again. To uninstall, delete `~/.local/bin/bloody`, and `~/.cache/bloody` and `~/.local/state/bloody` for its cache and your history.

## Use

Functions that need services, such as a mailer or a database, get them from a `console.toml` next to `package.blood`:

```toml
[development]
services = ['shop.Mailer.Print']

[production]
services = ['shop.Mailer.From(std.sys.Env.var("MAIL_FROM") ?? "shop@example.com")']
```

For a database, name the environment variable that holds its address (`postgres://...` or `sqlite:PATH`):

```toml
[production]
database = "DATABASE_URL"
```

Lines never see the address. Outside `development` the database is read-only, unless you add `--write`, or `--sandbox` to undo everything at the end, or after 15 minutes without using it (`idle_seconds = 900`).

`bloody console --env production` picks the second list. Each service is written as it would be inside `provide { ... }`.

At the prompt, an entry continues on the next line while a bracket is open, Tab completes names, fields, methods and commands, the arrow keys edit and bring back earlier entries, Ctrl-R searches them, and Ctrl-C stops a line that takes too long. Entries are remembered between sessions, except those that start with a space; `history = false` in an environment turns that off.

### Scripts

`bloody run` runs a file of statements with the same services and the same database rules:

```text
$ cat restock.bloody
let left = reserve(2)?
std.sys.Stdio.write_out("$left left\n")?
$ bloody run restock.bloody examples/shop --env production
1 left
```

- The whole file is compiled first, so a mistake on the last line means that nothing runs.
- It runs in the project's folder, reads your input, and gets what follows `--` as `std.os.args()`.
- It exits with 0, with 1 if it failed, or with N after `return N`.
- A failure halfway doesn't undo what came before. Group changes with `sql.tx`, and try them with `--sandbox` first.
- Without a terminal, `--write` needs `--confirm production`.
- It can declare functions, types and constants, anywhere outside brackets. As in any Blood code, a function says what it `needs` and `fails` with; only the statements do without.
- Inside the project, don't call it `.blood`: Blood would compile it as part of the project.

**Status:** early. You can call any public function of a project and see the result, and edits apply to the next line. Blood's own cryptography is unaudited, so think twice before using it on production ([safety](docs/safety.md)); see the [roadmap](docs/roadmap.md).

## Work on bloody itself

The dev container sets itself up. Elsewhere, after `sh tools/setup.sh`:

```sh
blood run -- console examples/shop   # try a change without installing it
sh tools/check.sh                    # all the tests
```

## Docs

- [Architecture](docs/architecture.md): how a compiled language gets a console
- [Safety](docs/safety.md): rules for connecting to real databases
- [Roadmap](docs/roadmap.md): what to build, in order
- [Decisions](docs/decisions/): why things are the way they are
- [Blood notes](docs/blood-notes.md): language surprises found along the way
- [AGENTS.md](AGENTS.md): instructions for coding agents

Blood is pre-alpha, and its authors say not to use its cryptography and TLS in production. Read [Safety](docs/safety.md) before connecting to a database you care about.

## License

[MIT + NO ANTHROPIC (MITNA-1.0)](LICENSE), © 2026 Grais Frédéric: MIT-style terms for everyone except Anthropic, PBC and its affiliates. Using Claude or Claude Code on this project for your own purposes is allowed. Because it excludes a company, it isn't an open source license by the OSI's definition.
