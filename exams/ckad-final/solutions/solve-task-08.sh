#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-08

k -n "$NS" apply -k "$WORK/kustomize/overlays/canary" >/dev/null
k -n "$NS" rollout status deployment/agate-api-canary --timeout=300s >/dev/null
kubectl kustomize "$WORK/kustomize/overlays/canary" >"$WORK/canary-rendered.yaml"
