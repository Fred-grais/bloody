#!/bin/sh
# Variables in a real console: what keeps them, what changes them and what must not.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r examples/shop "$work/shop"
# See test-services.sh.
bloody=${BLOODY:-"$work/bloody"}
[ -n "${BLOODY:-}" ] || blood build --dev bloody.main -o "$bloody" > /dev/null
export XDG_CACHE_HOME="$work/cache"
export BLOOD_CACHE_DIR="${BLOOD_CACHE_DIR:-$HOME/.cache/blood}"

"$bloody" console "$work/shop" > "$work/got" 2>&1 <<'IN'
let n = total(pen(), 2)
n + 1
let items: Vec<Item> = [pen()]
items.push(Item { name: "cap", cents: n })
items
items[0].cents = 9
let first = items[0]
first.cents = 1
items[0].cents + first.cents
{ items.push(pen()); total(items[0], std.u64.MAX) }
items.len()
{ items.push(pen()); reserve(9)? }
{ items.push(pen()); order(0)? }
let c = checkout(7)
let c = checkout(9)? + n
let c = checkout(0)
let c = checkout(1)? + n
items.len()
let n = n + 1
n
let left = reserve(1)
let bad = reserve(9)
bad
let r = receipt()
r.total
let mail = welcome("ada")
let both = "${welcome("bob")} ${checkout(1)?}"
mail.len()
let e = []
let (a, b) = (1, 2)
log_visit("visits.txt") + n
vars
IN
sed '/^backtrace:/d; /^  #/d' "$work/got" > "$work/clean"
diff -u tools/test-variables.expected "$work/clean"
[ "$(cat "$work/shop/visits.txt")" = "visit" ] || { echo "test-variables: a line didn't run exactly once" >&2; exit 1; }

# A value whose type has changed is refused, not misread. Others survive the edit.
rm "$work/got"
{ echo 'let p = pen()'; echo 'let k = 7u64'; echo 'p.cents'; sh tools/wait-for.sh '^=> 250' "$work/got"
  sed -i.bak 's/pub name: str,/pub name: str,\n    pub weight: u64,/; s/name: "pen"/name: "pen", weight: 3/' "$work/shop/main.blood"
  echo 'p.cents'; echo 'k + 1'; echo 'let p = pen()'; echo 'p.weight'; } |
  "$bloody" console "$work/shop" > "$work/got" 2>&1
cat > "$work/want" <<'OUT'
=> Item { name: pen, cents: 250 }
=> 7
=> 250
error: `p` was made before its type changed. Set it again
=> 8
=> Item { name: pen, weight: 3, cents: 250 }
=> 3
OUT
diff -u "$work/want" "$work/got"

# Nothing outlives the console.
sleep 0.3
if pgrep -f "$work/cache" > /dev/null; then echo "test-variables: a keeper was left running" >&2; exit 1; fi
if find "$work/cache" -name '*.so' | grep -q .; then echo "test-variables: images were left behind" >&2; exit 1; fi
echo "ok: variables session"
