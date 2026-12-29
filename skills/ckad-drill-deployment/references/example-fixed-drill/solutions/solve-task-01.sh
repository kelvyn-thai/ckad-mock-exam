#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-01

# Route: generated skeleton (two images, 3 replicas, port 80) adjusted into the final manifest,
# written here in one step instead of hand changes; then create from the saved file.
mkdir -p "$WORK"
cat > "$WORK/catalog.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: catalog
  namespace: maple
  labels:
    app: catalog
    team: catalog
spec:
  replicas: 3
  selector:
    matchLabels:
      app: catalog
  template:
    metadata:
      labels:
        app: catalog
        tier: storefront
    spec:
      containers:
        - name: web
          image: nginx:1.27-alpine
          ports:
            - containerPort: 80
        - name: sync
          image: busybox:1.36
          command: ["sleep", "3600"]
EOF

k -n "$NS" create -f "$WORK/catalog.yaml"
k -n "$NS" rollout status deployment/catalog --timeout="${DRILL_WAIT}s"
