#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin nightmare-03

D=backend
CACHE=backend-cache
POD='.spec.template.spec'
REQUIRED="$POD.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution"
PREFERRED="$POD.affinity.nodeAffinity.preferredDuringSchedulingIgnoredDuringExecution"

words() {
  printf '%s\n' $1 | grep -v '^$'
}

effective() {
  local v
  v=$(drill_cjp $D "$1" ".securityContext.$2")
  [ -n "$v" ] || v=$(drill_jp deployment/$D "{$POD.securityContext.$2}")
  printf '%s' "$v"
}

linux_only() {
  local sel terms hits
  sel=$(drill_jp deployment/$D "{$POD.nodeSelector}")
  case "$sel" in
    '{"kubernetes.io/os":"linux"}') return 0 ;;
    '' | '{}') ;;
    *) return 1 ;;
  esac
  terms=$(drill_jp deployment/$D "{range $REQUIRED.nodeSelectorTerms[*]}t{\"\\n\"}{end}" | grep -c '^t$')
  hits=$(drill_jp deployment/$D "{range $REQUIRED.nodeSelectorTerms[*]}{.matchExpressions[?(@.key==\"kubernetes.io/os\")].operator}:{.matchExpressions[?(@.key==\"kubernetes.io/os\")].values[*]}{\"\\n\"}{end}" | grep -c '^In:linux$')
  [ "$terms" -ge 1 ] && [ "$terms" = "$hits" ]
}

tolerates_dedicated_backend() {
  drill_jp deployment/$D "{range $POD.tolerations[*]}{.key}|{.operator}|{.value}|{.effect}{\"\\n\"}{end}" | awk -F'|' '
    {
      covers = ($4 == "" || $4 == "NoSchedule")
      anything = ($1 == "" && $2 == "Exists")
      named = ($1 == "dedicated")
      if (covers && (anything || (named && $2 == "Exists") || (named && ($2 == "Equal" || $2 == "") && $3 == "backend"))) ok = 1
    }
    END { exit (ok ? 0 : 1) }'
}

prefers_gold() {
  drill_jp deployment/$D "{range $PREFERRED[*]}{.weight}|{.preference.matchExpressions[?(@.key==\"zone-tier\")].operator}|{.preference.matchExpressions[?(@.key==\"zone-tier\")].values[*]}{\"\\n\"}{end}" | awk -F'|' '
    $1 == 50 && $2 == "In" { n = split($3, v, " "); for (i = 1; i <= n; i++) if (v[i] == "gold") ok = 1 }
    END { exit (ok ? 0 : 1) }'
}

placement=$(drill_jp deployment/$D "{$POD.nodeSelector}{$POD.affinity}")
hard_placement=$(drill_jp deployment/$D "{$POD.nodeSelector}{$REQUIRED}")

drill_expect_exists "Deployment backend exists" deployment/$D
drill_expect_jp "Deployment backend runs 2 replicas" deployment/$D '{.spec.replicas}' 2

if linux_only; then
  drill_pass "Pods may run on any Linux node and on no other kind of node"
else
  drill_fail "Pods may run on any Linux node and on no other kind of node" "the node requirement does not match exactly Linux nodes"
fi
case "$placement" in
  *disktype*) drill_fail "The SSD node pool is no longer required anywhere" "a disk type requirement is still present" ;;
  *) drill_pass "The SSD node pool is no longer required anywhere" ;;
esac
if tolerates_dedicated_backend; then
  drill_pass "Pods are allowed onto nodes tainted dedicated=backend with effect NoSchedule"
else
  drill_fail "Pods are allowed onto nodes tainted dedicated=backend with effect NoSchedule" "no allowance covers that taint"
fi
if prefers_gold; then
  drill_pass "Pods prefer nodes labelled zone-tier=gold with weight 50"
else
  drill_fail "Pods prefer nodes labelled zone-tier=gold with weight 50" "no preference with that label and weight found"
fi
case "$hard_placement" in
  *zone-tier*) drill_fail "Nodes labelled zone-tier=gold are preferred but not required" "the label is a hard requirement" ;;
  *) drill_pass "Nodes labelled zone-tier=gold are preferred but not required" ;;
esac

drill_expect_eq "Container api is limited to 100m CPU and 128Mi memory" '100m|128Mi' "$(drill_cjp $D api '.resources.limits.cpu')|$(drill_cjp $D api '.resources.limits.memory')"
drill_expect_eq "Container api defines no requests of its own" "" "$(drill_cjp $D api '.resources.requests')"

drill_expect_eq "Container metrics pushes to backend-cache.walnut.svc.cluster.local:9100" value:backend-cache.walnut.svc.cluster.local:9100 "$(drill_env_source $D metrics METRICS_TARGET)"
drill_expect_eq "Container metrics runs as user ID 65534" 65534 "$(effective metrics runAsUser)"
drill_expect_eq "Container metrics refuses to run as root" true "$(effective metrics runAsNonRoot)"
drill_expect_eq "Container metrics cannot gain more privileges than its parent process" false "$(drill_cjp $D metrics '.securityContext.allowPrivilegeEscalation')"
drill_expect_eq "Container metrics drops all Linux capabilities" ALL "$(words "$(drill_cjp $D metrics '.securityContext.capabilities.drop[*]')" | grep -x 'ALL')"

drill_expect_untouched $CACHE

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
