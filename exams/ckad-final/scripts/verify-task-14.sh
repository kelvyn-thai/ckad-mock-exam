#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-14

drill_expect_exists "the compute quota exists" "resourcequota/flint-quota"
drill_expect_jp "quota caps cpu requests at 1200m" "resourcequota/flint-quota" "{.spec.hard.requests\.cpu}" "1200m"
drill_expect_jp "quota caps memory requests at 1Gi" "resourcequota/flint-quota" "{.spec.hard.requests\.memory}" "1Gi"
drill_expect_jp "quota caps pods at 6" "resourcequota/flint-quota" "{.spec.hard.pods}" "6"
drill_expect_exists "the limit range exists" "limitrange/flint-limits"
drill_expect_jp "default cpu limit is 200m" "limitrange/flint-limits" "{.spec.limits[0].default.cpu}" "200m"
drill_expect_jp "default memory limit is 128Mi" "limitrange/flint-limits" "{.spec.limits[0].default.memory}" "128Mi"
drill_expect_jp "default cpu request is 100m" "limitrange/flint-limits" "{.spec.limits[0].defaultRequest.cpu}" "100m"
drill_expect_jp "default memory request is 64Mi" "limitrange/flint-limits" "{.spec.limits[0].defaultRequest.memory}" "64Mi"
drill_expect_jp "maximum cpu limit is 500m" "limitrange/flint-limits" "{.spec.limits[0].max.cpu}" "500m"
drill_expect_jp "maximum memory limit is 256Mi" "limitrange/flint-limits" "{.spec.limits[0].max.memory}" "256Mi"

drill_expect_exists "the api Deployment exists" "deployment/flint-api"
_t14_rep=$(drill_jp "deployment/flint-api" "{.spec.replicas}")
case "$_t14_rep" in
  2 | 3 | 4) drill_pass "replicas sit in the autoscaler range (created at 3)" ;;
  *) drill_fail "replicas sit in the autoscaler range (created at 3)" "replicas: ${_t14_rep:-unset}" ;;
esac
replicas=3
surge=$(drill_jp "deployment/flint-api" "{.spec.strategy.rollingUpdate.maxSurge}")
drill_expect_eq "rollout surges by one pod" "1" "$(drill_intstr "$surge" "$replicas" up)"
unavail=$(drill_jp "deployment/flint-api" "{.spec.strategy.rollingUpdate.maxUnavailable}")
drill_expect_eq "rollout keeps every pod available" "0" "$(drill_intstr "$unavail" "$replicas" down)"
drill_expect_rollout_complete flint-api

_t14_req() {
  local pod
  pod=$(k -n "$NS" get pods -l app=flint-api --field-selector=status.phase=Running \
    -o 'jsonpath={range .items[0]}{.metadata.name}{end}' 2>/dev/null)
  [ -n "$pod" ] || return 1
  [ "$(k -n "$NS" get pod "$pod" -o 'jsonpath={.spec.containers[0].resources.requests.cpu}' 2>/dev/null)" = "100m" ] &&
    [ "$(k -n "$NS" get pod "$pod" -o 'jsonpath={.spec.containers[0].resources.requests.memory}' 2>/dev/null)" = "64Mi" ]
}
drill_expect_eventually "pods carry the limit-range default requests" 60 _t14_req

drill_expect_exists "the autoscaler exists" "hpa/flint-api"
drill_expect_jp "autoscaler scales between 2 and 4" "hpa/flint-api" "{.spec.maxReplicas}" "4"
drill_expect_jp "autoscaler minimum is 2" "hpa/flint-api" "{.spec.minReplicas}" "2"
drill_expect_jp "autoscaler targets the api deployment" "hpa/flint-api" "{.spec.scaleTargetRef.name}" "flint-api"
drill_expect_jp "autoscaler targets 60 percent cpu utilization" "hpa/flint-api" \
  "{.spec.metrics[0].resource.target.averageUtilization}" "60"
_t14_hpa() {
  local v
  v=$(drill_jp "hpa/flint-api" '{.status.currentMetrics[0].resource.current.averageUtilization}')
  case "$v" in
    '' | *[!0-9]*) return 1 ;;
  esac
  return 0
}
# A new autoscaler needs a metrics-server scrape plus its own sync before it reports a value.
if [ "$(_drill_probe hpa/flint-api)" = exists ] && _drill_deploys_done "$NS" flint-api; then
  drill_allow_wait 75
fi
drill_expect_eventually "autoscaler reports a live cpu metric" 180 _t14_hpa

drill_report
