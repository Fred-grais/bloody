#!/bin/sh
# usage: wait-for.sh PATTERN FILE [COUNT]
# Wait until COUNT lines of FILE match, or 1. A first compile can be slow, so allow 90 seconds.
tries=0
until [ "$(grep -c "$1" "$2" 2> /dev/null)" -ge "${3:-1}" ] 2> /dev/null; do
  tries=$((tries + 1))
  if [ "$tries" -ge 900 ]; then echo "no line matched '$1':" >&2; cat "$2" >&2; exit 1; fi
  sleep 0.1
done
