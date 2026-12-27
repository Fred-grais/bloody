#!/bin/sh
# The finish gate: everything must pass before a change is done.
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
blood check
blood lint
blood test
blood build bloody.main -o "$out/bloody"
"$out/bloody" --version
