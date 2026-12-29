#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-14

k -n "$NS" apply -f - >/dev/null <<'EOF'
apiVersion: v1
kind: ResourceQuota
metadata:
  name: flint-quota
spec:
  hard:
    requests.cpu: "1200m"
    requests.memory: "1Gi"
    pods: "6"
---
apiVersion: v1
kind: LimitRange
metadata:
  name: flint-limits
spec:
  limits:
    - type: Container
      default:
        cpu: "200m"
        memory: "128Mi"
      defaultRequest:
        cpu: "100m"
        memory: "64Mi"
      max:
        cpu: "500m"
        memory: "256Mi"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: flint-api
  labels:
    app: flint-api
spec:
  replicas: 3
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  selector:
    matchLabels:
      app: flint-api
  template:
    metadata:
      labels:
        app: flint-api
    spec:
      containers:
        - name: api
          image: busybox:1.36
          command: ["sh", "-c", "sleep 3600"]
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: flint-api
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: flint-api
  minReplicas: 2
  maxReplicas: 4
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 60
EOF
k -n "$NS" rollout status deployment/flint-api --timeout=300s >/dev/null
