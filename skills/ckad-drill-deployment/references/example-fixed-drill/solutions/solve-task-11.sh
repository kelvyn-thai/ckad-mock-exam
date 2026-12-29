#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-11

# Route: all four probe definitions in one strategic patch (one revision), one entry per container.
k -n "$NS" patch deployment frontend -p '{"spec":{"template":{"spec":{"containers":[
 {"name":"web","readinessProbe":{"httpGet":{"path":"/","port":80},"periodSeconds":5,"failureThreshold":3},"livenessProbe":{"tcpSocket":{"port":80},"periodSeconds":10,"initialDelaySeconds":15},"startupProbe":{"httpGet":{"path":"/","port":80},"periodSeconds":5,"failureThreshold":12}},
 {"name":"cache-warmer","livenessProbe":{"exec":{"command":["test","-f","/tmp/warm"]}}}]}}}}'
k -n "$NS" rollout status deployment/frontend --timeout="${DRILL_WAIT}s"
