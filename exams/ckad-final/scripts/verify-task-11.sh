#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-11

drill_expect_not_recreated amber-web
if [ -f "$WORK/starter/ingress.yaml" ] && grep -Fq 'apiVersion: networking.k8s.io/v1' "$WORK/starter/ingress.yaml" &&
  ! grep -Fq 'extensions/v1beta1' "$WORK/starter/ingress.yaml"; then
  drill_pass "ingress starter file migrated to a served API version"
else
  drill_fail "ingress starter file migrated to a served API version"
fi
if [ -f "$WORK/starter/batch.yaml" ] && grep -Fq 'apiVersion: apps/v1' "$WORK/starter/batch.yaml" &&
  ! grep -Fq 'v1beta2' "$WORK/starter/batch.yaml"; then
  drill_pass "batch starter file migrated to a served API version"
else
  drill_fail "batch starter file migrated to a served API version"
fi
drill_expect_exists "the migrated Ingress is live" "ingress/amber-ing"
drill_expect_jp "ingress keeps the host" "ingress/amber-ing" "{.spec.rules[0].host}" "amber.final.test"
drill_expect_jp "ingress keeps the root path" "ingress/amber-ing" "{.spec.rules[0].http.paths[0].path}" "/"
drill_expect_jp "ingress backend is the web service" "ingress/amber-ing" \
  "{.spec.rules[0].http.paths[0].backend.service.name}" "amber-web"
drill_expect_jp "ingress keeps backend port 80" "ingress/amber-ing" \
  "{.spec.rules[0].http.paths[0].backend.service.port.number}" "80"
drill_expect_jp "ingress path type preserved" "ingress/amber-ing" \
  "{.spec.rules[0].http.paths[0].pathType}" "Prefix"
drill_expect_exists "the migrated batch Deployment is live" "deployment/amber-batch"
drill_expect_jp "batch replicas preserved" "deployment/amber-batch" "{.spec.replicas}" "1"
drill_expect_jp "batch image preserved" "deployment/amber-batch" \
  "{.spec.template.spec.containers[0].image}" "busybox:1.36"
drill_expect_jp "batch template label preserved" "deployment/amber-batch" \
  "{.spec.template.metadata.labels.app}" "amber-batch"
drill_expect_match "batch command preserved" "sleep" \
  "$(drill_jp "deployment/amber-batch" '{.spec.template.spec.containers[0].command[*]}')"
drill_expect_jp "batch container name preserved" "deployment/amber-batch" \
  "{.spec.template.spec.containers[0].name}" "worker"
drill_expect_jp "batch selector preserved" "deployment/amber-batch" \
  "{.spec.selector.matchLabels.app}" "amber-batch"
drill_expect_eq "batch command argument preserved" "sleep 3600" \
  "$(drill_jp "deployment/amber-batch" '{.spec.template.spec.containers[0].command[*]}')" 
drill_expect_rollout_complete amber-batch
drill_expect_rollout_complete amber-web
drill_expect_match "saved top output lists a web pod" "amber-web-" "$(cat "$WORK/top.txt" 2>/dev/null)"
drill_expect_match "saved describe output is about the web deployment" "Name:[[:space:]]+amber-web" \
  "$(cat "$WORK/describe.txt" 2>/dev/null)"
drill_expect_match "saved describe output shows the strategy" "StrategyType:" \
  "$(cat "$WORK/describe.txt" 2>/dev/null)"
drill_expect_match "saved custom-columns output has the required headers" "NAME.*READY.*RESTART" \
  "$(cat "$WORK/custom-columns.txt" 2>/dev/null)"
drill_expect_file "saved extracted image is the web image" "$WORK/image.txt" "busybox:1.36"

drill_report
