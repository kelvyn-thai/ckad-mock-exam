#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-02

# Route: record container names, one strategic patch for image and pull policy, record images after the rollout.
k -n "$NS" get deployment frontend -o jsonpath='{range .spec.template.spec.containers[*]}{.name}{"\n"}{end}' > "$WORK/containers.txt"
k -n "$NS" patch deployment frontend -p '{"spec":{"template":{"spec":{"containers":[{"name":"http","image":"nginx:1.27-alpine","imagePullPolicy":"Always"}]}}}}'
k -n "$NS" rollout status deployment/frontend --timeout="${DRILL_WAIT}s"
k -n "$NS" get deployment frontend -o jsonpath='{range .spec.template.spec.containers[*]}{.name}={.image}{"\n"}{end}' > "$WORK/images.txt"
