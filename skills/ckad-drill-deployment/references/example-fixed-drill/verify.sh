#!/usr/bin/env bash
# Grades tasks from live cluster state. Usage: ./verify.sh all|<id>...
set -euo pipefail
. "$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)/scripts/common.sh"

usage() {
  cat <<'EOF'
Usage: ./verify.sh all|<id>...

Checks the live cluster state (and your workdir files) for the listed tasks (all = every task).
Prints PASS or FAIL per check, then RESULT <id> PASS|FAIL|NOT RUN per task and a final TOTAL <passed>/<tasks>.
An argument is required. Task ids are listed in tasks.txt (task-NN or nightmare-NN).

Exit status: 0 every task passed, 1 any task failed or invalid input,
2 NOT RUN (no kubectl, no kube context, cluster unreachable, task not set up).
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

ready=0
(drill_require_tools && drill_require_cluster) || ready=1
export DRILL_CONTEXT="$CTX"

total=0
passed=0
failed=0
notrun=0
first=1
for id in $ids; do
  total=$((total + 1))
  if [ "$ready" -eq 0 ]; then
    [ "$first" -eq 1 ] || printf '\n'
    first=0
  fi
  script=$DRILL_ROOT/scripts/verify-$id.sh
  rc=0
  if [ "$ready" -ne 0 ]; then
    rc=2
  elif [ -f "$script" ]; then
    bash "$script" || rc=$?
  else
    printf 'NOT RUN: there is no Verifier for %s\n' "$id"
    rc=2
  fi
  case "$rc" in
    0)
      result=PASS
      passed=$((passed + 1))
      ;;
    1)
      result=FAIL
      failed=$((failed + 1))
      ;;
    2)
      result='NOT RUN'
      notrun=$((notrun + 1))
      ;;
    *)
      printf 'NOT RUN: the Verifier for %s stopped unexpectedly (status %s)\n' "$id" "$rc"
      result='NOT RUN'
      notrun=$((notrun + 1))
      ;;
  esac
  printf 'RESULT %s %s\n' "$id" "$result"
done

[ "$ready" -ne 0 ] || printf '\n'
printf 'TOTAL %s/%s\n' "$passed" "$total"

if [ "$failed" -gt 0 ]; then
  exit 1
fi
if [ "$notrun" -gt 0 ]; then
  exit 2
fi
exit 0
