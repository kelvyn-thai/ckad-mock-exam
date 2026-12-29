#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-15

drill_expect_ns_label "namespace still enforces restricted" "$NS" "pod-security.kubernetes.io/enforce" "restricted"
drill_expect_ns_label "namespace still audits restricted" "$NS" "pod-security.kubernetes.io/audit" "restricted"
drill_expect_ns_label "namespace still warns restricted" "$NS" "pod-security.kubernetes.io/warn" "restricted"
_t15_labels=$(k get namespace "$NS" -o json 2>/dev/null | python3 -c 'import json,sys; print(" ".join(sorted(json.load(sys.stdin)["metadata"]["labels"])))')
drill_expect_eq "namespace labels are exactly the seeded set" \
  "ckad-drill/owner ckad-drill/task kubernetes.io/metadata.name pod-security.kubernetes.io/audit pod-security.kubernetes.io/enforce pod-security.kubernetes.io/warn" \
  "$_t15_labels"
drill_expect_not_recreated marble-web
_t15_sc() { # field that a container inherits from the Pod's securityContext when it does not set it
  local v
  v=$(drill_cjp marble-web web ".securityContext.$1")
  [ -n "$v" ] || v=$(drill_jp deployment/marble-web "{.spec.template.spec.securityContext.$1}")
  printf '%s' "$v"
}
drill_expect_eq "container may not escalate privileges" "false" \
  "$(drill_cjp marble-web web '.securityContext.allowPrivilegeEscalation')"
drill_expect_eq "container must run as non-root" "true" \
  "$(_t15_sc runAsNonRoot)"
drill_expect_eq "container runs as the unprivileged user" "10001" \
  "$(_t15_sc runAsUser)"
_t15_priv=$(drill_cjp marble-web web '.securityContext.privileged')
drill_expect_eq "container is not privileged" "false" "${_t15_priv:-false}"
drill_expect_eq "root filesystem is read-only" "true" \
  "$(drill_cjp marble-web web '.securityContext.readOnlyRootFilesystem')"
drill_expect_match "container drops ALL capabilities" "ALL" \
  "$(drill_cjp marble-web web '.securityContext.capabilities.drop[0]')"
drill_expect_eq "seccomp uses the runtime default" "RuntimeDefault" \
  "$(_t15_sc seccompProfile.type)"
drill_expect_eq "the unprivileged nginx image runs" "nginxinc/nginx-unprivileged:1.27-alpine" \
  "$(drill_cjp marble-web web '.image')"
drill_expect_eq "the container listens on 8080" "8080" \
  "$(drill_cjp marble-web web '.ports[0].containerPort')"
drill_expect_rollout_complete marble-web

drill_report
