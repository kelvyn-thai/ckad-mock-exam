#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-03

# Route: scale, find the ReplicaSet without a Deployment owner and remove it,
# record the cause, restart through one new revision, then name the current ReplicaSet.
k -n "$NS" scale deployment image-processor --replicas=5
k -n "$NS" get rs -o 'custom-columns=NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].kind'
k -n "$NS" delete rs image-processor-legacy
k -n "$NS" annotate deployment image-processor kubernetes.io/change-cause="config reload" --overwrite
k -n "$NS" rollout restart deployment image-processor
k -n "$NS" rollout status deployment/image-processor --timeout="${DRILL_WAIT}s"
current_rs=$(k -n "$NS" get rs -l app=image-processor -o jsonpath='{.items[?(@.metadata.annotations.deployment\.kubernetes\.io/revision=="2")].metadata.name}')
printf '%s\n' "$current_rs" > "$WORK/current-rs.txt"
