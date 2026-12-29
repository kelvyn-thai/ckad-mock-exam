#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-17

k -n "$NS" patch service/ruby-web --type=merge \
  -p '{"spec":{"selector":{"app":"ruby-web","tier":"web"},"ports":[{"port":80,"targetPort":"http"}]}}' >/dev/null

k -n "$NS" run ruby-check --image=busybox:1.36 --restart=Never --command -- sleep 3600 >/dev/null
k -n "$NS" wait --for=condition=ready pod/ruby-check --timeout=120s >/dev/null
k -n "$NS" exec ruby-check -- sh -c 'wget -qO- http://ruby-web/' >"$WORK/curl.txt" 2>/dev/null
k -n "$NS" exec ruby-check -- sh -c 'wget -S -O /dev/null http://ruby-web/' >"$WORK/headers.txt" 2>&1 || true
k -n "$NS" delete pod/ruby-check --ignore-not-found --wait=false >/dev/null
