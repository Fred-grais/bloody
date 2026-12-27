# 0003: Variables live in a process that forks for each line

- Status: accepted
- Date: 2026-12-27
- Measured on: Blood 0.0.25, Linux arm64

## Context

Each line is a separate program, so a variable has to outlive the program that made it. Blood can keep a value alive between separately compiled images (`std.hot`), but only inside one process, and a trap in any line would end that process and lose every variable.

## Decision

A small process, the keeper, holds the values. For each line that makes or uses a variable it forks:

- The child loads the line as a `dylib` and runs it. If it succeeds, the child becomes the keeper and its parent exits.
- If it fails, traps or exits, the child is gone and the parent carries on.

Lines that touch no variable still run as ordinary programs, without the keeper.

The keeper is a separate program, written out and compiled by the console, rather than part of `bloody`. A `dylib` can only be loaded by a host built with the same version of Blood, and the project may pin another version than ours.

## Consequences

- A line that fails or crashes changes no variable, even if it had already modified one. This differs from Ruby, where such changes stay.
- Changing a type in the project makes its variables unusable instead of misread: `std.hot` checks the type's name and layout.
- The type of a new variable is learned by compiling the line once with a wrong type and reading the compiler's complaint.
- Every kept line stays loaded, so memory grows slowly over a session.
- Blood leaves a package's own C sources out of a `dylib`, so a line that uses variables can't call them. It fails to load, and doesn't run.
- It relies on `fork`, so there is no Windows support.
