#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-13

D=image-processor

containers=$(drill_jp deployment/$D '{.spec.template.spec.containers[*].name}')

# Container-level value when set, otherwise the Pod-level value.
effective() {
  local v
  v=$(drill_cjp $D "$1" ".securityContext.$2")
  [ -n "$v" ] || v=$(drill_jp deployment/$D "{.spec.template.spec.securityContext.$2}")
  printf '%s' "$v"
}

# Number of containers whose effective value of FIELD is not VALUE.
containers_not() {
  local c n=0
  for c in $containers; do
    [ "$(effective "$c" "$1")" = "$2" ] || n=$((n + 1))
  done
  [ -n "$containers" ] || n=1
  printf '%s\n' "$n"
}

settled=0
drill_wait_rollout $D && settled=1

data_vol=$(drill_cjp $D processor '.volumeMounts[?(@.mountPath=="/data")].name')
data_claim=
if [ -n "$data_vol" ]; then
  data_claim=$(drill_jp deployment/$D '{.spec.template.spec.volumes[?(@.name=="'"$data_vol"'")].persistentVolumeClaim.claimName}')
fi
scratch=$(drill_jp deployment/$D '{range .spec.template.spec.volumes[*]}{.name}|{.emptyDir}{"\n"}{end}' |
  awk -F'|' 'NF && ($1 == "scratch" || $2 != "") { print $1 }')
requests="$(drill_cjp $D processor '.resources.requests.cpu')|$(drill_cjp $D processor '.resources.requests.memory')"

drill_expect_eq "The output under /data of container processor is kept on the existing claim image-store" image-store "$data_claim"
drill_expect_eq "The scratch volume of image-processor is removed and no temporary volume replaces it" "" "$scratch"
drill_expect_jp "An update never runs old and new Pods at the same time" deployment/$D '{.spec.strategy.type}' Recreate
drill_expect_eq "Every container of the Pod runs as user ID 1000" 0 "$(containers_not runAsUser 1000)"
drill_expect_eq "The Pod refuses to start any container as root" 0 "$(containers_not runAsNonRoot true)"
drill_expect_eq "Processes in container processor cannot gain more privileges than their parent" false "$(drill_cjp $D processor '.securityContext.allowPrivilegeEscalation')"
drill_expect_match "All Linux capabilities are dropped in container processor" '(^| )ALL( |$)' "$(drill_cjp $D processor '.securityContext.capabilities.drop[*]')"
drill_expect_eq "Container processor requests 50m CPU and 32Mi memory" '50m|32Mi' "$requests"
drill_expect_eq "Container processor has no limits" "" "$(drill_cjp $D processor '.resources.limits')"
drill_expect_jp "Claim image-store is bound to storage" pvc/image-store '{.status.phase}' Bound
drill_expect_untouched image-processor-preview

if [ "$settled" -eq 1 ]; then
  drill_expect_rollout_complete $D
else
  drill_fail "Deployment $D finished its rollout with all replicas available" "not complete after ${DRILL_WAIT}s"
fi
drill_expect_not_recreated $D
drill_report
