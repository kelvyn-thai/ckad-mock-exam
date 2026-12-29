#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-04

D=${DOCKER:-docker}
IMG=fernhouse/labels:2.4.0
A=$WORK/app
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ckad-final-t04.XXXXXX")
cid=
web=
trap '[ -z "$cid$web" ] || $D rm -f $cid $web >/dev/null 2>&1; rm -rf "$tmp"' EXIT

insp() { $D image inspect -f "$1" "$IMG" 2>/dev/null; }
size=$(insp '{{.Size}}')
drill_expect_match "image $IMG exists" '^[0-9]+$' "$size"
if [ "${size:-999999999}" -lt 30000000 ] 2>/dev/null; then
  drill_pass "image is smaller than 30 MB"
else
  drill_fail "image is smaller than 30 MB" "bytes: ${size:-no image}"
fi
drill_expect_match "image runs as numeric user 10001" '^10001(:[0-9]+)?$' "$(insp '{{.Config.User}}')"
drill_expect_eq "image carries its title label" "fernhouse-labels" "$(insp '{{index .Config.Labels "org.opencontainers.image.title"}}')"
drill_expect_eq "image carries its version label" "2.4.0" "$(insp '{{index .Config.Labels "org.opencontainers.image.version"}}')"

body=
if [ -n "$size" ]; then
  web=$($D run -d "$IMG" 2>/dev/null) || true
  if [ -n "$web" ]; then
    # Ask from inside its network namespace: no published port, so it works from the tools container too.
    for _ in 1 2 3 4 5; do
      body=$($D run --rm --network "container:$web" busybox:1.36 wget -T 2 -qO- http://127.0.0.1:8080/ 2>/dev/null) && break
      sleep 1
    done
  fi
  cid=$($D create "$IMG" 2>/dev/null) || cid=
fi
drill_expect_eq "container answers with the built-in version on port 8080" "fernhouse-labels 2.4.0" "$body"
files=
[ -z "$cid" ] || files=$($D export "$cid" | tar -t 2>/dev/null)
leak=$(printf '%s\n' "$files" | grep -E '(^|/)(main\.go|go\.mod|\.env|orders\.bin|todo\.md)$|(^|/)usr/local/go/' | sed -n 1,3p)
drill_expect_eq "image holds no source, secret, sample data, notes or toolchain" "clean" \
  "$([ -n "$files" ] && { [ -z "$leak" ] && echo clean || echo "$leak"; })"

df=$(cat "$A/Dockerfile" 2>/dev/null)
stages=$(printf '%s\n' "$df" | grep -ciE '^[[:space:]]*FROM[[:space:]]')
drill_expect_match "Dockerfile builds in stages" '^([2-9]|[1-9][0-9]+)$' "$stages"
drill_expect_match "Dockerfile takes build argument VERSION" '^[[:space:]]*[Aa][Rr][Gg][[:space:]]+VERSION([[:space:]=]|$)' "$df"

# Ask the builder itself what it receives, honouring .dockerignore or Dockerfile.dockerignore.
printf 'FROM scratch\nCOPY . /\n' >"$tmp/probe.Dockerfile"
[ ! -f "$A/Dockerfile.dockerignore" ] || cp "$A/Dockerfile.dockerignore" "$tmp/probe.Dockerfile.dockerignore"
ctx=no
DOCKER_BUILDKIT=1 $D build -q -f "$tmp/probe.Dockerfile" --output "type=local,dest=$tmp/ctx" "$A" >/dev/null 2>&1 && ctx=yes
drill_expect_eq "secret file, sample orders and notes never reach the builder" "yes" \
  "$([ $ctx = yes ] && [ ! -e "$tmp/ctx/.env" ] && [ ! -e "$tmp/ctx/samples/orders.bin" ] && [ ! -e "$tmp/ctx/notes/todo.md" ] && echo yes)"
drill_expect_eq "source files still reach the builder" "yes" \
  "$([ $ctx = yes ] && [ -f "$tmp/ctx/main.go" ] && [ -f "$tmp/ctx/go.mod" ] && echo yes)"

tar=$WORK/fernhouse-labels.tar
idx=$(tar -xOf "$tar" manifest.json 2>/dev/null || tar -xOf "$tar" index.json 2>/dev/null)
drill_expect_match "exported archive names the image" 'fernhouse/labels:2\.4\.0' "$idx"
drill_report
