#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-05

# Route: list the history, inspect the target revision, note its number, return to exactly that revision.
k -n "$NS" rollout history deployment/checkout
k -n "$NS" rollout history deployment/checkout --revision=2
echo 2 > "$WORK/revision.txt"
k -n "$NS" rollout undo deployment/checkout --to-revision=2
k -n "$NS" rollout status deployment/checkout --timeout="${DRILL_WAIT}s"
