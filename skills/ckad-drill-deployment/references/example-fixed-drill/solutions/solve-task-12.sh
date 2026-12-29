#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-12

# Route: volumes and mounts of the Pods rewritten in one JSON patch (one revision):
# the content volume points at the existing ConfigMap, the certificate volume lists only the certificate key,
# and a throwaway volume provides the cache directory.
k -n "$NS" patch deployment checkout --type=json -p '[
 {"op":"replace","path":"/spec/template/spec/volumes","value":[
  {"name":"pages","configMap":{"name":"checkout-html"}},
  {"name":"tls","secret":{"secretName":"checkout-tls","items":[{"key":"tls.crt","path":"tls.crt"}]}},
  {"name":"cache","emptyDir":{}}]},
 {"op":"replace","path":"/spec/template/spec/containers/0/volumeMounts","value":[
  {"name":"pages","mountPath":"/usr/share/nginx/html","readOnly":true},
  {"name":"tls","mountPath":"/etc/checkout/tls","readOnly":true},
  {"name":"cache","mountPath":"/var/cache/checkout"}]}
]'
k -n "$NS" rollout status deployment/checkout --timeout="${DRILL_WAIT}s"
