#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

C=$WORK/chart
mkdir -p "$C/templates"
cat >"$C/Chart.yaml" <<'EOF'
apiVersion: v2
name: beryl-web
version: 0.2.0
appVersion: "1.36"
EOF
cat >"$C/values.yaml" <<'EOF'
image:
  repository: busybox
  tag: "1.35"
replicaCount: 1
pinned: ""
EOF
cat >"$C/templates/deployment.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: beryl-web
  labels:
    app: beryl-web
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      app: beryl-web
  template:
    metadata:
      labels:
        app: beryl-web
    spec:
      containers:
        - name: web
          image: {{ .Values.image.repository }}:{{ .Values.image.tag }}
          command: ["sh", "-c", "sleep 3600"]
          env:
            - name: PINNED
              value: {{ .Values.pinned | quote }}
EOF

helm -n "$NS" install beryl-web "$C" --set pinned=keep-me >/dev/null
k -n "$NS" rollout status deployment/beryl-web --timeout=300s >/dev/null 2>&1 || true
