#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task nightmare-03

# Route: find why the Pods stay Pending, scale down, change everything that has no setter in one
# JSON patch (node selection, toleration, preference, limits only, security of container metrics),
# then set the missing variable for container metrics and wait for the rollout.
k -n "$NS" describe pod -l app=backend
k -n "$NS" scale deployment/backend --replicas=2
k -n "$NS" patch deployment backend --type=json -p '[
 {"op":"replace","path":"/spec/template/spec/nodeSelector","value":{"kubernetes.io/os":"linux"}},
 {"op":"replace","path":"/spec/template/spec/tolerations","value":[{"key":"dedicated","operator":"Equal","value":"backend","effect":"NoSchedule"}]},
 {"op":"add","path":"/spec/template/spec/affinity","value":{"nodeAffinity":{"preferredDuringSchedulingIgnoredDuringExecution":[{"weight":50,"preference":{"matchExpressions":[{"key":"zone-tier","operator":"In","values":["gold"]}]}}]}}},
 {"op":"replace","path":"/spec/template/spec/containers/0/resources","value":{"limits":{"cpu":"100m","memory":"128Mi"}}},
 {"op":"add","path":"/spec/template/spec/containers/1/securityContext","value":{"runAsUser":65534,"runAsNonRoot":true,"allowPrivilegeEscalation":false,"capabilities":{"drop":["ALL"]}}}
]'
k -n "$NS" set env deployment/backend -c metrics METRICS_TARGET=backend-cache.walnut.svc.cluster.local:9100
k -n "$NS" rollout status deployment/backend --timeout="${DRILL_WAIT}s"
