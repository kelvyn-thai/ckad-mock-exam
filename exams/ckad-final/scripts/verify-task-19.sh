#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-19

drill_expect_exists "the guard policy exists" "networkpolicy/basalt-guard"
drill_expect_jp "policy targets the web app" "networkpolicy/basalt-guard" "{.spec.podSelector.matchLabels.app}" "basalt-web"
types=$(drill_jp "networkpolicy/basalt-guard" '{.spec.policyTypes[*]}')
drill_expect_match "policy covers ingress" "Ingress" "$types"
drill_expect_match "policy covers egress too" "Egress" "$types"
NP="networkpolicy/basalt-guard"
# Compare what the policy allows, not how it is written: one line per peer, protocol and port,
# so several small rules count the same as one combined rule.
_t19_allows() { # ingress|egress
  k -n "$NS" get "$NP" -o json 2>/dev/null | python3 -c '
import json, sys
way, ns = sys.argv[1:3]
def labels(sel):
    out = dict(sel.get("matchLabels") or {})
    for e in sel.get("matchExpressions") or []:
        one = e["operator"] == "In" and len(e["values"]) == 1
        out[e["key"] if one else json.dumps(e, sort_keys=True)] = e["values"][0] if one else "?"
    return ",".join("%s=%s" % kv for kv in sorted(out.items())) or "any"
found = set()
for rule in json.load(sys.stdin)["spec"].get(way) or []:
    peers = []
    for p in rule.get("from" if way == "ingress" else "to") or []:
        if "ipBlock" in p:
            peers.append("ipBlock")
            continue
        n = labels(p["namespaceSelector"]) if "namespaceSelector" in p else "kubernetes.io/metadata.name=" + ns
        peers.append(n.replace("kubernetes.io/metadata.name=", "") + "/" + (labels(p["podSelector"]) if "podSelector" in p else "any"))
    ports = ["%s:%s%s" % (q.get("protocol", "TCP"), q.get("port", "any"), "-%s" % q["endPort"] if "endPort" in q else "") for q in rule.get("ports") or []]
    found |= {"%s %s" % (a, b) for a in peers or ["anywhere"] for b in ports or ["any"]}
print("; ".join(sorted(found)))' "$1" "$NS"
}
drill_expect_eq "ingress allows exactly the two allowed client groups on TCP 80" \
  "basalt-src/client=allowed TCP:80; basalt/client=allowed TCP:80" "$(_t19_allows ingress)"
drill_expect_eq "egress allows exactly DNS to the DNS Pods, over UDP and TCP" \
  "kube-system/k8s-app=kube-dns TCP:53; kube-system/k8s-app=kube-dns UDP:53" "$(_t19_allows egress)"
drill_expect_rollout_complete basalt-web

# The verifier executes the four probes itself; the saved artefacts are
# secondary evidence. On a non-enforcing CNI the two denial probes reach
# the app and those checks fail (an enforcing CNI is required).
_t19_probe() { # ns pod -> body, empty when the request was denied, EXECERR when exec itself failed
  local out
  out=$(k -n "$1" exec "$2" -- sh -c 'wget -T 5 -qO- http://basalt-web.basalt.svc.cluster.local/ 2>/dev/null; echo "XRC:$?"' 2>/dev/null) || { printf 'EXECERR'; return; }
  case "$out" in
    *XRC:0*) printf '%s' "${out%XRC:0*}" ;;
    *XRC:*) printf '' ;;
    *) printf 'EXECERR' ;;
  esac
}
_t19_pod_ok() { # ns pod client-label
  [ "$(k -n "$1" get pod "$2" -o 'jsonpath={.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null)" = "True" ] &&
    [ "$(k -n "$1" get pod "$2" -o 'jsonpath={.metadata.labels.client}' 2>/dev/null)" = "$3" ]
}
drill_expect_eq "probe pod local-allowed is ready with its label" "ok" "$( _t19_pod_ok "$NS" local-allowed allowed && echo ok)"
drill_expect_eq "probe pod local-denied is ready with its label" "ok" "$( _t19_pod_ok "$NS" local-denied other && echo ok)"
drill_expect_eq "probe pod src-allowed is ready with its label" "ok" "$( _t19_pod_ok basalt-src src-allowed allowed && echo ok)"
drill_expect_eq "probe pod src-denied is ready with its label" "ok" "$( _t19_pod_ok basalt-src src-denied other && echo ok)"
# Run the probes together: a denied one only ends at its 5s timeout.
_t19_out=$(mktemp -d "${TMPDIR:-/tmp}/ckad-final-t19.XXXXXX")
trap 'rm -rf "$_t19_out"' EXIT
_t19_probe "$NS" local-allowed >"$_t19_out/local-allowed" &
_t19_probe basalt-src src-allowed >"$_t19_out/src-allowed" &
_t19_probe "$NS" local-denied >"$_t19_out/local-denied" &
_t19_probe basalt-src src-denied >"$_t19_out/src-denied" &
wait
drill_expect_eq "verifier probe: same-namespace allowed client reaches the app" "basalt-1" \
  "$(cat "$_t19_out/local-allowed")"
drill_expect_eq "verifier probe: cross-namespace allowed client reaches the app" "basalt-1" \
  "$(cat "$_t19_out/src-allowed")"
drill_expect_eq "verifier probe: same-namespace other client is blocked" "" \
  "$(cat "$_t19_out/local-denied")"
drill_expect_eq "verifier probe: cross-namespace other client is blocked" "" \
  "$(cat "$_t19_out/src-denied")"
drill_expect_file "same-namespace allowed client reached the app" "$WORK/local-allowed.txt" "basalt-1"
drill_expect_file "cross-namespace allowed client reached the app" "$WORK/src-allowed.txt" "basalt-1"
drill_expect_file "same-namespace other client was blocked" "$WORK/local-denied.txt" "blocked"
drill_expect_file "cross-namespace other client was blocked" "$WORK/src-denied.txt" "blocked"

drill_report
