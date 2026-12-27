#!/bin/sh
# Run scripts on a copy of examples/shop and compare what they print and their exit status.
# test-postgres.sh covers scripts that use a database, and test-terminal.sh stopping one.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r examples/shop "$work/shop"
expected=$PWD/tools/test-scripts.expected
# See test-console.sh.
bloody=${BLOODY:-"$work/bloody"}
[ -n "${BLOODY:-}" ] || blood build --dev bloody.main -o "$bloody" > /dev/null
export XDG_CACHE_HOME="$work/cache"
export BLOOD_CACHE_DIR="${BLOOD_CACHE_DIR:-$HOME/.cache/blood}"
cd "$work"

# Run the script on our input, with the given arguments after the project.
script() {
  name=$1; shift
  echo "# $name"
  cat > "$name"
  status=0
  "$bloody" run "$name" shop "$@" < input || status=$?
  echo "status $status"
}
echo 'some data' > input
{
  script whole.bloody -- one 'two three' <<'IN'
#!/usr/bin/env -S bloody run
// A comment with a "quote and total( in it.
let total = total(pen(), 2)
std.sys.Stdio.write_out("the total(s): $total, ${reserve(1)}\n")?
for a in std.os.args() { std.sys.Stdio.write_out("argument $a\n")? }
let text = """
"pen" is a ${pen().name}
"""
std.sys.Stdio.write_out(text)?
std.sys.Stdio.write_out("${welcome("ada")}\n")?
std.sys.Stdio.write_out("read ${std.sys.Stdio.read_all_bytes(100)?.len()} bytes\n")?
IN
  script environment.bloody --env production <<'IN'
std.sys.Stdio.write_out("${welcome("ada")}\n")?
IN
  script fails.bloody <<'IN'
let _ = log_visit("visits.txt")
let _ = checkout(7)
let _ = log_visit("visits.txt")
IN
  script status.bloody <<'IN'
if pen().cents == 250 { return 7 }
IN
  script broken.bloody <<'IN'
let _ = log_visit("visits.txt")

let b = totl(pen(), 1)
IN
  script crash.bloody <<'IN'
let prices: Vec<u64> = []
std.sys.Stdio.write_out("${prices[pen().cents]}")?
IN
  script empty.bloody < /dev/null
  cp status.bloody shop/inside.blood
  "$bloody" run shop/inside.blood shop || echo "status $?"
  rm shop/inside.blood
  "$bloody" run missing.bloody shop || echo "status $?"
} > got 2>&1
sed '/^backtrace:/d; /^  #[0-9]/d' got > clean
diff -u "$expected" clean
[ "$(cat shop/visits.txt)" = visit ] || { echo "test-scripts: a script ran in part, or twice" >&2; exit 1; }
echo "ok: scripts"
