#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-10

W=deployment/frost-relay
drill_expect_not_recreated frost-relay
drill_expect_rollout_complete frost-relay
shape=$(k -n "$NS" get "$W" -o 'jsonpath={range .spec.template.spec.containers[*]}{.name}{.image}{.command}{.args}{end}' 2>/dev/null | cksum | tr ' ' '-')
drill_expect_eq "containers, images and commands are unchanged" \
  "$(k get namespace "$NS" -o 'jsonpath={.metadata.annotations.final\.example\.com/task10-shape}' 2>/dev/null)" "$shape"
drill_expect_eq "calibration table keeps its size" "value:40" "$(drill_env_source frost-relay reader CALIBRATION_MB)"
lim=$(drill_cjp frost-relay reader '.resources.limits.memory')
bytes=$(printf '%s' "$lim" | awk '
  match($0, /^[0-9.]+/) { n = substr($0, 1, RLENGTH); u = substr($0, RLENGTH + 1)
    m["Ki"] = 1024; m["Mi"] = 1048576; m["Gi"] = 1073741824; m["k"] = 1000; m["M"] = 1000000; m["G"] = 1000000000
    if (u == "") printf "%.0f", n; else if (u in m) printf "%.0f", n * m[u] }')
if [ -n "$bytes" ] && [ "$bytes" -le 134217728 ]; then
  drill_pass "reader keeps a memory limit of at most 128Mi"
else
  drill_fail "reader keeps a memory limit of at most 128Mi" "limit: ${lim:-none}"
fi
_t10_stable() { # every current container ready, never restarted, and running for 15s
  local rows now
  rows=$(k -n "$NS" get pods -l app=frost-relay -o 'jsonpath={range .items[*]}{range .status.containerStatuses[*]}{.ready} {.restartCount} {.state.running.startedAt}{"\n"}{end}{end}' 2>/dev/null)
  now=$(date -u +%s)
  [ "$(printf '%s\n' "$rows" | grep -c '^true 0 ')" -eq 3 ] && [ "$(printf '%s\n' "$rows" | grep -c .)" -eq 3 ] || return 1
  # RFC 3339 times sort as text; build the cut-off with whichever date(1) is present.
  local cut
  cut=$(date -u -r $((now - 15)) +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d "@$((now - 15))" +%Y-%m-%dT%H:%M:%SZ)
  printf '%s\n' "$rows" | awk -v cut="$cut" '$3 > cut { bad = 1 } END { exit bad }'
}
drill_allow_wait 40
drill_expect_eventually "all three containers run steadily with no restarts" 30 _t10_stable
get() { k -n "$NS" exec deployment/frost-relay -c gateway -- wget -T 3 -qO- "http://frost-relay:$1/" 2>/dev/null; }
drill_expect_match "Service port 80 serves readings" '^frost-risk ' "$(get 80)"
drill_expect_eq "Service port 9090 serves the shipper status" "shipper ok" "$(get 9090)"
drill_expect_match "termination evidence names the killed container, reason and code" \
  '^[[:space:]]*reader[[:space:]]+OOMKilled[[:space:]]+137[[:space:]]*$' "$(cat "$WORK/termination.txt" 2>/dev/null)"
drill_expect_match "previous log shows why the other container died" 'Address already in use' "$(cat "$WORK/previous.log" 2>/dev/null)"
drill_expect_match "saved events include the Pod's restart back-off warning" 'Warning.*(BackOff|Back-off)' "$(cat "$WORK/events.txt" 2>/dev/null)"
drill_report
