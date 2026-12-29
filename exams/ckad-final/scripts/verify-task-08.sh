#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-08

drill_expect_untouched agate-api
drill_expect_exists "the canary Deployment from the overlay is live" "deployment/agate-api-canary"
drill_expect_jp "canary runs one replica" "deployment/agate-api-canary" "{.spec.replicas}" "1"
drill_expect_eq "canary serves the canary release" "value:canary-1" \
  "$(drill_env_source agate-api-canary web RELEASE)"
drill_expect_eq "prod still serves the prod release" "value:prod-1" \
  "$(drill_env_source agate-api web RELEASE)"
drill_expect_rollout_complete agate-api-canary
drill_expect_rollout_complete agate-api

ready=$(drill_svc_ready_ips agate-api)
all_ips=$(drill_pod_ips 'app=agate-api')
drill_expect_eq "service endpoints cover prod and canary pods" "$all_ips" "$ready"

if [ -f "$WORK/canary-rendered.yaml" ] &&
  [ "$(cat "$WORK/canary-rendered.yaml")" = "$(kubectl kustomize "$WORK/kustomize/overlays/canary" 2>/dev/null)" ]; then
  drill_pass "saved render matches the canary overlay output"
else
  drill_fail "saved render matches the canary overlay output"
fi

drill_report
