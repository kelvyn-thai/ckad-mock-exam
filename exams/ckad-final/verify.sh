#!/usr/bin/env bash
# Grades tasks from live cluster state. Usage: ./verify.sh all|<id>...
set -euo pipefail
. "$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)/scripts/common.sh"

usage() {
  cat <<'EOF'
Usage: ./verify.sh all|<id>...

Checks the live cluster state (and your workdir files) for the listed tasks (all = every task).
Prints PASS or FAIL per check, then RESULT <id> PASS|FAIL|NOT RUN and POINTS <id> <p>/5 per task
(5 points per task, proportional to the verifier SCORE, rounded down), and final TOTAL and POINTS lines.
When every task of the exam is graded, a PASS MARK line says whether 66/100 was reached.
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
points=0
vlog=$(mktemp "${TMPDIR:-/tmp}/ckad-final-verify.XXXXXX")
trap 'rm -f "$vlog"' EXIT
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
    bash "$script" >"$vlog" 2>&1 || rc=$?
    cat "$vlog"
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
  tpts=0
  if [ "$rc" -eq 0 ] || [ "$rc" -eq 1 ]; then
    score=$(grep -E '^SCORE [0-9]+/[0-9]+$' "$vlog" 2>/dev/null | tail -n 1) || score=
    if [ -n "$score" ]; then
      sn=${score#SCORE }; sn=${sn%%/*}
      sm=${score##*/}; sm=${sm%%[^0-9]*}
      case "$sn$sm" in
        '' | *[!0-9]*) : ;;
        *) [ "$sm" -gt 0 ] && tpts=$((5 * sn / sm)) ;;
      esac
    fi
  fi
  [ "$tpts" -gt 5 ] && tpts=5
  points=$((points + tpts))
  printf 'POINTS %s %s/5\n' "$id" "$tpts"
done

[ "$ready" -ne 0 ] || printf '\n'
printf 'TOTAL %s/%s\n' "$passed" "$total"
printf 'POINTS %s/%s\n' "$points" "$((total * 5))"
if [ "$notrun" -eq 0 ] && [ "$total" -eq "$(drill_ids | wc -l | tr -d ' ')" ]; then
  mark=REACHED
  [ "$points" -ge 66 ] || mark='NOT REACHED'
  printf 'PASS MARK 66/100 %s\n' "$mark"
fi

if [ "$failed" -gt 0 ]; then
  exit 1
fi
if [ "$notrun" -gt 0 ]; then
  exit 2
fi
exit 0
