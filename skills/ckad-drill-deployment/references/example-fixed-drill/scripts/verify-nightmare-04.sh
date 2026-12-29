#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin nightmare-04

D=core-api
DOCS=core-api-docs

uid=$(drill_jp deployment/$D '{.metadata.uid}')
[ -n "$uid" ] || uid=missing-uid

env_from=$(drill_jp deployment/$D '{range .spec.template.spec.containers[?(@.name=="api")].envFrom[*]}{.configMapRef.name}|{.prefix}{"\n"}{end}')
key_refs=$(drill_jp deployment/$D '{range .spec.template.spec.containers[?(@.name=="api")].env[*]}{.valueFrom.configMapKeyRef.name}/{.valueFrom.configMapKeyRef.key}{"\n"}{end}')

rs_env_names=$(drill_jp rs '{range .items[*]}{.metadata.ownerReferences[*].uid}|{.spec.template.spec.containers[*].env[*].name}{"\n"}{end}' | awk -F'|' -v uid="$uid" 'index($1, uid) { print $2 }')
leaked=$(printf '%s\n' "$rs_env_names" | tr ' ' '\n' | grep -x 'CORE_MODE')

cur_rs=$(drill_current_rs $D)
cur_image=''
if [ -n "$cur_rs" ]; then
  cur_image=$(drill_jp "rs/$cur_rs" '{.spec.template.spec.containers[0].image}')
fi

drill_expect_exists "Deployment core-api exists" deployment/$D
drill_expect_match "Deployment core-api is no longer held back from rolling out" '^core-api[|](false)?$' "$(drill_jp deployment/$D '{.metadata.name}|{.spec.paused}')"
drill_expect_eq "Container api runs nginx:1.27-alpine" nginx:1.27-alpine "$(drill_cjp $D api '.image')"
drill_expect_eq "The newest revision of Deployment core-api is the one running nginx:1.27-alpine" nginx:1.27-alpine "$cur_image"
drill_expect_eq "The maintenance mode is not set in container api" none "$(drill_env_source $D api CORE_MODE)"
drill_expect_eq "No revision of Deployment core-api ever carried the maintenance mode" "" "$leaked"

if printf '%s\n' "$env_from" | grep -Fx -- 'core-api-settings|CORE_' >/dev/null; then
  drill_pass "Container api receives every key of ConfigMap core-api-settings with the prefix CORE_, including keys added later"
else
  drill_fail "Container api receives every key of ConfigMap core-api-settings with the prefix CORE_, including keys added later" "found: $(drill_norm "$env_from")"
fi
drill_expect_eq "CORE_TIMEOUT in container api comes from key timeout-seconds of ConfigMap core-api-limits" configmap:core-api-limits/timeout-seconds "$(drill_env_source $D api CORE_TIMEOUT)"
drill_expect_eq "Container api does not import ConfigMap core-api-limits as a whole" "" "$(printf '%s\n' "$env_from" | grep '^core-api-limits|')"
drill_expect_eq "No other key of ConfigMap core-api-limits reaches container api" "" "$(printf '%s\n' "$key_refs" | grep '^core-api-limits/' | grep -vx 'core-api-limits/timeout-seconds')"

drill_expect_eq "All the changes reached users as exactly one new revision" 2 "$(drill_revision $D)"
drill_expect_jp "Deployment core-api runs 2 replicas" deployment/$D '{.spec.replicas}' 2
drill_expect_untouched $DOCS

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
