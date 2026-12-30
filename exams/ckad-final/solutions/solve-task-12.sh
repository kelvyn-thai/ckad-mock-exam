#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-12

k -n "$NS" patch deployment/ivory-web --type=json -p '[
  {"op":"replace","path":"/spec/template/spec/containers/0/env/0/valueFrom/configMapKeyRef/key","value":"greeting"},
  {"op":"replace","path":"/spec/template/spec/containers/0/env/1/valueFrom/secretKeyRef/key","value":"token"}
]' >/dev/null
k -n "$NS" rollout status deployment/ivory-web --timeout=300s >/dev/null

# Not "run --rm -i": kubectl can print a short-lived Pod's output twice.
k -n "$NS" run ivory-check --restart=Never --image=busybox:1.36 \
  --command -- sh -c 'wget -qO- http://ivory-web/' >/dev/null
k -n "$NS" wait pod/ivory-check --for=jsonpath='{.status.phase}'=Succeeded --timeout=120s >/dev/null
k -n "$NS" logs ivory-check >"$WORK/curl.txt"
k -n "$NS" delete pod ivory-check >/dev/null
