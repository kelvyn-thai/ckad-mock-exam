#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-10

# Route: the five corrections (API version, namespace, Pod label, restart policy, numeric port)
# are written into the saved file in one step; a server-side dry run, then create from the file.
mkdir -p "$WORK"
cat > "$WORK/backend.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: backend
  namespace: alder
  labels:
    app: backend
spec:
  replicas: 3
  selector:
    matchLabels:
      app: backend
      tier: api
  template:
    metadata:
      labels:
        app: backend
        tier: api
    spec:
      restartPolicy: Always
      terminationGracePeriodSeconds: 5
      containers:
        - name: api
          image: httpd:2.4-alpine
          ports:
            - containerPort: 80
          resources:
            limits:
              memory: 64Mi
EOF

k -n "$NS" create --dry-run=server -f "$WORK/backend.yaml"
k -n "$NS" apply -f "$WORK/backend.yaml"
k -n "$NS" rollout status deployment/backend --timeout="${DRILL_WAIT}s"
