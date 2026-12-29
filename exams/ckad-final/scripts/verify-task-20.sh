#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-20
drill_allow_wait 45

ip() { drill_jp "pod/lockhouse-$1" '{.status.podIP}'; }
sorted() { printf '%s\n' "$@" | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//'; }
from() { k -n "$NS" exec deployment/auditor -- wget -q -T 3 -O - "$1" 2>/dev/null; }
drill_expect_eq "lockhouse-peers is a headless Service" "None" "$(drill_jp service/lockhouse-peers '{.spec.clusterIP}')"
_t20_formed() { [ "$(drill_jp statefulset/lockhouse '{.status.readyReplicas}')" = 2 ]; }
drill_expect_eventually "both open lockhouses report ready" 40 _t20_formed
_t20_names() { local i; for i in 0 1 2; do [ "$(from "http://lockhouse-$i.lockhouse-peers:8080/id")" = "lockhouse-$i" ] || return 1; done; }
drill_expect_eventually "every member answers on its own name, ready or not" 15 _t20_names
_t20_public() { [ -n "$(ip 0)" ] && [ "$(drill_svc_ready_ips lockhouse)" = "$(sorted "$(ip 0)" "$(ip 1)")" ]; }
drill_expect_eventually "Service lockhouse has exactly the two ready members behind it" 15 _t20_public
_t20_front() { local i r; for i in 1 2 3 4 5 6; do r=$(from http://lockhouse/id) || return 1; case "$r" in lockhouse-0 | lockhouse-1) ;; *) return 1 ;; esac; done; }
drill_expect_eventually "port 80 of Service lockhouse is answered by open members only" 10 _t20_front
drill_expect_match "the auditor's address names member lockhouse-2 through the headless Service" \
  '^http://lockhouse-2\.lockhouse-peers(\.obsidian(\.svc(\.cluster\.local\.?)?)?)?:8080/ledger$' "$(drill_cjp auditor auditor '.env[?(@.name=="LEDGER_URL")].value')"
_t20_ledger() { [ "$(k -n "$NS" exec deployment/auditor -- sh -c 'wget -q -T 3 -O - "$LEDGER_URL"' 2>/dev/null)" = "lockhouse-2 ledger" ]; }
drill_expect_rollout_complete auditor
drill_expect_eventually "the auditor reads the ledger of lockhouse-2" 15 _t20_ledger
drill_expect_eq "the StatefulSet and the roster are unchanged" "$(drill_jp statefulset/lockhouse '{.metadata.uid}'):1 lockhouse-2" \
  "$(k get namespace "$NS" -o 'jsonpath={.metadata.annotations.final\.example\.com/task20-sts}' 2>/dev/null):$(drill_jp statefulset/lockhouse '{.metadata.generation}') $(drill_jp configmap/lockhouse-roster '{.data.dredging}')"
drill_report
