#!/bin/sh
# Drive a real console on a copy of examples/shop and compare what it prints.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r examples/shop "$work/shop"
blood build --dev bloody.main -o "$work/bloody" > /dev/null

export XDG_CACHE_HOME="$work/cache"
# The compiler's own cache stays where it was, so runs after the first are fast.
export BLOOD_PKG_CACHE="${BLOOD_PKG_CACHE:-$HOME/.cache/blood/v1/pkgs}"

"$work/bloody" console "$work/shop" > "$work/got" 2>&1 <<'IN'
shop.total(shop.pen(), 2)
total(pen(), 3)
pen()
Item { name: "cap", cents: 1 }
"${pen().name}s"
1 + 2
[1.5, 2.5]
if total(pen(), 1) > 200 { "dear" } else { "cheap" }
reserve(1)
reserve(9)
reserve(1)? + 1
order(9)
receipt()
log_visit("visits.txt")
log_visit("visits.txt")
total(pen(), "x")
totl(pen(), 1)
total(pen(), reserve(1))
total(pen(), reserve(1) + reserve(2)) + 1
order(3) + 25
total(pen(), 1
total(pen(), std.u64.MAX)
let x = 1
exit
1 + 1
IN

sed '/^backtrace:/d; /^  #/d' "$work/got" > "$work/clean"
diff -u tools/test-console.expected "$work/clean"
[ "$(cat "$work/shop/visits.txt")" = "visit
visit" ] || { echo "test-console: an entry didn't run exactly once" >&2; exit 1; }
[ "$(ls -A "$work/shop" | tr '\n' ' ')" = "main.blood package.blood visits.txt " ] || { echo "test-console: the project folder was changed" >&2; exit 1; }

# An edit made while the console is open applies to the next line.
{ echo 'pen()'; sleep 2; sed -i.bak 's/"pen"/"quill"/' "$work/shop/main.blood"; rm "$work/shop/main.blood.bak"; echo 'pen()'; } |
  "$work/bloody" console "$work/shop" > "$work/edit" 2>&1
grep -q 'quill' "$work/edit" || { echo "test-console: an edit was not picked up" >&2; cat "$work/edit" >&2; exit 1; }
echo "ok: console session"
