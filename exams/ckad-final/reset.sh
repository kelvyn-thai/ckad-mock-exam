#!/usr/bin/env bash
# Rebuilds the starting state of tasks. Usage: ./reset.sh all|<id>...
set -euo pipefail
. "$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)/scripts/common.sh"

usage() {
  cat <<'EOF'
Usage: ./reset.sh all|<id>...

Throws away your work on the listed tasks (all = every task) and rebuilds their starting state,
including the files in your workdir. An argument is required.
Task ids are listed in tasks.txt (task-NN or nightmare-NN).

Exit status: 0 success, 1 failure or invalid input, 2 NOT RUN (no kubectl, no kube context, cluster unreachable).
EOF
}

[ $# -gt 0 ] || {
  usage
  exit 1
}
case "$1" in
  -h | --help)
    usage
    exit 0
    ;;
esac

ids=$(drill_resolve_ids "$@") || {
  usage
  exit 1
}

drill_require_tools
drill_require_target
drill_require_cluster

count=$(printf '%s\n' "$ids" | awk 'NF' | wc -l | tr -d ' ')
if [ "$count" -eq 1 ]; then
  drill_reset "$ids"
  exit 0
fi

fail=0
todo=
victims=
for id in $ids; do
  ns=$(drill_field "$id" namespace)
  if (drill_ns_guard "$ns"); then
    todo="$todo $id"
    drill_teardown "$id"
    if drill_ns_owned "$ns"; then
      victims="$victims $ns"
    fi
  else
    fail=1
    printf 'FAILED %s  not reset\n' "$id" >&2
  fi
done

if [ -n "$victims" ]; then
  k delete namespace $victims --ignore-not-found --wait=false >/dev/null || drill_die "could not remove the task namespaces"
  for ns in $victims; do
    _drill_wait_ns_gone "$ns" || drill_die "namespace $ns is still being deleted; try again shortly"
  done
fi

for id in $todo; do
  if (drill_seed "$id"); then
    :
  else
    fail=1
    printf 'FAILED %s  not reset\n' "$id" >&2
  fi
done
exit "$fail"
