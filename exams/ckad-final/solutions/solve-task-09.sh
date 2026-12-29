#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-09

k -n "$NS" patch deployment/audio-guide --type=strategic -p '{"spec":{"template":{"spec":{"containers":[{"name":"player",
  "startupProbe":{"httpGet":{"path":"/tour/ping","port":"tour"},"periodSeconds":3,"failureThreshold":30},
  "readinessProbe":{"httpGet":{"path":"/tour/ping","port":"tour"}},
  "livenessProbe":{"httpGet":{"path":"/tour/ping","port":"tour"}}}]}}}}' >/dev/null
k -n "$NS" rollout status deployment/audio-guide --timeout=300s >/dev/null
