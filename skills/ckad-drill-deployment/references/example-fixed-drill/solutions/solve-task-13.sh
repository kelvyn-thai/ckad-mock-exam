#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-13

# Route: one JSON patch for strategy, volume, mount and security settings, then the resource setter for the requests.
k -n "$NS" patch deployment image-processor --type=json -p '[
 {"op":"replace","path":"/spec/strategy","value":{"type":"Recreate"}},
 {"op":"replace","path":"/spec/template/spec/volumes","value":[{"name":"data","persistentVolumeClaim":{"claimName":"image-store"}}]},
 {"op":"replace","path":"/spec/template/spec/containers/0/volumeMounts","value":[{"name":"data","mountPath":"/data"}]},
 {"op":"add","path":"/spec/template/spec/securityContext","value":{"runAsUser":1000,"runAsNonRoot":true}},
 {"op":"add","path":"/spec/template/spec/containers/0/securityContext","value":{"allowPrivilegeEscalation":false,"capabilities":{"drop":["ALL"]}}}
]'
k -n "$NS" set resources deployment/image-processor -c processor --requests=cpu=50m,memory=32Mi
k -n "$NS" rollout status deployment/image-processor --timeout="${DRILL_WAIT}s"
