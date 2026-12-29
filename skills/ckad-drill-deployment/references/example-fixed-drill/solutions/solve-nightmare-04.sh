#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task nightmare-04

# Route: confirm the Deployment is paused with a pending change, correct the pending template while
# it is still paused (one strategic patch), then resume so everything reaches users as one revision.
k -n "$NS" get deployment core-api -o jsonpath='{.spec.paused}{"\n"}'
k -n "$NS" get rs
k -n "$NS" get pods -o wide
k -n "$NS" patch deployment core-api -p '{"spec":{"template":{"spec":{"containers":[{"name":"api","env":[{"name":"CORE_MODE","$patch":"delete"},{"name":"CORE_TIMEOUT","valueFrom":{"configMapKeyRef":{"name":"core-api-limits","key":"timeout-seconds"}}}],"envFrom":[{"prefix":"CORE_","configMapRef":{"name":"core-api-settings"}}]}]}}}}'
k -n "$NS" rollout resume deployment/core-api
k -n "$NS" rollout status deployment/core-api --timeout="${DRILL_WAIT}s"
