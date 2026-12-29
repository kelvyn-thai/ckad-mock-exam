#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-03

k -n "$NS" patch deployment/race-desk --type=json -p '[
 {"op":"add","path":"/spec/template/spec/volumes/-","value":{"name":"scratch","emptyDir":{"sizeLimit":"32Mi"}}},
 {"op":"add","path":"/spec/template/spec/containers/0/volumeMounts/0/subPath","value":"timing"},
 {"op":"add","path":"/spec/template/spec/containers/1/volumeMounts/0/subPath","value":"marshal"},
 {"op":"replace","path":"/spec/template/spec/containers/2/volumeMounts","value":[
   {"name":"data","mountPath":"/feeds/timing","subPath":"timing","readOnly":true},
   {"name":"data","mountPath":"/feeds/marshal","subPath":"marshal","readOnly":true},
   {"name":"scratch","mountPath":"/scratch"}]}]' >/dev/null
k -n "$NS" rollout status deployment/race-desk --timeout=240s >/dev/null
