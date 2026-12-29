#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-19

k -n "$NS" apply -f - >/dev/null <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: basalt-guard
spec:
  podSelector:
    matchLabels:
      app: basalt-web
  policyTypes:
    - Ingress
    - Egress
  ingress:
    - from:
        - podSelector:
            matchLabels:
              client: allowed
        - namespaceSelector:
            matchLabels:
              kubernetes.io/metadata.name: basalt-src
          podSelector:
            matchLabels:
              client: allowed
      ports:
        - protocol: TCP
          port: 80
  egress:
    - to:
        - namespaceSelector:
            matchLabels:
              kubernetes.io/metadata.name: kube-system
          podSelector:
            matchLabels:
              k8s-app: kube-dns
      ports:
        - protocol: UDP
          port: 53
        - protocol: TCP
          port: 53
EOF
sleep 5

probe() { # ns pod outfile
  local out
  out=$(k -n "$1" exec "$2" -- sh -c 'wget -T 5 -qO- http://basalt-web.basalt.svc.cluster.local/ 2>/dev/null' 2>/dev/null) || out=
  if [ -n "$out" ]; then
    printf '%s' "$out" >"$3"
  else
    printf 'blocked' >"$3"
  fi
}
probe "$NS" local-allowed "$WORK/local-allowed.txt"
probe "$NS" local-denied "$WORK/local-denied.txt"
probe basalt-src src-allowed "$WORK/src-allowed.txt"
probe basalt-src src-denied "$WORK/src-denied.txt"
