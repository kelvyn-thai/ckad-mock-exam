#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-16

k -n "$NS" apply -f - >/dev/null <<'EOF'
apiVersion: final.example.com/v1
kind: Crystal
metadata:
  name: pearl-main
spec:
  gem: opal
  carats: 7
  cut: oval
  origin: "lake-topaz"
EOF
k -n "$NS" patch crystal/pearl-seed-crystal --type=merge -p '{"spec":{"carats":3}}' >/dev/null
k -n "$NS" get crystal/pearl-main -o 'jsonpath={.spec.carats}' >"$WORK/carats.txt"
