#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-05

# rollout history --revision=N shows revision 2 carries the signed-off table; a held Deployment cannot be rolled back.
k -n "$NS" rollout resume deployment/tariff-api >/dev/null
k -n "$NS" rollout undo deployment/tariff-api --to-revision=2 >/dev/null
k -n "$NS" patch deployment/tariff-api --type=merge \
  -p '{"spec":{"progressDeadlineSeconds":45}}' >/dev/null
k -n "$NS" rollout status deployment/tariff-api --timeout=240s >/dev/null
