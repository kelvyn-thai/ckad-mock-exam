#!/usr/bin/env bash
# SETUP ONLY: ledger-sync cannot read its batch ConfigMaps with its own identity.
# Run: bash setup.sh
set -euo pipefail
command -v kubectl >/dev/null || { echo 'Setup requires kubectl.' >&2; exit 1; }
command -v jq >/dev/null || { echo 'Setup requires jq.' >&2; exit 1; }
echo "Setting up in context: $(kubectl config current-context)"
kubectl auth can-i impersonate serviceaccounts -q || { echo 'Setup needs impersonation rights (cluster-admin practice cluster).' >&2; exit 1; }

LAB=nightmare-ledger
for ns in ledger-ops ledger-shadow; do
  if kubectl get namespaces -o name | grep -qx "namespace/$ns"; then
    echo "Namespace $ns already exists. Stopped without deleting anything." >&2
    exit 1
  fi
done

# Shared pieces; $1 namespace, $2 Role apiGroup, $3 RoleBinding subject ns,
# $4 Deployment serviceAccountName, $5 SA automount.
seed() {
cat <<YAML
apiVersion: v1
kind: Namespace
metadata:
  name: $1
  labels:
    ckad-mock-exam/lab: $LAB
---
apiVersion: v1
kind: ServiceAccount
metadata:
  name: ledger-sync
  namespace: $1
automountServiceAccountToken: $5
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: batch-2026-q4
  namespace: $1
  labels:
    ledger: batch
data:
  rows: "1842"
---
apiVersion: v1
kind: Secret
metadata:
  name: ledger-db
  namespace: $1
stringData:
  password: practice-only
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: configmap-reader
  namespace: $1
rules:
- apiGroups: ["$2"]
  resources: ["configmaps"]
  verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: ledger-sync-read
  namespace: $1
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: configmap-reader
subjects:
- kind: ServiceAccount
  name: ledger-sync
  namespace: $3
---
apiVersion: v1
kind: ServiceAccount
metadata:
  name: ops-admin
  namespace: $1
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: ops-admin-edit
  namespace: $1
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: edit
subjects:
- kind: ServiceAccount
  name: ops-admin
  namespace: $1
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ledger-sync
  namespace: $1
spec:
  replicas: 1
  selector:
    matchLabels:
      app: ledger-sync
  template:
    metadata:
      labels:
        app: ledger-sync
      annotations:
        linkerd.io/inject: disabled
    spec:
      serviceAccountName: $4
      containers:
      - name: sync
        image: curlimages/curl:8.12.1
        env:
        - name: NS
          valueFrom:
            fieldRef:
              fieldPath: metadata.namespace
        command:
        - sh
        - -c
        - |
          SA=/var/run/secrets/kubernetes.io/serviceaccount
          while true; do
            if [ -r "\$SA/token" ]; then
              code=\$(curl -s -o /tmp/out -w '%{http_code}' --cacert "\$SA/ca.crt" \\
                -H "Authorization: Bearer \$(cat "\$SA/token")" \\
                "https://kubernetes.default.svc/api/v1/namespaces/\$NS/configmaps?labelSelector=ledger%3Dbatch")
              if [ "\$code" = 200 ]; then echo "SYNC OK \$(date)"; touch /tmp/ready
              else echo "SYNC FAIL http \$code"; rm -f /tmp/ready; fi
            else echo "SYNC FAIL no token"; rm -f /tmp/ready; fi
            sleep 5
          done
        readinessProbe:
          exec:
            command: ["test", "-f", "/tmp/ready"]
          periodSeconds: 5
        resources:
          requests:
            cpu: 5m
            memory: 8Mi
          limits:
            memory: 32Mi
YAML
}

# Look-alike: healthy. Incident: SA name typo, automount off, wrong apiGroup, binding subject in wrong ns.
{ seed ledger-shadow "" ledger-shadow ledger-sync true; echo '---'; seed ledger-ops v1 ledger-shadow ledgersync false; } | kubectl create -f -

kubectl -n ledger-shadow rollout status deployment/ledger-sync --timeout=180s
for _ in $(seq 1 12); do
  kubectl -n ledger-shadow logs deploy/ledger-sync --tail=1 2>/dev/null | grep -q 'SYNC OK' && break
  sleep 5
done
kubectl -n ledger-shadow logs deploy/ledger-sync --tail=1 | grep -q 'SYNC OK' || { echo 'Look-alike workload is not healthy; inspect cluster DNS/API reachability.' >&2; exit 1; }

sleep 5
if [ "$(kubectl -n ledger-ops get pods -l app=ledger-sync -o json | jq '.items|length')" != 0 ] \
   || kubectl auth can-i list configmaps -n ledger-ops --as=system:serviceaccount:ledger-ops:ledger-sync -q; then
  echo 'Unexpected: the incident does not reproduce. Stop and inspect lab setup.' >&2
  exit 1
fi
echo
echo 'NIGHTMARE LEDGER LAB READY. Read task.md and start a 22-minute timer.'
