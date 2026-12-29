#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

uid=$(k -n "$NS" get statefulset lockhouse -o 'jsonpath={.metadata.uid}')
k annotate namespace "$NS" "final.example.com/task20-sts=$uid" --overwrite >/dev/null
k -n "$NS" wait --for=condition=Ready pod -l app=auditor --timeout=240s >/dev/null 2>&1 || k -n "$NS" rollout status deployment/auditor --timeout=240s >/dev/null
