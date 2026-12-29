#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-05

W=deployment/tariff-api
drill_expect_not_recreated tariff-api
drill_expect_jp "replicas stay 5" "$W" '{.spec.replicas}' "5"
drill_expect_eq "the Deployment is not on hold" "" "$(drill_jp "$W" '{.spec.paused}' | grep -x true)"
drill_expect_rollout_complete tariff-api
want=$(k get namespace "$NS" -o 'jsonpath={.metadata.annotations.final\.example\.com/task05-approved}' 2>/dev/null)
rs=$(drill_current_rs tariff-api)
drill_expect_eq "the live release is the signed-off one, unchanged" "${want:-recorded at setup}" \
  "$([ -z "$rs" ] || drill_jp "rs/$rs" '{.metadata.labels.pod-template-hash}')"
drill_expect_jp "a stalled release is reported after 45 seconds" "$W" '{.spec.progressDeadlineSeconds}' "45"
drill_expect_jp "sign-off record is unchanged" configmap/tariff-signoff '{.data.approved-table}' "2026-summer"
_t05_serving() {
  local pods p n=0
  pods=$(k -n "$NS" get pods -l app=tariff-api -o 'jsonpath={range .items[*]}{.metadata.name}|{.metadata.deletionTimestamp}{"\n"}{end}' 2>/dev/null |
    awk -F'|' '$2 == "" { print $1 }')
  for p in $pods; do
    [ "$(k -n "$NS" exec "$p" -- wget -T 3 -qO- http://127.0.0.1:8080/ 2>/dev/null)" = 2026-summer ] || return 1
    n=$((n + 1))
  done
  [ "$n" -eq 5 ]
}
drill_expect_eventually "all five Pods serve the signed-off table" 15 _t05_serving
drill_report
