#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-14

# Route: save the Deployment to a file, change the selector, Pod labels, Pod annotation and object label in a local copy,
# then delete and recreate it in one step from that copy.
mkdir -p "$WORK"
k -n "$NS" get deployment frontend -o yaml > "$WORK/f.yaml"
k patch -f "$WORK/f.yaml" --local --type=merge -p '{"metadata":{"labels":{"tier":"edge"}},"spec":{"selector":{"matchLabels":{"tier":"edge"}},"template":{"metadata":{"labels":{"tier":"edge","team":"web"},"annotations":{"release":"r42"}}}}}' -o yaml > "$WORK/f-new.yaml"
k -n "$NS" replace --force -f "$WORK/f-new.yaml"
k -n "$NS" rollout status deployment/frontend --timeout="${DRILL_WAIT}s"
