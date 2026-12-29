#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

B=$WORK/kustomize/base
P=$WORK/kustomize/overlays/prod
C=$WORK/kustomize/overlays/canary
mkdir -p "$B" "$P" "$C"

cat >"$B/deployment.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: agate-api
  labels:
    app: agate-api
spec:
  replicas: 2
  selector:
    matchLabels:
      app: agate-api
  template:
    metadata:
      labels:
        app: agate-api
    spec:
      containers:
        - name: web
          image: busybox:1.36
          command:
            - sh
            - -c
            - |
              mkdir -p /srv && printf '%s' "$RELEASE" > /srv/index.html && httpd -f -p 80 -h /srv
          env:
            - name: RELEASE
              value: "prod-1"
          ports:
            - containerPort: 80
              name: http
EOF
cat >"$B/kustomization.yaml" <<'EOF'
resources:
  - deployment.yaml
EOF
cat >"$P/kustomization.yaml" <<'EOF'
resources:
  - ../../base
patches:
  - target:
      kind: Deployment
      name: agate-api
    patch: |-
      - op: replace
        path: /spec/template/spec/containers/0/env/0/value
        value: prod-1
EOF
cat >"$C/kustomization.yaml" <<'EOF'
resources:
  - ../../base
nameSuffix: -canary
patches:
  - target:
      kind: Deployment
      name: agate-api
    patch: |-
      - op: replace
        path: /spec/replicas
        value: 1
      - op: replace
        path: /spec/template/spec/containers/0/env/0/value
        value: canary-1
EOF
