#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-09

drill_expect_not_recreated audio-guide
p() { drill_cjp audio-guide player ".$1"; }
num() { case "$1" in '' | *[!0-9]*) echo "$2" ;; *) echo "$1" ;; esac; }
for c in startup readiness liveness; do
  path=$(p "${c}Probe.httpGet.path")
  drill_expect_eq "$c check asks for /tour/ping" "/tour/ping" "$path"
  port=$(p "${c}Probe.httpGet.port")
  case "$port" in 8088 | tour) drill_pass "$c check uses the serving port" ;; *) drill_fail "$c check uses the serving port" "port: ${port:-unset}" ;; esac
done
period=$(num "$(p startupProbe.periodSeconds)" 10)
tries=$(num "$(p startupProbe.failureThreshold)" 3)
drill_expect_eq "start-up is checked every 3 seconds" "3" "$period"
if [ -n "$(p startupProbe)" ] && [ $((period * tries)) -ge 90 ]; then
  drill_pass "a start of up to 90 seconds is tolerated"
else
  drill_fail "a start of up to 90 seconds is tolerated" "allows $((period * tries))s"
fi
drill_expect_eq "readiness: every 4 seconds, out after 2 failures" "4 2" "$(p readinessProbe.periodSeconds) $(p readinessProbe.failureThreshold)"
drill_expect_eq "liveness: every 15 seconds, restart after 4 failures" "15 4" "$(p livenessProbe.periodSeconds) $(p livenessProbe.failureThreshold)"
drill_allow_wait 60
drill_expect_rollout_complete audio-guide
_t09_restarts() {
  local out
  out=$(k -n "$NS" get pods -l app=audio-guide -o 'jsonpath={range .items[*]}{.status.containerStatuses[0].restartCount}{" "}{end}' 2>/dev/null)
  [ -n "$out" ] || return 1
  case "$out" in *[!0\ ]*) return 1 ;; esac
}
drill_expect_eventually "no Pod has restarted" 30 _t09_restarts
drill_report
