#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-06

G=deployment/kiosk-green
drill_expect_jp "kiosk-green has 3 replicas" "$G" '{.spec.replicas}' "3"
drill_expect_rollout_complete kiosk-green
drill_expect_eq "green Pods are labelled app=kiosk, track=green" "kiosk green" \
  "$(drill_jp "$G" '{.spec.template.metadata.labels.app} {.spec.template.metadata.labels.track}')"
drill_expect_eq "green keeps the image and health check" "busybox:1.36 /" \
  "$(drill_jp "$G" '{.spec.template.spec.containers[0].image} {.spec.template.spec.containers[0].readinessProbe.httpGet.path}')"
green=$(drill_pod_ips 'app=kiosk,track=green')
drill_expect_eq "preview Service reaches only the new version" "${green:-running green Pods}" "$(drill_svc_ready_ips kiosk-preview)"
drill_expect_file "saved preview response is version 4.0" "$WORK/preview.txt" "kiosk 4.0"
drill_expect_eq "live Service now reaches only the new version" "${green:-running green Pods}" "$(drill_svc_ready_ips kiosk)"
ann() { k get namespace "$NS" -o "jsonpath={.metadata.annotations.final\.example\.com/$1}" 2>/dev/null; }
drill_expect_eq "live Service was changed, not replaced" "$(ann task06-service)" "$(drill_jp service/kiosk '{.metadata.uid}')"
drill_expect_jp "live Service keeps port 80" service/kiosk '{.spec.ports[0].port}' "80"
drill_expect_untouched kiosk-blue
drill_expect_eq "watcher is the original one" "$(ann task06-watch) 0" \
  "$(drill_jp pod/kiosk-watch '{.metadata.uid} {.status.containerStatuses[0].restartCount}')"
_t06_latest() {
  k -n "$NS" logs kiosk-watch --tail=3 2>/dev/null | awk '$0 != "ok kiosk 4.0" { bad = 1 } END { exit (bad || NR < 3) }'
}
drill_expect_eventually "watcher now sees version 4.0" 10 _t06_latest
log=$(k -n "$NS" logs kiosk-watch 2>/dev/null)
# Misses count from the creation of kiosk-green: the cluster may be busy long before the candidate starts.
since=$(drill_jp "$G" '{.metadata.creationTimestamp}')
misses=$(k -n "$NS" logs kiosk-watch ${since:+--since-time="$since"} 2>/dev/null | grep -c '^MISS')
drill_expect_eq "no live request failed during the cutover" "0 with traffic seen" \
  "$(printf '%s\n' "$log" | grep -q '^ok kiosk 3\.7' && echo "$misses with traffic seen")"
# One kubectl command, however it is wrapped over lines.
rb=$(grep -vE '^[[:space:]]*(#|$)' "$WORK/rollback.sh" 2>/dev/null | sed 's/\\$//' | tr '\n' ' ')
_t06_rb() {
  local sp='[[:space:]]+'
  bash -n "$WORK/rollback.sh" 2>/dev/null &&
    [ "$(printf '%s\n' "$rb" | grep -oE '(^|[[:space:]])kubectl[[:space:]]' | wc -l | tr -d ' ')" = 1 ] &&
    printf '%s\n' "$rb" | grep -E "[[:space:]](-n[[:space:]]*|--namespace[= ])jade([[:space:]]|$)" |
    grep -E "[[:space:]](patch|set${sp}selector)$sp" |
    grep -E "[[:space:]](services?|svc)(${sp}(-n${sp}jade|--namespace${sp}jade|-[^[:space:]]+))*(${sp}|/)kiosk([[:space:]]|$)" |
    grep -q blue
}
drill_expect_eq "rollback.sh is one command aimed at Service kiosk and track blue" "ok" "$(_t06_rb && echo ok)"
drill_report
