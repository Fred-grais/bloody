#!/bin/sh
# The guard against a real PostgreSQL server, started here and thrown away.
#
# Needs initdb, pg_ctl and psql: on PATH, in /usr/lib/postgresql/*/bin (Debian's `postgresql`
# package), or in the folder named by BLOODY_PG_BIN. Without them it is skipped, and says so.
# The TLS part needs openssl. It can only test a server that is trusted if BLOODY_TEST_CA names a
# folder made by make-test-ca.sh, whose ca.crt this computer trusts.
set -eu
cd "$(dirname "$0")/.."
bin=${BLOODY_PG_BIN:-}
if [ -z "$bin" ] && command -v initdb > /dev/null; then bin=$(dirname "$(command -v initdb)"); fi
if [ -z "$bin" ]; then for d in /usr/lib/postgresql/*/bin; do [ -x "$d/initdb" ] && bin=$d; done; fi
if [ -z "$bin" ]; then echo "SKIPPED: PostgreSQL tests, because there is no initdb. Read-only mode was not tested against a server."; exit 0; fi

command -v blood > /dev/null || { echo "test-postgres: blood is not on the PATH" >&2; exit 1; }
work=$(mktemp -d)
trap '"$bin/pg_ctl" -D "$work/data" -m immediate stop > /dev/null 2>&1 || true; rm -rf "$work"' EXIT
# Without this, a console that ends early would kill us before we clean up.
trap 'exit 1' HUP INT TERM PIPE
password=correct-horse-battery
# Below 32768, where Linux takes ports for outgoing connections.
port=$((20000 + $$ % 12000))
printf %s "$password" > "$work/pw"
"$bin/initdb" -D "$work/data" -U owner --pwfile="$work/pw" -A scram-sha-256 -E UTF8 --locale=C > "$work/initdb.log" 2>&1 || { cat "$work/initdb.log" >&2; exit 1; }
"$bin/pg_ctl" -D "$work/data" -w -l "$work/server.log" -o "-p $port -k $work -c listen_addresses=localhost -c fsync=off" start > /dev/null || { cat "$work/server.log" >&2; exit 1; }
db() { PGPASSWORD=$password "$bin/psql" -h 127.0.0.1 -p "$port" -U owner -d postgres -Atqc "$1"; }

cp -r examples/notes "$work/notes"
rm -f "$work/notes/notes.db"
sed -i.bak 's/caps: \[.Clock, .Fs, .Stdio\]$/caps: [.Clock, .Env, .Fs, .Stdio]/' "$work/notes/package.blood"
rm "$work/notes/package.blood.bak"
cat > "$work/notes/console.toml" <<'TOML'
[development]
database = "DATABASE_URL"

[production]
database = "DATABASE_URL"
timeout_seconds = 1
TOML
db 'CREATE TABLE notes (id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY, body TEXT NOT NULL UNIQUE)'

# See test-services.sh.
bloody=${BLOODY:-"$work/bloody"}
[ -n "${BLOODY:-}" ] || blood build --dev bloody.main -o "$bloody" > /dev/null
export XDG_CACHE_HOME="$work/cache"
export BLOOD_CACHE_DIR="${BLOOD_CACHE_DIR:-$HOME/.cache/blood}"
export DATABASE_URL="postgres://owner:$password@127.0.0.1:$port/postgres?sslmode=disable"
console() { "$bloody" console "$work/notes" "$@"; }
fail() { echo "test-postgres: $1" >&2; exit 1; }
rows() { [ "$(db 'SELECT count(*) FROM notes')" = "$1" ] || fail "$2"; }

{
  echo '# development'
  console <<'IN'
add("milk")
let n = count()
add("eggs") + n
std.sys.Env.var("DATABASE_URL")
IN
  echo '# production, read-only'
  console --env production <<'IN'
count()
add("no")
sql"INSERT INTO notes (body) VALUES ('sneaky') RETURNING id".scalar<i64>()
sql"SELECT set_config('default_transaction_read_only', 'off', false)".scalar<str>()
sql"INSERT INTO notes (body) VALUES ('sneaky') RETURNING id".scalar<i64>()
sql"COMMIT".scalar<i64>()
sql"SELECT 1::bigint FROM pg_sleep(5)".scalar<i64>()
sql"SELECT repeat('x', 30000)".scalar<str>()
count()
IN
} > "$work/got" 2>&1
rows 2 "read-only mode let a write through"
{
  echo '# sandbox'
  console --env production --sandbox <<'IN'
add("sand")
add("sand")
let n = count()
sql"COMMIT".exec()
n + count()
IN
} >> "$work/got" 2>&1
rows 2 "the sandbox kept a change"
{
  echo '# write, not confirmed'
  { echo yes; echo 'add("no")'; } | console --env production --write || true
} >> "$work/got" 2>&1
rows 2 "a write went through without confirmation"
{
  echo '# write, confirmed'
  { echo production; echo 'add("bread")'; } | console --env production --write
} >> "$work/got" 2>&1
rows 3 "a confirmed write was lost"
# Scripts follow the same rules, and can't ask when nobody is there.
printf '%s\n' 'let before = count()' 'add("scripted")' 'std.sys.Stdio.write_out("$before then ${count()}\n")?' > "$work/add.bloody"
run() { status=0; "$bloody" run "$work/add.bloody" "$work/notes" --env production "$@" < /dev/null || status=$?; echo "status $status"; }
{
  echo '# scripts: read-only, sandbox, unconfirmed, confirmed for something else'
  run
  run --sandbox
  run --write
  run --write --confirm staging
} >> "$work/got" 2>&1
rows 3 "a script changed the database without permission"
{
  echo '# script, confirmed'
  run --write --confirm production
} >> "$work/got" 2>&1
rows 4 "a confirmed script changed nothing"
db "DELETE FROM notes WHERE body = 'scripted'"
{
  echo '# wrong password'
  echo 'count()' | DATABASE_URL="postgres://owner:wrong-secret@127.0.0.1:$port/postgres?sslmode=disable" console || true
  echo '# address in the file'
  printf '[development]\ndatabase = "%s"\n' "$DATABASE_URL" > "$work/notes/console.toml"
  echo 'count()' | console || true
} >> "$work/got" 2>&1
sed 's/xxx*/(many x)/' "$work/got" > "$work/clean"
diff -u tools/test-postgres.expected "$work/clean"

# Ctrl-C stops the query on the server too, so the next line needn't wait for the time limit.
if command -v python3 > /dev/null; then
  printf '[slow]\ndatabase = "DATABASE_URL"\ntimeout_seconds = 60\n' > "$work/notes/console.toml"
  BLOODY=$bloody XDG_STATE_HOME="$work/state" python3 tools/test-terminal.py database "$work/notes"
  [ "$(db "SELECT count(*) FROM pg_stat_activity WHERE query LIKE '%pg_sleep(60)%' AND state = 'active' AND pid <> pg_backend_pid()")" = 0 ] || fail "a stopped query is still running"
else
  echo "SKIPPED: Ctrl-C during a query, because there is no python3"
fi

# An idle sandbox lets go of its locks, and one that lost its connection says so. Both start again.
printf '[idle]\ndatabase = "DATABASE_URL"\nidle_seconds = 3\n' > "$work/notes/console.toml"
mkfifo "$work/idle"
console --env idle --sandbox < "$work/idle" > "$work/idled" 2>&1 & idle=$!
exec 4> "$work/idle"
# Send a line, and wait until this many lines of output match.
line() {
  echo "$1" >&4
  sh tools/wait-for.sh "$2" "$work/idled" "$3" || fail "no answer to $1"
}
holding() { db "SELECT count(*) FROM pg_stat_activity WHERE application_name LIKE 'bloody%' AND state LIKE 'idle in transaction%'"; }
[ "$(holding)" = 0 ] || fail "a sandbox holds a transaction before it is used"
line 'add("idle")' '^=> 1' 1
[ "$(holding)" = 1 ] || fail "the sandbox isn't open"
sleep 5
[ "$(holding)" = 0 ] || fail "an idle sandbox kept its transaction"
line 'count()' 'went unused for 3 seconds' 1
line 'count()' '^=> 3' 1
# The server's own limit, for when we can't do it.
line 'sql"SELECT current_setting(${"idle_in_transaction_session_timeout"})".scalar<str>()' '^=> 33s' 1
line 'add("lost")' '^=> 1' 2
db "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE application_name LIKE 'bloody%'" > /dev/null
line 'count()' 'failed: Error.Connection' 1
line 'count()' 'lost its connection' 1
line 'count()' '^=> 3' 2
exec 4>&-
wait "$idle" || fail "the idle console failed"
rows 3 "an idle sandbox kept a change"

# TLS: a server is only used if an authority this computer trusts vouches for its name.
if command -v openssl > /dev/null; then
  # Give the server a certificate for `localhost`, signed by the authority in folder $1.
  certify() {
    printf 'subjectAltName=DNS:localhost\nextendedKeyUsage=serverAuth\nbasicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\n' > "$work/ext"
    (umask 077; openssl req -new -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj /CN=localhost -keyout "$work/data/server.key" -out "$work/csr" 2> /dev/null)
    openssl x509 -req -in "$work/csr" -CA "$1/ca.crt" -CAkey "$1/ca.key" -set_serial "$2" -days 2 -extfile "$work/ext" -out "$work/data/server.crt" 2> /dev/null
    db "ALTER SYSTEM SET ssl = on" && db "SELECT pg_reload_conf()" > /dev/null
    sleep 0.5
    [ "$(db 'SHOW ssl')" = on ] || { cat "$work/server.log" >&2; fail "the server doesn't offer TLS"; }
  }
  # What a line sees through TLS, connecting to host $1 with sslmode $2.
  through_tls() {
    echo 'sql"SELECT version FROM pg_stat_ssl WHERE pid = pg_backend_pid()".scalar<str>()' |
      DATABASE_URL="postgres://owner:$password@$1:$port/postgres?sslmode=$2" "$bloody" console "$work/notes" --env production 2>&1 || true
  }
  printf '[production]\ndatabase = "DATABASE_URL"\n' > "$work/notes/console.toml"
  sh tools/make-test-ca.sh "$work/stranger" "a stranger"
  certify "$work/stranger" 1
  for mode in prefer require verify-full; do
    through_tls localhost "$mode" > "$work/tls"
    grep -q "certificate must come from an authority" "$work/tls" || { cat "$work/tls" >&2; fail "sslmode=$mode accepted a stranger, or didn't explain"; }
  done
  grep -q 'unknown ca' "$work/server.log" || { tail -3 "$work/server.log" >&2; fail "the stranger was refused for another reason"; }
  if [ -n "${BLOODY_TEST_CA:-}" ]; then
    certify "$BLOODY_TEST_CA" 2
    for mode in prefer require verify-full; do
      through_tls localhost "$mode" > "$work/tls"
      grep -q '^=> TLSv1' "$work/tls" || { cat "$work/tls" >&2; tail -3 "$work/server.log" >&2; fail "sslmode=$mode can't use a trusted server"; }
    done
    through_tls 127.0.0.1 require > "$work/tls"
    ! grep -q '^=>' "$work/tls" || fail "a certificate for another name was accepted"
    # One that only shares its name with the trusted authority.
    sh tools/make-test-ca.sh "$work/impostor"
    certify "$work/impostor" 3
    through_tls localhost require > "$work/tls"
    grep -q "certificate must come from an authority" "$work/tls" || { cat "$work/tls" >&2; fail "an impostor was accepted"; }
  else
    echo "SKIPPED: connecting to a trusted server with TLS, because BLOODY_TEST_CA isn't set"
  fi
else
  echo "SKIPPED: TLS, because there is no openssl"
fi

# The password must not have reached any file or message of ours.
rm "$work/notes/console.toml"
if grep -rqE "$password|wrong-secret" "$work/cache" "$work/state" "$work/got" "$work/idled"; then fail "a password was written down"; fi

# A killed console takes its guard and its connections with it.
printf '[production]\ndatabase = "DATABASE_URL"\n' > "$work/notes/console.toml"
mkfifo "$work/in"
"$bloody" console "$work/notes" --env production < "$work/in" > "$work/killed" 2>&1 &
pid=$!
exec 3> "$work/in"
echo 'count()' >&3
sh tools/wait-for.sh '=> 3' "$work/killed" || fail "no answer before the kill"
kill -9 "$pid"
wait "$pid" 2>/dev/null || true
exec 3>&-
sleep 0.5
[ "$(db "SELECT count(*) FROM pg_stat_activity WHERE application_name LIKE 'bloody%'")" = 0 ] || fail "a killed console left a connection open"
[ ! -e "/tmp/bloody-$pid-0" ] || fail "a killed console left its folder behind"
echo "ok: PostgreSQL session"
