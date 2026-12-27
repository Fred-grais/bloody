#!/bin/sh
# The finish gate: everything must pass before a change is done.
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
blood check
blood lint
sh tools/embed-bridge.sh --check
blood build bloody.main -o "$out/bloody"
"$out/bloody" --version
export BLOODY="$out/bloody"
# Independent, so they run side by side. Output is kept apart and shown in order.
blood test > "$out/unit" 2>&1 & unit=$!
sh tools/test-console.sh > "$out/console" 2>&1 & console=$!
sh tools/test-services.sh > "$out/services" 2>&1 & services=$!
sh tools/test-variables.sh > "$out/variables" 2>&1 & variables=$!
sh tools/test-postgres.sh > "$out/postgres" 2>&1 & postgres=$!
sh tools/test-scripts.sh > "$out/scripts" 2>&1 & scripts=$!
sh tools/test-install.sh > "$out/install" 2>&1 & install=$!
sh tools/test-terminal.sh > "$out/terminal" 2>&1 & terminal=$!
failed=
wait "$unit" || failed="$failed unit"
wait "$console" || failed="$failed console"
wait "$services" || failed="$failed services"
wait "$variables" || failed="$failed variables"
wait "$postgres" || failed="$failed postgres"
wait "$scripts" || failed="$failed scripts"
wait "$install" || failed="$failed install"
wait "$terminal" || failed="$failed terminal"
# `bloody` is a program, so it is left out.
rm "$out/bloody"
cat "$out/unit" "$out/console" "$out/services" "$out/variables" "$out/postgres" "$out/terminal" "$out/scripts" "$out/install"
# For GitHub, where everything a test could need is installed.
if [ -n "${BLOODY_NO_SKIPS:-}" ] && grep -q "^SKIPPED" "$out"/*; then failed="$failed skipped-tests"; fi
[ -z "$failed" ] || { echo "FAILED:$failed" >&2; exit 1; }
