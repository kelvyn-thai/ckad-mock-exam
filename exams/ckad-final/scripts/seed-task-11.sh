#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

mkdir -p "$WORK/starter"
cat >"$WORK/starter/ingress.yaml" <<'EOF'
apiVersion: extensions/v1beta1
kind: Ingress
metadata:
  name: amber-ing
spec:
  rules:
    - host: amber.final.test
      http:
        paths:
          - path: /
            backend:
              serviceName: amber-web
              servicePort: 80
EOF
cat >"$WORK/starter/batch.yaml" <<'EOF'
apiVersion: apps/v1beta2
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
