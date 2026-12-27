#!/bin/sh
# Type into a console through a pseudo-terminal: editing, history, several lines, and Ctrl-C.
# test-postgres.sh covers Ctrl-C during a query. Needs Python 3, and says so when it is missing.
set -eu
cd "$(dirname "$0")/.."
if ! command -v python3 > /dev/null; then echo "SKIPPED: terminal tests, because there is no python3"; exit 0; fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r examples/shop "$work/shop"
# See test-console.sh.
export BLOODY="${BLOODY:-"$work/bloody"}"
[ -x "$BLOODY" ] || blood build --dev bloody.main -o "$BLOODY" > /dev/null
export XDG_CACHE_HOME="$work/cache" XDG_STATE_HOME="$work/state"
export BLOOD_CACHE_DIR="${BLOOD_CACHE_DIR:-$HOME/.cache/blood}"

cp -r "$work/shop" "$work/edited"
XDG_STATE_HOME="$work/state3" python3 tools/test-terminal.py completing "$work/edited" > "$work/completing" 2>&1 & completing=$!
# Looks for programs left running from its cache.
XDG_CACHE_HOME="$work/cache4" python3 tools/test-terminal.py killing "$work/shop" > "$work/killing" 2>&1 & killing=$!
python3 tools/test-terminal.py script "$work/shop" > "$work/script" 2>&1 & script=$!
python3 tools/test-terminal.py stopping "$work/shop" > "$work/stopping" 2>&1 & stopping=$!
failed=0
XDG_STATE_HOME="$work/state2" python3 tools/test-terminal.py editing "$work/shop" || failed=1
wait "$stopping" || failed=1
wait "$script" || failed=1
wait "$killing" || failed=1
wait "$completing" || failed=1
cat "$work/stopping" "$work/script" "$work/killing" "$work/completing"
[ "$failed" = 0 ]
