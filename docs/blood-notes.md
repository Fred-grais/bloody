# Blood notes

Surprises met in this project that the official guide doesn't make obvious. Checked on 0.0.25.

- **List literals need a type.** `let xs = [1, 2, 3]` is refused with `untyped_literal`. Write `[1u64, 2, 3]` or annotate the binding. Console users will hit this constantly, so step 1 should consider a friendlier message.
- **`sql.ReadOnly` doesn't make a connection read-only.** See `safety.md`.
- **`blood pkg add` changes nothing at first** for packages that need host access. It prints `Dep` and `Grant` lines to paste into `package.blood`; then run `blood pkg lock`. When several packages are added, keep one `Grant` per target package.
- **`blood check --json` reports diagnostics as preformatted strings**, not as structured fields. Mapping an error back to what the user typed means parsing `file:line:column`.
- **Hot loading needs a matching pair.** Build the host with `--export-rt` and images with `--emit dylib --state-type TYPE`, using the same Blood version. We called `dlopen` through a small C shim. `--export-rt` isn't listed in `blood build -h`.
- **`std.hot.box_take` traps on a type mismatch.** `try_box_take` returns `.None` instead.
- **A `linear` struct can't be captured by `fork`**, even read-only. Keep the pieces a task needs in separate locals.
- **A layer's `let` can't share a name with one of its operations.** The error is `duplicate member`.
- **Only a function named `main`, a `test` or an `@export` function may provide `std.sys.Host`**, whatever `blood build ENTRY` is given.
- **A checkout can't contain symbolic links** to manifests. Copy instead.
- **`catch { e => ... }` can only print `e` when one error type is possible.** With several, give the others their own arms first: structs match with `Name { .. }`, enums need a variant.
- **A layer's `let` can't call a failing service operation directly** (`unsupported construct: layer_step`). Calling a function that does the same works.
- **A `bundle` can only list layers without arguments.**
- **Two builds of the same source cancel each other**: the older one stops with `source was superseded by a newer owner`. Build once and share the binary.
- **`--emit dylib` leaves out the package's `c_sources`**, so loading it fails with an undefined symbol.
- **An exported function needs its symbol in the manifest** (`ffi: Ffi { symbols: [...] }`), and can't fail.
- **`sql.sqlite` has no `PRAGMA query_only`**, and its read-only transactions accept writes.
- **`sql.pg` reports a write refused by a read-only transaction as `Error.Transaction`.**
- **`std.sys.Tty` drops unread input** whenever it changes the mode, so typing ahead is lost. `console/keyboard.blood` calls libc instead.
- **`sql.Db` isn't `shareable`**, so a forked task can't use it. Give the task its own connection.

## Upgrading the toolchain

Change `toolchain` in `package.blood`, run `sh tools/setup.sh`, follow `blood guide upgrading`, then `blood pkg update` once we have dependencies. Re-measure the numbers in `architecture.md` and correct this file.
