#!/bin/sh
# usage: make-test-ca.sh DIR [NAME]
# Make a certificate authority in the new folder DIR, for tests only: ca.crt and ca.key.
set -eu
mkdir "$1"
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 2 -subj "/CN=${2:-bloody test authority}" \
  -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign" \
  -keyout "$1/ca.key" -out "$1/ca.crt" 2> /dev/null
