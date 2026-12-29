#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-10

pod=$(k -n "$NS" get pods -l app=frost-relay -o 'jsonpath={.items[0].metadata.name}')
term=
for _ in $(seq 1 60); do
  term=$(k -n "$NS" get pod "$pod" -o 'jsonpath={range .status.containerStatuses[*]}{.name} {.lastState.terminated.reason} {.lastState.terminated.exitCode}{"\n"}{end}' | grep OOMKilled) && break
  sleep 2
done
printf '%s\n' "$term" >"$WORK/termination.txt"
for _ in $(seq 1 30); do
  k -n "$NS" logs "$pod" -c shipper --previous >"$WORK/previous.log" 2>&1 || true
  k -n "$NS" get events --field-selector "type=Warning,involvedObject.name=$pod" >"$WORK/events.txt" 2>&1 || true
  grep -q 'in use' "$WORK/previous.log" && grep -q BackOff "$WORK/events.txt" && break
  sleep 2
done
k -n "$NS" patch deployment/frost-relay --type=strategic -p '{"spec":{"template":{"spec":{"containers":[
  {"name":"reader","resources":{"limits":{"memory":"96Mi"}}},
  {"name":"shipper","env":[{"name":"STATUS_PORT","value":"9090"}]}]}}}}' >/dev/null
k -n "$NS" rollout status deployment/frost-relay --timeout=240s >/dev/null
