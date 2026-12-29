#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

release() { # table rounding probe-path
  k -n "$NS" patch deployment/tariff-api --type=strategic -p '{"spec":{"template":{"spec":{"containers":[{"name":"api","env":[{"name":"TARIFF_TABLE","value":"'"$1"'"},{"name":"ROUNDING","value":"'"$2"'"}],"readinessProbe":{"httpGet":{"path":"'"$3"'"}}}]}}}}' >/dev/null
}
settle() {
  k -n "$NS" rollout status deployment/tariff-api --timeout=240s >/dev/null
}

settle
release 2026-summer nearest-10 /
settle
approved=$(k -n "$NS" get rs -l app=tariff-api -o 'jsonpath={range .items[*]}{.metadata.annotations.deployment\.kubernetes\.io/revision} {.metadata.labels.pod-template-hash}{"\n"}{end}' | awk '$1 == 2 { print $2 }')
[ -n "$approved" ] || drill_die "could not record the approved release"
k annotate namespace "$NS" "final.example.com/task05-approved=$approved" --overwrite >/dev/null
release 2026-autumn-draft down /
settle
release 2026-autumn-draft down /ready

n=0
until [ "$(k -n "$NS" get deployment tariff-api -o 'jsonpath={.status.observedGeneration}-{.status.updatedReplicas}')" = "$(k -n "$NS" get deployment tariff-api -o 'jsonpath={.metadata.generation}')-1" ]; do
  n=$((n + 1))
  [ "$n" -lt 60 ] || drill_die "the stalled release did not start"
  sleep 2
done
k -n "$NS" rollout pause deployment/tariff-api >/dev/null
