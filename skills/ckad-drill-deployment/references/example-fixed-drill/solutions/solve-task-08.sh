#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-08

# Route: one change to the Pod template, written as a single strategic patch:
# both variables become Secret references and the gateway Secret is imported whole.
k -n "$NS" patch deployment payments-api -p '{"spec":{"template":{"spec":{"containers":[{"name":"api","env":[{"name":"DB_PASSWORD","value":null,"valueFrom":{"secretKeyRef":{"name":"payments-db","key":"password"}}},{"name":"DB_USER","value":null,"valueFrom":{"secretKeyRef":{"name":"payments-db","key":"username"}}}],"envFrom":[{"secretRef":{"name":"payments-gateway"}}]}]}}}}'
k -n "$NS" rollout status deployment/payments-api --timeout="${DRILL_WAIT}s"
