#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

command -v openssl >/dev/null 2>&1 || drill_die "openssl is not installed or not on PATH (needed by task-18)"
C=$WORK/certs
mkdir -p "$C"
mkcert() { # file-stem subject-alt-names
  cat >"$C/.req.cnf" <<CNF
[req]
distinguished_name = dn
prompt = no
x509_extensions = ext
[dn]
CN = books.spinel.test
[ext]
basicConstraints = CA:TRUE
subjectAltName = $2
CNF
  openssl req -x509 -newkey rsa:2048 -nodes -days 365 -config "$C/.req.cnf" -keyout "$C/$1.key" -out "$C/$1.crt" 2>/dev/null
  rm -f "$C/.req.cnf"
}
mkcert library-a "DNS:books.spinel.test"
mkcert library-b "DNS:books.spinel.test,DNS:desk.spinel.test"
k annotate namespace "$NS" "final.example.com/task18-cert=$(base64 <"$C/library-b.crt" | tr -d '\n')" --overwrite >/dev/null
