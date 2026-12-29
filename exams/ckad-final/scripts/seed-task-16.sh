#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

_snap=$(k get crd -o 'jsonpath={range .items[*]}{.metadata.name}={.metadata.uid}:{.metadata.generation}{";"}{end}' 2>/dev/null) || _snap=
k annotate namespace "$NS" "final.example.com/crds-before=${_snap:--}" --overwrite >/dev/null 2>&1 || true
if k get crd crystals.final.example.com >/dev/null 2>&1; then
  drill_die "CustomResourceDefinition crystals.final.example.com already exists; refusing to adopt or overwrite it"
fi
k create -f - >/dev/null <<'EOF'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: crystals.final.example.com
  annotations:
    final.example.com/owner: ckad-final
spec:
  group: final.example.com
  scope: Namespaced
  names:
    plural: crystals
    singular: crystal
    kind: Crystal
  versions:
    - name: v1
      served: true
      storage: true
      schema:
        openAPIV3Schema:
          type: object
          properties:
            spec:
              type: object
              required: ["gem", "carats"]
              properties:
                gem:
                  type: string
                carats:
                  type: integer
                  minimum: 1
                cut:
                  type: string
                origin:
                  type: string
EOF

for _ in $(seq 1 30); do
  k get crd crystals.final.example.com >/dev/null 2>&1 && k api-resources --api-group=final.example.com >/dev/null 2>&1 && break
  sleep 2
done

k -n "$NS" apply -f - >/dev/null <<'EOF'
apiVersion: final.example.com/v1
kind: Crystal
metadata:
  name: pearl-seed-crystal
spec:
  gem: beryl
  carats: 9
  cut: round
  origin: "river-quartz"
EOF
