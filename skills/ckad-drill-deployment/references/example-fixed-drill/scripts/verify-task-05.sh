#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-05

D=checkout

drill_expect_eq "Container web runs nginx:1.26-alpine, as in the hotfix pricing release" nginx:1.26-alpine "$(drill_cjp $D web '.image')"
drill_expect_eq "PRICING_ENGINE has the value v2, as in the hotfix pricing release" value:v2 "$(drill_env_source $D web PRICING_ENGINE)"
drill_expect_match "Container web still exposes port 80" '(^| )80( |$)' "$(drill_cjp $D web '.ports[*].containerPort')"
drill_expect_file "revision.txt holds the revision number of the hotfix pricing release as shown before the change" "$WORK/revision.txt" 2
drill_expect_jp "Deployment checkout keeps its 3 replicas" deployment/$D '{.spec.replicas}' 3

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
