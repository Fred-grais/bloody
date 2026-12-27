#!/bin/sh
# A console on a project whose functions need a database, using a disposable SQLite file.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/notes"
cp examples/notes/*.blood examples/notes/*.lock examples/notes/console.toml "$work/notes"
# tools/check.sh passes a binary it has built: Blood cancels a build when a second one of the same
# source starts.
bloody=${BLOODY:-"$work/bloody"}
[ -n "${BLOODY:-}" ] || blood build --dev bloody.main -o "$bloody" > /dev/null

export XDG_CACHE_HOME="$work/cache"
# Keep the compiler's own cache: compiling SQLite from nothing takes over 10 s.
export BLOOD_CACHE_DIR="${BLOOD_CACHE_DIR:-$HOME/.cache/blood}"
"$bloody" console "$work/notes" > "$work/got" 2>&1 <<'IN'
setup()
add("milk")
add("eggs")
count()
sql"SELECT body FROM notes WHERE id = 1".scalar<str>()
IN
cat > "$work/want" <<'OUT'
=> ()
=> 1
=> 1
=> 2
=> milk
OUT
diff -u "$work/want" "$work/got"

if find "$work/cache" -name '*.db' | grep -q .; then echo "test-services: the database was copied" >&2; exit 1; fi

# The same database through the guard: read-only, then in a sandbox.
printf 'count()\nadd("no")\n' | DATABASE_URL=sqlite:notes.db "$bloody" console "$work/notes" --env production > "$work/got" 2>&1
grep -q '^=> 2$' "$work/got" && grep -q '^refused: ' "$work/got" || { echo "test-services: read-only mode" >&2; cat "$work/got" >&2; exit 1; }
printf 'add("sand")\ncount()\n' | DATABASE_URL=sqlite:notes.db "$bloody" console "$work/notes" --env production --sandbox > "$work/got" 2>&1
grep -q '^=> 3$' "$work/got" || { echo "test-services: sandbox" >&2; cat "$work/got" >&2; exit 1; }
[ "$(echo 'count()' | "$bloody" console "$work/notes" 2>&1)" = "=> 2" ] || { echo "test-services: a change got through" >&2; exit 1; }

# A driver under `services` would get around the guard.
printf "[production]\nservices = ['sql.sqlite.Open(\"notes.db\", .{})']\n" > "$work/notes/console.toml"
if echo 'count()' | "$bloody" console "$work/notes" --env production > "$work/got" 2>&1; then echo "test-services: the guard was bypassed" >&2; exit 1; fi

# A service that can't start is reported, and the line doesn't run.
printf "[development]\nservices = ['sql.sqlite.Open(\"missing/notes.db\", .{})']\n" > "$work/notes/console.toml"
echo 'count()' | "$bloody" console "$work/notes" > "$work/got" 2>&1
grep -q '^failed: ' "$work/got" || { echo "test-services: startup failure not reported" >&2; cat "$work/got" >&2; exit 1; }
# A line that needs no service doesn't start any.
[ "$(echo '1 + 1' | "$bloody" console "$work/notes" 2>&1)" = "=> 2" ] || { echo "test-services: a service was started for nothing" >&2; exit 1; }

# A line never gets the host's service in place of one the environment replaces.
printf "[frozen]\nservices = ['std.sys.Clock.Fixed']\n" >> "$work/notes/console.toml"
printf 'std.sys.Clock.now() == std.sys.Clock.now()\n' | "$bloody" console "$work/notes" --env frozen > "$work/got" 2>&1
[ "$(cat "$work/got")" = "=> true" ] || { echo "test-services: the real clock was used" >&2; cat "$work/got" >&2; exit 1; }
echo "ok: services session"
