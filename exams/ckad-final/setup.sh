#!/usr/bin/env bash
# Prepares the Drill environment. Usage: ./setup.sh [all|<id>...]
set -euo pipefail
. "$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)/scripts/common.sh"

usage() {
  cat <<'EOF'
Usage: ./setup.sh [all|<id>...]

Prepares the Drill environment for the listed tasks; with no argument every task is prepared.
Task ids are listed in tasks.txt (task-NN or nightmare-NN).
A task that is already set up is left exactly as it is; ./reset.sh <id> restores its starting state.

Exit status: 0 success, 1 failure or invalid input, 2 NOT RUN (no kubectl, no kube context, cluster unreachable).
EOF
}

case "${1:-}" in
  -h | --help)
    usage
    exit 0
    ;;
esac

[ $# -gt 0 ] || set -- all
ids=$(drill_resolve_ids "$@") || {
  usage
  exit 1
}

drill_require_tools
drill_require_target
drill_require_cluster

fail=0
for id in $ids; do
  if (drill_require "$(drill_field "$id" needs)" "$id" && drill_seed "$id"); then
    :
  else
    fail=1
    printf 'FAILED %s  not set up\n' "$id" >&2
  fi
done
exit "$fail"
