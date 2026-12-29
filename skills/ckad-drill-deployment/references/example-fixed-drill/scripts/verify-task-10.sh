#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-10

D=backend
FILE="$WORK/backend.yaml"

file_view() {
  command kubectl patch -f "$FILE" --local --type=merge -p '{}' -o jsonpath="$1" 2>/dev/null || true
}

file_json() {
  command kubectl patch -f "$FILE" --local --type=merge -p '{}' -o json 2>/dev/null || true
}

drill_expect_exists "Deployment backend exists in namespace $NS" deployment/$D
drill_expect_jp "Deployment backend runs 3 replicas" deployment/$D '{.spec.replicas}' 3
drill_expect_jp "Deployment backend selects its Pods by app=backend and tier=api" deployment/$D '{.spec.selector.matchLabels}' '{"app":"backend","tier":"api"}'
drill_expect_eq "Pods carry the labels app=backend and tier=api" "backend|api" "$(drill_jp deployment/$D '{.spec.template.metadata.labels.app}|{.spec.template.metadata.labels.tier}')"
drill_expect_jp "Pods of Deployment backend restart their containers automatically" deployment/$D '{.spec.template.spec.restartPolicy}' Always
drill_expect_eq "Container api runs httpd:2.4-alpine" httpd:2.4-alpine "$(drill_cjp $D api '.image')"
drill_expect_match "Container api exposes port 80" '(^| )80( |$)' "$(drill_cjp $D api '.ports[*].containerPort')"
drill_expect_eq "Container api keeps its memory limit of 64Mi" 64Mi "$(drill_cjp $D api '.resources.limits.memory')"

if [ -f "$FILE" ]; then
  drill_pass "The file backend.yaml still exists in the working directory"
else
  drill_fail "The file backend.yaml still exists in the working directory" "not found at $FILE"
fi
drill_expect_eq "The saved manifest uses the current Deployment API version" apps/v1 "$(file_view '{.apiVersion}')"
drill_expect_match "The saved manifest targets namespace $NS or leaves the namespace to the command line" "^($NS)?\$" "$(file_view '{.metadata.namespace}')"
drill_expect_match "The saved manifest lets Pods restart their containers automatically" '^(Always)?$' "$(file_view '{.spec.template.spec.restartPolicy}')"
drill_expect_eq "The saved manifest labels Pods with tier=api" api "$(file_view '{.spec.template.metadata.labels.tier}')"
if file_json | grep -Eq '"containerPort": 80([^0-9"]|$)'; then
  drill_pass "The saved manifest gives the container port as a number"
else
  drill_fail "The saved manifest gives the container port as a number" "port 80 is not a plain number in the file"
fi

drill_expect_rollout_complete $D
drill_report
