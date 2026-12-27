#!/bin/sh
# Install into a folder of our own, then use the command from inside a project, the way people do.
set -eu
cd "$(dirname "$0")/.."
repo=$PWD
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail() { echo "FAILED install: $*" >&2; exit 1; }
has() { case $1 in *"$2"*) ;; *) fail "expected '$2' in: $1" ;; esac; }
cp -r examples/shop examples/notes "$work/"
export XDG_CACHE_HOME="$work/cache" XDG_STATE_HOME="$work/state"
export BLOOD_CACHE_DIR="${BLOOD_CACHE_DIR:-$HOME/.cache/blood}"

# A relative folder with a space, from somewhere else than the repository.
cd "$work"
said=$(BLOODY_BIN="my bin" sh "$repo/tools/install.sh")
has "$said" "installed bloody "
has "$said" "export PATH=\"$work/my bin:"
export PATH="$work/my bin:$PATH"

cd "$work/shop"
has "$(echo 'total(pen(), 2)' | bloody console 2>&1)" "=> 500"
# With its shebang, a script is a command too. It starts in the current project.
printf '#!/usr/bin/env -S bloody run\nstd.sys.Stdio.write_out("${total(pen(), 3)}")?\n' > "$work/three"
chmod +x "$work/three"
has "$("$work/three" 2>&1)" "750"

# The guard is started from the installed file.
cd "$work/notes"
: > "$work/notes.db"
printf '\n[guarded]\ndatabase = "NOTES"\n' >> console.toml
has "$(echo 'sql"SELECT 6 * 7".scalar<i64>()?' | NOTES="sqlite:$work/notes.db" bloody console --env guarded 2>&1)" "=> 42"

# Upgrading replaces it, and leaves nothing behind.
said=$(BLOODY_BIN="$work/my bin" sh "$repo/tools/install.sh")
case $said in *PATH*) fail "no PATH advice needed: $said" ;; esac
[ "$(ls -A "$work/my bin")" = bloody ] || fail "left behind: $(ls -A "$work/my bin")"

# Another program with our name stays.
mkdir "$work/taken"
printf '#!/bin/sh\necho other\n' > "$work/taken/bloody"
chmod +x "$work/taken/bloody"
! BLOODY_BIN="$work/taken" sh "$repo/tools/install.sh" 2> "$work/refusal" || fail "replaced another program"
has "$(cat "$work/refusal")" "doesn't look like this program"
has "$("$work/taken/bloody")" other
echo "ok: install"
