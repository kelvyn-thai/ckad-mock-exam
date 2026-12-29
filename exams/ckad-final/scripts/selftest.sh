#!/usr/bin/env bash
# Maintainer self-test against a live cluster. Usage: scripts/selftest.sh [--keep] [all|<id>...]
set -euo pipefail
. "$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)/common.sh"

usage() {
  cat <<'EOF'
Usage: scripts/selftest.sh [--keep] [all|<id>...]

Maintainer check against a live cluster, for every listed task (default: all):
  reset twice, run the Verifier on the starting state (it must fail), run the reference solve
  (it must succeed), run the Verifier again (it must pass), run setup again (it must skip),
  then clean up (unless --keep is given).
Prints SELFTEST <id> OK or SELFTEST <id> FAIL <step> per task, then a summary line.

Exit status: 0 every task OK, 1 any task failed or invalid input, 2 NOT RUN (no cluster).
EOF
}

keep=0
n=$#
while [ "$n" -gt 0 ]; do
  a=$1
  shift
  n=$((n - 1))
  case "$a" in
    --keep) keep=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    -*)
      printf 'ERROR: unknown option %s\n' "$a" >&2
      usage
      exit 1
      ;;
    *) set -- "$@" "$a" ;;
  esac
done

[ $# -gt 0 ] || set -- all
ids=$(drill_resolve_ids "$@") || {
  usage
  exit 1
}

drill_require_tools
drill_require_target
drill_require_cluster
export DRILL_CONTEXT="$CTX"

log=$(mktemp "${TMPDIR:-/tmp}/ckad-drill.XXXXXX")
trap 'rm -f "$log"' EXIT
trap 'exit 130' INT TERM

fail_step=
fail_note=
fail_tail=

note_failure() {
  fail_step=$1
  fail_note=$2
  fail_tail=$(tail -n 12 "$log")
}

# step_status STEP WANT CMD... runs CMD in a subshell and requires exit status WANT.
step_status() {
  local step=$1 want=$2 rc=0
  shift 2
  ("$@") >"$log" 2>&1 || rc=$?
  if [ "$rc" -ne "$want" ]; then
    note_failure "$step" "exit status $rc, wanted $want"
    return 1
  fi
  return 0
}

check_skip() {
  local rc=0 first
  (drill_seed "$1") >"$log" 2>&1 || rc=$?
  first=$(head -n 1 "$log")
  case "$first" in
    SKIP*)
      if [ "$rc" -eq 0 ]; then
        return 0
      fi
      ;;
  esac
  note_failure setup-skip "exit status $rc, first line: ${first:-(empty)}"
  return 1
}

run_task() {
  local id=$1 verifier solve prev_step prev_note prev_tail
  verifier=$DRILL_ROOT/scripts/verify-$id.sh
  solve=$DRILL_ROOT/solutions/solve-$id.sh
  fail_step=
  fail_note=
  fail_tail=
  if ! step_status reset 0 drill_reset "$id"; then
    :
  elif ! step_status reset-again 0 drill_reset "$id"; then
    :
  elif ! step_status verify-start 1 bash "$verifier"; then
    :
  elif ! step_status solve 0 bash "$solve"; then
    :
  elif ! step_status verify-solved 0 bash "$verifier"; then
    :
  elif ! check_skip "$id"; then
    :
  fi
  # CNIs that cannot enforce NetworkPolicy make only
  # task-19's denial checks fail. Report that as XFAIL there; runs with an enforcing CNI
  # set REQUIRE_TASK19=1 and stay strict. The verifier itself never changes.
  xfail=
  if [ "$id" = task-19 ] && [ "$fail_step" = verify-solved ] && [ "${REQUIRE_TASK19:-}" != 1 ]; then
    _fails=$(grep -c '^FAIL' "$log" 2>/dev/null || true)
    _blocked=$(grep '^FAIL' "$log" 2>/dev/null | grep -c 'blocked' || true)
    _allowed_ok=$(grep -c 'PASS  verifier probe:.*allowed client reaches' "$log" 2>/dev/null || true)
    if [ "${_fails:-0}" = 4 ] && [ "$_fails" = "$_blocked" ] && [ "${_allowed_ok:-0}" = 2 ]; then
      xfail=1
      fail_step=
      fail_note=
      fail_tail=
    fi
  fi
  if [ "$keep" -eq 0 ]; then
    prev_step=$fail_step
    prev_note=$fail_note
    prev_tail=$fail_tail
    if ! step_status cleanup 0 drill_cleanup "$id"; then
      if [ -n "$prev_step" ]; then
        fail_step=$prev_step
        fail_note=$prev_note
        fail_tail=$prev_tail
      fi
    fi
  fi
  return 0
}

total=0
okc=0
xfailc=0
bad=
for id in $ids; do
  total=$((total + 1))
  run_task "$id"
  if [ -n "$fail_step" ]; then
    bad="$bad $id"
    printf 'SELFTEST %s FAIL %s\n' "$id" "$fail_step"
    printf '%s\n' "$fail_note" | sed 's/^/  /'
    printf '%s\n' "$fail_tail" | sed 's/^/  | /'
  elif [ -n "$xfail" ]; then
    xfailc=$((xfailc + 1))
    printf 'SELFTEST %s XFAIL (this CNI does not enforce NetworkPolicy denial; run on one that does)\n' "$id"
  elif [ -z "$fail_step" ]; then
    okc=$((okc + 1))
    printf 'SELFTEST %s OK\n' "$id"
  else
    bad="$bad $id"
    printf 'SELFTEST %s FAIL %s\n' "$id" "$fail_step"
    printf '%s\n' "$fail_note" | sed 's/^/  /'
    printf '%s\n' "$fail_tail" | sed 's/^/  | /'
  fi
done

printf 'SELFTEST SUMMARY %s/%s OK, %s XFAIL\n' "$okc" "$total" "$xfailc"
if [ -n "$bad" ]; then
  printf 'SELFTEST FAILED%s\n' "$bad"
  exit 1
fi
exit 0
