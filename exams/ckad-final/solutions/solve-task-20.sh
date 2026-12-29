#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-20

k -n "$NS" apply -f - >/dev/null <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: lockhouse-peers
spec:
  clusterIP: None
  publishNotReadyAddresses: true
  selector: {app: lockhouse}
  ports:
    - {name: http, port: 8080, targetPort: http}
---
apiVersion: v1
kind: Service
metadata:
  name: lockhouse
spec:
  selector: {app: lockhouse}
  ports:
    - {name: web, port: 80, targetPort: http}
YAML
k -n "$NS" set env deployment/auditor LEDGER_URL=http://lockhouse-2.lockhouse-peers:8080/ledger >/dev/null
k -n "$NS" rollout status deployment/auditor --timeout=180s >/dev/null
