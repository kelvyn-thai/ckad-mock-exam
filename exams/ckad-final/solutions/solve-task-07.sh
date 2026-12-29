#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-07

helm -n "$NS" upgrade beryl-web "$WORK/chart" --reuse-values \
  --set image.tag=1.36 --set replicaCount=3 >/dev/null
k -n "$NS" rollout status deployment/beryl-web --timeout=300s >/dev/null
helm -n "$NS" history beryl-web >"$WORK/history.txt" 2>/dev/null
