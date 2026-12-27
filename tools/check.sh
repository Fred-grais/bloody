#!/bin/sh
# The finish gate: everything must pass before a change is done.
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
blood check
blood lint
blood build bloody.main -o "$out/bloody"
"$out/bloody" --version
export BLOODY="$out/bloody"
# Independent, so they run side by side. Output is kept apart and shown in order.
blood test > "$out/unit" 2>&1 & unit=$!
sh tools/test-console.sh > "$out/console" 2>&1 & console=$!
sh tools/test-services.sh > "$out/services" 2>&1 & services=$!
sh tools/test-variables.sh > "$out/variables" 2>&1 & variables=$!
failed=0
wait "$unit" || failed=1
wait "$console" || failed=1
wait "$services" || failed=1
wait "$variables" || failed=1
cat "$out/unit" "$out/console" "$out/services" "$out/variables"
[ "$failed" = 0 ]
