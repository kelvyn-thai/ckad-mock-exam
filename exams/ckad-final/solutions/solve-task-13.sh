#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-13

k -n "$NS" apply -f - >/dev/null <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: slate-config-role
rules:
  - apiGroups: [""]
    resources: ["configmaps"]
    verbs: ["list", "watch"]
  - apiGroups: [""]
    resources: ["configmaps"]
    resourceNames: ["slate-config"]
    verbs: ["get"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: slate-config-binding
subjects:
  - kind: ServiceAccount
    name: slate-reader
roleRef:
  kind: Role
  name: slate-config-role
  apiGroup: rbac.authorization.k8s.io
EOF
