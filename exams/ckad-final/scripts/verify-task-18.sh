#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-18

tmp=$(mktemp -d "${TMPDIR:-/tmp}/ckad-final-t18.XXXXXX")
pf=
trap '[ -z "$pf" ] || kill "$pf" 2>/dev/null; rm -rf "$tmp"' EXIT

drill_expect_jp "Secret spinel-tls is a TLS Secret" secret/spinel-tls '{.type}' "kubernetes.io/tls"
want=$(k get namespace "$NS" -o 'jsonpath={.metadata.annotations.final\.example\.com/task18-cert}' 2>/dev/null)
drill_expect_eq "Secret holds the certificate valid for both hosts" "$want" "$(drill_jp secret/spinel-tls '{.data.tls\.crt}')"
tls=$(drill_jp ingress '{range .items[*]}{range .spec.tls[*]}{.secretName} {.hosts[*]} {"\n"}{end}{end}' | grep '^spinel-tls ' | tr '\n' ' ')
drill_expect_eq "Ingress TLS covers both hosts with that Secret" "both" \
  "$(case "$tls" in (*' books.spinel.test '*) case "$tls" in (*' desk.spinel.test '*) echo both ;; esac ;; esac)"
paths=$(drill_jp ingress '{range .items[*]}{range .spec.rules[*]}{range .http.paths[*]}{.backend.service.name}:{.backend.service.port.name}:{.backend.service.port.number}|{.path}|{.pathType}{"\n"}{end}{end}{end}')
ports=$(printf '%s\n' "$paths" | cut -d'|' -f1 | sort -u | tr '\n' ' ')
drill_expect_eq "all four backends are referenced by port name" "catalogue:web: desk:web: loans:api: status:probe: " "$ports"
drill_expect_match "/branch-status is an Exact path" '^status:probe:\|/branch-status\|Exact$' "$paths"
drill_expect_match "/loans is a Prefix path" '^loans:api:\|/loans/?\|Prefix$' "$paths"

# Reach the controller the same way on any cluster: port-forward to its Service.
# DRILL_INGRESS_SERVICE=<namespace>/<service> overrides the discovery.
svc=${DRILL_INGRESS_SERVICE:-$(k get services -A -o 'jsonpath={range .items[*]}{.metadata.namespace}/{.metadata.name} {.spec.ports[*].port} {"\n"}{end}' 2>/dev/null |
  awk '$1 ~ /(traefik|ingress|haproxy|contour|envoy|kong)/ && $1 !~ /(admission|metrics)/ && / 443 / && !done { print $1; done = 1 }')}
port=
if [ -n "$svc" ]; then
  k -n "${svc%/*}" port-forward "service/${svc#*/}" :443 >"$tmp/pf" 2>&1 &
  pf=$!
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    port=$(sed -n 's/^Forwarding from 127\.0\.0\.1:\([0-9]*\) .*/\1/p' "$tmp/pf" | head -n 1)
    [ -n "$port" ] && break
    sleep 1
  done
else
  echo "NOTE  no ingress controller Service found; export DRILL_INGRESS_SERVICE=<namespace>/<service>"
fi
printf '%s' "$want" | base64 -d >"$tmp/ca.crt" 2>/dev/null
get() { # host path -> response body over verified TLS
  [ -n "$port" ] || return 1
  curl -s --max-time 3 --cacert "$tmp/ca.crt" --resolve "$1:$port:127.0.0.1" "https://$1:$port$2" 2>/dev/null
}
serves() { [ "$(get "$1" "$2")" = "$3 $2" ]; }
route() { # description host path backend
  drill_expect_eventually "$1" 6 serves "$2" "$3" "$4"
}
drill_allow_wait 30
route "books / reaches catalogue" books.spinel.test / catalogue
route "a deeper books path reaches catalogue" books.spinel.test /shelf/7 catalogue
route "/loans reaches loans" books.spinel.test /loans loans
route "paths below /loans reach loans" books.spinel.test /loans/42 loans
# A longer path than "/" on purpose: Traefik ranks routers by rule length, and Path(`/status`) ties with PathPrefix(`/`).
route "exactly /branch-status reaches status" books.spinel.test /branch-status status
route "paths below /branch-status stay with catalogue" books.spinel.test /branch-status/history catalogue
route "desk / reaches desk" desk.spinel.test / desk
route "deeper desk paths reach desk" desk.spinel.test /holds/3 desk
_t18_untouched() {
  local d
  for d in catalogue loans status desk; do
    [ "$(_drill_seed_entry "$d")" = "$(drill_jp "deployment/$d" '{.metadata.uid}:{.metadata.generation}')" ] || return 1
  done
}
drill_expect_eq "backend Deployments are unchanged" "yes" "$(_t18_untouched && echo yes)"
drill_report
