#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-15

k -n "$NS" patch deployment/marble-web --type=strategic -p '{
  "spec": {"template": {"spec": {
    "securityContext": {"fsGroup": 10001},
    "volumes": [{"name": "tmp", "emptyDir": {}}, {"name": "cache", "emptyDir": {}}],
    "containers": [{"name": "web", "volumeMounts": [
      {"name": "tmp", "mountPath": "/tmp"},
      {"name": "cache", "mountPath": "/var/cache/nginx"}
    ]}]
  }}}
}' >/dev/null
k -n "$NS" patch deployment/marble-web --type=json -p '[
  {"op":"replace","path":"/spec/template/spec/containers/0/image","value":"nginxinc/nginx-unprivileged:1.27-alpine"},
  {"op":"replace","path":"/spec/template/spec/containers/0/ports","value":[{"containerPort":8080}]},
  {"op":"replace","path":"/spec/template/spec/containers/0/securityContext","value":{
    "allowPrivilegeEscalation": false,
    "runAsNonRoot": true,
    "runAsUser": 10001,
    "privileged": false,
    "capabilities": {"drop": ["ALL"]},
    "seccompProfile": {"type": "RuntimeDefault"},
    "readOnlyRootFilesystem": true
  }}
]' >/dev/null
k -n "$NS" rollout status deployment/marble-web --timeout=300s >/dev/null
