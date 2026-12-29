#!/usr/bin/env bash
# Removes what setup created. Usage: ./cleanup.sh [all|<id>...]
set -euo pipefail
. "$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)/scripts/common.sh"

usage() {
  cat <<'EOF'
Usage: ./cleanup.sh [all|<id>...]

Removes the Drill environment of the listed tasks; with no argument (or all) it removes every namespace
labelled as owned by this skill and every workdir carrying this skill's marker, including leftovers.
Anything this skill does not own is never touched.
Task ids are listed in tasks.txt (task-NN or nightmare-NN).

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

everything=0
for a in "$@"; do
  case "$a" in
    all) everything=1 ;;
  esac
done

drill_require_tools
drill_require_target
drill_require_cluster

fail=0
removed=0

if [ "$everything" -eq 0 ]; then
  for id in $ids; do
    if (drill_cleanup "$id"); then
      :
    else
      fail=1
      printf 'FAILED %s  not cleaned up\n' "$id" >&2
    fi
  done
  exit "$fail"
fi

for id in $(drill_ids); do
  drill_teardown "$id"
done

selector="$DRILL_OWNER_LABEL=$DRILL_SKILL"
names=$(k get namespace -l "$selector" -o 'jsonpath={range .items[*]}{.metadata.name}{"\n"}{end}' 2>/dev/null) || drill_die "could not list the namespaces labelled $selector"
if [ -n "$names" ]; then
  if k delete namespace -l "$selector" --ignore-not-found --wait=false >/dev/null; then
    for ns in $names; do
      if _drill_wait_ns_gone "$ns"; then
        removed=$((removed + 1))
        printf 'CLEAN  namespace %s\n' "$ns"
      else
        fail=1
        printf 'ERROR: namespace %s is still being deleted; run ./cleanup.sh again shortly\n' "$ns" >&2
      fi
    done
  else
    fail=1
    printf 'ERROR: could not remove the namespaces labelled %s\n' "$selector" >&2
  fi
fi

if [ -n "${HOME:-}" ] && [ -d "$DRILL_WORK_BASE" ] && [ ! -L "$DRILL_WORK_BASE" ]; then
  for w in "$DRILL_WORK_BASE"/*; do
    [ -d "$w" ] || continue
    if _drill_workdir_remove "$w"; then
      removed=$((removed + 1))
      printf 'CLEAN  workdir %s\n' "$w"
    else
      printf 'NOTE   %s was not created by this skill and was left in place\n' "$w"
    fi
  done
  rmdir "$DRILL_WORK_BASE" 2>/dev/null || true
fi

if [ "$removed" -eq 0 ] && [ "$fail" -eq 0 ]; then
  printf 'CLEAN  nothing to remove\n'
fi
exit "$fail"
