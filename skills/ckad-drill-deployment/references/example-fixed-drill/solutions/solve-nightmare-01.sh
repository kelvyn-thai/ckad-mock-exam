#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task nightmare-01

# Route: list the variables of container api, store the current password in a Secret, pause so every
# change lands in one revision, use the setters for image, replicas, environment and resources (always
# with -c api), then one patch for what has no setter (strategy percentages, readiness check, ConfigMap
# mount, Pod label), then resume and wait.
k -n "$NS" set env deployment/payments-api -c api --list
k -n "$NS" create secret generic payments-api-db --from-literal=db-password=Pa55-laurel
k -n "$NS" rollout pause deployment/payments-api
k -n "$NS" set image deployment/payments-api api=nginx:1.27-alpine
k -n "$NS" scale deployment/payments-api --replicas=4
k -n "$NS" set env deployment/payments-api -c api GATEWAY_V1_URL- GATEWAY_V1_TIMEOUT-
k -n "$NS" set env deployment/payments-api -c api --from=secret/payments-api-db --keys=db-password
k -n "$NS" set resources deployment/payments-api -c api --requests=cpu=50m,memory=64Mi --limits=cpu=200m,memory=128Mi
k -n "$NS" patch deployment payments-api -p '{"spec":{"strategy":{"rollingUpdate":{"maxUnavailable":"25%","maxSurge":"50%"}},"template":{"metadata":{"labels":{"version":"v2"}},"spec":{"volumes":[{"name":"conf","configMap":{"name":"payments-api-conf"}}],"containers":[{"name":"api","readinessProbe":{"httpGet":{"path":"/","port":80}},"volumeMounts":[{"name":"conf","mountPath":"/etc/payments","readOnly":true}]}]}}}}'
k -n "$NS" rollout resume deployment/payments-api
k -n "$NS" rollout status deployment/payments-api --timeout="${DRILL_WAIT}s"
