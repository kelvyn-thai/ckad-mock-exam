#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-06

D=core-api

drill_expect_eq "All changes arrive as exactly one new revision" 2 "$(drill_revision $D)"
drill_expect_eq "Container api runs nginx:1.27-alpine" nginx:1.27-alpine "$(drill_cjp $D api '.image')"
drill_expect_eq "CORE_REGION has the value region-a" value:region-a "$(drill_env_source $D api CORE_REGION)"
drill_expect_eq "CORE_LOG_FORMAT has the value json" value:json "$(drill_env_source $D api CORE_LOG_FORMAT)"
drill_expect_eq "Container api requests 50m CPU" 50m "$(drill_cjp $D api '.resources.requests.cpu')"
drill_expect_eq "Container api requests 64Mi memory" 64Mi "$(drill_cjp $D api '.resources.requests.memory')"
drill_expect_eq "Container api is limited to 100m CPU" 100m "$(drill_cjp $D api '.resources.limits.cpu')"
drill_expect_eq "Container api is limited to 128Mi memory" 128Mi "$(drill_cjp $D api '.resources.limits.memory')"
drill_expect_match "No change is left waiting in Deployment core-api" '^(false)?$' "$(drill_jp deployment/$D '{.spec.paused}')"
drill_expect_jp "Deployment core-api keeps its 3 replicas" deployment/$D '{.spec.replicas}' 3

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
