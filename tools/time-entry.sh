#!/bin/sh
# Time compiling and running a changed entry that uses the database through the bridge.
# Works on a copy, so the source tree is left alone. Fails if the slowest run takes 0.5 s or more.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
host=
trap '[ -z "$host" ] || kill "$host" 2>/dev/null || true; rm -rf "$work"' EXIT
cp -r package.blood package.lock main.blood bridge console guard examples "$work/"
cd "$work"

blood build --dev bloody.examples.bridge.host.main -o ./host
./host "$work/db.sock" > host.log &
host=$!
tries=0
until grep -q ready host.log; do
  tries=$((tries + 1))
  [ "$tries" -lt 100 ] || { echo "time-entry: host did not start" >&2; exit 1; }
  sleep 0.1
done

entry=examples/bridge/entry.blood
blood run --dev bloody.examples.bridge.entry.main -- "$work/db.sock"
slowest=0
for i in 1 2 3 4 5; do
  sed "s/change [0-9]*/change $i/" "$entry" > next && mv next "$entry"
  start=$(date +%s%N)
  blood run --dev bloody.examples.bridge.entry.main -- "$work/db.sock"
  ms=$((($(date +%s%N) - start) / 1000000))
  echo "   $ms ms"
  [ "$ms" -le "$slowest" ] || slowest=$ms
done
echo "slowest changed entry: $slowest ms"
[ "$slowest" -lt 500 ]
