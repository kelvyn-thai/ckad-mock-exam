#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-04

# Route: switch the strategy to a rolling update with surge 1 and unavailable 0,
# record the cause, then release the image.
k -n "$NS" patch deployment payments-api -p '{"spec":{"strategy":{"type":"RollingUpdate","rollingUpdate":{"maxSurge":1,"maxUnavailable":0}}}}'
k -n "$NS" annotate deployment payments-api kubernetes.io/change-cause="upgrade to 1.26" --overwrite
k -n "$NS" set image deployment/payments-api api=nginx:1.26-alpine
k -n "$NS" rollout status deployment/payments-api --timeout="${DRILL_WAIT}s"
