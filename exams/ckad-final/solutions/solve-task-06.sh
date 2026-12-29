#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-06

k -n "$NS" apply -f - >/dev/null <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: kiosk-green
spec:
  replicas: 3
  selector:
    matchLabels: {app: kiosk, track: green}
  template:
    metadata:
      labels: {app: kiosk, track: green}
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: kiosk
          image: busybox:1.36
          command: ["sh", "-c", "mkdir -p /srv && printf 'kiosk %s' \"$KIOSK_VERSION\" > /srv/index.html && exec httpd -f -p 8080 -h /srv"]
          env: [{name: KIOSK_VERSION, value: "4.0"}]
          ports: [{containerPort: 8080, name: http}]
          readinessProbe:
            httpGet: {path: /, port: http}
            periodSeconds: 3
---
apiVersion: v1
kind: Service
metadata:
  name: kiosk-preview
spec:
  selector: {app: kiosk, track: green}
  ports: [{port: 80, targetPort: http}]
YAML
k -n "$NS" rollout status deployment/kiosk-green --timeout=240s >/dev/null
sleep 3
k -n "$NS" exec deployment/kiosk-green -- wget -T 5 -qO- http://kiosk-preview/ >"$WORK/preview.txt"
k -n "$NS" patch service/kiosk --type=merge -p '{"spec":{"selector":{"app":"kiosk","track":"green"}}}' >/dev/null
printf '%s\n' "kubectl -n $NS patch service kiosk --type=merge -p '{\"spec\":{\"selector\":{\"track\":\"blue\"}}}'" >"$WORK/rollback.sh"
sleep 4
