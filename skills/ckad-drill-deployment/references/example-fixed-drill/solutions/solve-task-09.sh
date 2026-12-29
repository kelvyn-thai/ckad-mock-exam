#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-09

# Route: all container changes and the new volume in one JSON patch, so they arrive as one revision.
k -n "$NS" patch deployment image-processor --type=json -p '[
 {"op":"remove","path":"/spec/template/spec/containers/0/command"},
 {"op":"replace","path":"/spec/template/spec/containers/0/args","value":["nginx","-g","daemon off; worker_processes 2;"]},
 {"op":"remove","path":"/spec/template/spec/containers/1/args"},
 {"op":"add","path":"/spec/template/spec/containers/1/command","value":["sh","-c","while true; do echo resized >> /scratch/out.log; sleep 5; done"]},
 {"op":"add","path":"/spec/template/spec/containers/1/volumeMounts","value":[{"name":"scratch","mountPath":"/scratch"}]},
 {"op":"add","path":"/spec/template/spec/containers/-","value":{"name":"prefetch","image":"nginx:1.27-alpine","command":["sleep","3600"]}},
 {"op":"add","path":"/spec/template/spec/volumes","value":[{"name":"scratch","emptyDir":{}}]}
]'
k -n "$NS" rollout status deployment/image-processor --timeout="${DRILL_WAIT}s"
