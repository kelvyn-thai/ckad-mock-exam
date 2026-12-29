#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-06

# Route: pause, make the three template changes, resume so they roll out as one revision.
k -n "$NS" rollout pause deployment/core-api
k -n "$NS" set image deployment/core-api api=nginx:1.27-alpine
k -n "$NS" set env deployment/core-api CORE_REGION=region-a CORE_LOG_FORMAT=json
k -n "$NS" set resources deployment/core-api -c api --requests=cpu=50m,memory=64Mi --limits=cpu=100m,memory=128Mi
k -n "$NS" rollout resume deployment/core-api
k -n "$NS" rollout status deployment/core-api --timeout="${DRILL_WAIT}s"
