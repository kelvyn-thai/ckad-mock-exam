#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-18

k -n "$NS" create secret tls spinel-tls --cert="$WORK/certs/library-b.crt" --key="$WORK/certs/library-b.key" >/dev/null
k -n "$NS" apply -f - >/dev/null <<'YAML'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: spinel-front
spec:
  tls:
    - secretName: spinel-tls
      hosts: [books.spinel.test, desk.spinel.test]
  rules:
    - host: books.spinel.test
      http:
        paths:
          - path: /branch-status
            pathType: Exact
            backend: {service: {name: status, port: {name: probe}}}
          - path: /loans
            pathType: Prefix
            backend: {service: {name: loans, port: {name: api}}}
          - path: /
            pathType: Prefix
            backend: {service: {name: catalogue, port: {name: web}}}
    - host: desk.spinel.test
      http:
        paths:
          - path: /
            pathType: Prefix
            backend: {service: {name: desk, port: {name: web}}}
YAML
sleep 5
