#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-11

cat >"$WORK/starter/ingress.yaml" <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: amber-ing
spec:
  rules:
    - host: amber.final.test
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: amber-web
                port:
                  number: 80
EOF
cat >"$WORK/starter/batch.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: amber-batch
spec:
  replicas: 1
  selector:
    matchLabels:
      app: amber-batch
  template:
    metadata:
      labels:
        app: amber-batch
    spec:
      containers:
        - name: worker
          image: busybox:1.36
          command: ["sleep", "3600"]
EOF
k -n "$NS" apply -f "$WORK/starter/ingress.yaml" -f "$WORK/starter/batch.yaml" >/dev/null
k -n "$NS" rollout status deployment/amber-batch --timeout=300s >/dev/null

k -n "$NS" top pods >"$WORK/top.txt" 2>/dev/null || k top pods -A >"$WORK/top.txt"
k -n "$NS" describe deployment amber-web >"$WORK/describe.txt"
k -n "$NS" get pods -o 'custom-columns=NAME:.metadata.name,READY:.status.containerStatuses[0].ready,RESTARTS:.status.containerStatuses[0].restartCount' >"$WORK/custom-columns.txt"
k -n "$NS" get deployment amber-web -o 'jsonpath={.spec.template.spec.containers[0].image}' >"$WORK/image.txt"
