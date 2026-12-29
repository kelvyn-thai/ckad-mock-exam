#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-04

D=payments-api

resolved_rolling_value() {
  local v
  v=$(drill_jp deployment/$D "{.spec.strategy.rollingUpdate.$1}")
  if [ -n "$v" ]; then
    drill_intstr "$v" 4 "$2"
  fi
}

rs=$(drill_current_rs $D)

drill_expect_jp "Deployment payments-api replaces its Pods gradually during an update" deployment/$D '{.spec.strategy.type}' RollingUpdate
drill_expect_eq "At least 4 Pods stay available during an update" 0 "$(resolved_rolling_value maxUnavailable down)"
drill_expect_eq "No more than 5 Pods exist at the same time during an update" 1 "$(resolved_rolling_value maxSurge up)"
drill_expect_jp "Deployment payments-api keeps 4 replicas" deployment/$D '{.spec.replicas}' 4
drill_expect_eq "Container api runs nginx:1.26-alpine" nginx:1.26-alpine "$(drill_cjp $D api '.image')"
drill_expect_eq "The ReplicaSet of the current revision runs nginx:1.26-alpine" nginx:1.26-alpine "$(drill_jp "rs/$rs" '{.spec.template.spec.containers[?(@.name=="api")].image}')"
drill_expect_eq "The release running nginx:1.26-alpine shows the cause upgrade to 1.26" 'upgrade to 1.26' "$(drill_jp "rs/$rs" '{.metadata.annotations.kubernetes\.io/change-cause}')"

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
