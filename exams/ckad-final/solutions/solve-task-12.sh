#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-12

k -n "$NS" patch deployment/ivory-web --type=json -p '[
  {"op":"replace","path":"/spec/template/spec/containers/0/env/0/valueFrom/configMapKeyRef/key","value":"greeting"},
  {"op":"replace","path":"/spec/template/spec/containers/0/env/1/valueFrom/secretKeyRef/key","value":"token"}
]' >/dev/null
k -n "$NS" rollout status deployment/ivory-web --timeout=300s >/dev/null

k -n "$NS" run ivory-check --rm -i --restart=Never --image=busybox:1.36 \
  --command -- sh -c 'wget -qO- http://ivory-web/' 2>/dev/null | sed 's/pod ".*" deleted from .* namespace$//' >"$WORK/curl.txt"
