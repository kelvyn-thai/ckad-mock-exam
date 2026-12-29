#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-08

D=payments-api

gateway_refs=$(drill_jp deployment/$D '{range .spec.template.spec.containers[?(@.name=="api")].envFrom[?(@.secretRef.name=="payments-gateway")]}{.secretRef.name}|{.prefix}{"\n"}{end}')
live_json=$(k -n "$NS" get deployment/$D -o json 2>/dev/null)

drill_expect_eq "DB_PASSWORD in container api takes its value from key password of Secret payments-db" "secret:payments-db/password" "$(drill_env_source $D api DB_PASSWORD)"
drill_expect_eq "DB_USER in container api takes its value from key username of Secret payments-db" "secret:payments-db/username" "$(drill_env_source $D api DB_USER)"
drill_expect_match "Every key of Secret payments-gateway reaches container api under its own name, including keys added to the Secret later" '^payments-gateway\|$' "$gateway_refs"
drill_expect_eq "DB_HOST in container api keeps its value" "value:postgres.hazel.svc.cluster.local" "$(drill_env_source $D api DB_HOST)"

if [ -z "$live_json" ]; then
  drill_fail "The plaintext password no longer appears anywhere in Deployment $D" "Deployment $D not found"
elif printf '%s' "$live_json" | grep -q 'm4rs-Pa55'; then
  drill_fail "The plaintext password no longer appears anywhere in Deployment $D" "the old password is still stored in the Deployment"
else
  drill_pass "The plaintext password no longer appears anywhere in Deployment $D"
fi

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
