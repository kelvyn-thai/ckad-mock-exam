#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

# What must not change while repairing: container names, images and commands.
shape=$(k -n "$NS" get deployment frost-relay -o 'jsonpath={range .spec.template.spec.containers[*]}{.name}{.image}{.command}{.args}{end}' | cksum | tr ' ' '-')
k annotate namespace "$NS" "final.example.com/task10-shape=$shape" --overwrite >/dev/null

# Hand over only once both failures are visible.
n=0
until [ "$(k -n "$NS" get pods -l app=frost-relay -o 'jsonpath={range .items[*].status.containerStatuses[*]}{.name}={.restartCount}{"\n"}{end}' 2>/dev/null | grep -cE '^(reader|shipper)=[1-9]')" -ge 2 ]; do
  n=$((n + 1))
  [ "$n" -lt 90 ] || drill_die "frost-relay did not start failing as expected"
  sleep 2
done
