# Architecture

Nothing here is built yet. "Measured" facts come from throwaway experiments on Blood 0.0.25, Linux arm64, 10 cores, on 2026-12-27. Everything else is a proposal.

## The problem

Blood is compiled ahead of time and has no `eval`. A console therefore has to compile each entry, run it, and keep variables alive for the next one.

## What we measured

| Experiment | Result |
|---|---|
| Compile and run a changed entry that calls the project's own functions (`blood run --dev`) | about 0.4 s |
| Same, using only the `sql` interface package | about 0.23 s |
| Same, with the SQLite engine (`sql.sqlite`) linked in | about 9.3 s |
| Build a small hot-load image (`blood build --dev --emit dylib`) | about 0.3 s |
| Pass a struct holding a `Vec<str>` from one hot-loaded image to a second, separately built one via `std.hot` | works |
| Same, after changing the struct's fields | trap, process exits 101 |

Two consequences:

1. Entries are fast enough to compile one by one, but only if they don't contain a database driver.
2. State can outlive an entry, but a trap kills the process that holds it.

## Proposed shape

```text
 console                     worker                      entry image
 terminal, history     <-->  loads images, holds   <--   one per entry, built by
 compiles entries            the session's variables     `blood build --emit dylib`
 owns the DB connection
 enforces the safety policy
```

- **Console.** Long-lived. Reads input, wraps it in a generated source file, calls `blood`, shows diagnostics. It is the only process with credentials and a driver.
- **Worker.** Loads each entry image with `dlopen` and keeps variables in `std.hot` handles. If an entry traps, the worker dies and variables are lost, but the console and its connection survive.
- **Entry image.** Contains the user's code and a small layer implementing `sql.Db` that forwards calls to the console. `sql.Db` is an ordinary Blood service, so project functions declared `needs { sql.Db }` should run unchanged.

## Session variables

`let x = ...` must be visible to later entries, so the generated code has to store each variable and re-declare it with its type. A variable must be `std.Storable`: views, closures and slices can't be kept, and the console should say so clearly.

Changing the type of stored state makes `std.hot` trap. Compare the `--state-type` ABI sidecar file before loading, or give each variable its own handle so that adding one doesn't change the others.

## Unproven, in order of risk

1. The forwarding `sql.Db` layer. The interface suggests it works; nobody has built it. Transactions and errors must cross the process boundary correctly.
2. Finding the type of `x` in `let x = expr` so it can be re-declared.
3. Where the generated file lives. An entry inside the project's package can call its public functions (measured). Writing into the user's source tree is intrusive; a separate workspace may avoid it. `priv` items are out of reach either way unless we find another route.
4. Which of the project's own services a console should provide, and how a project declares them.

## Production

Compiling entries needs the Blood toolchain, Clang and the project's source. Most production hosts have none of these, so the first target is to run the console on a developer machine or bastion and reach the database through a tunnel. Running on the production host itself is a later question.
