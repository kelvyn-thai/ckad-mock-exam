#!/usr/bin/env bash
# Prints the candidate-facing text of one task (or the whole exam). Usage: ./show.sh [<id>]
set -euo pipefail
ROOT=$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)
Q=$ROOT/questions/exam.md
if [ $# -eq 0 ]; then
  cat "$Q"
  exit 0
fi
case "$1" in
  -h | --help)
    echo "Usage: ./show.sh [<id>]   ids: $(awk '/^## task-/ { printf "%s ", $2 }' "$Q")"
    exit 0
    ;;
  task-[0-9][0-9]) ;;
  *)
    echo "ERROR: invalid task id '$1' (use task-NN)" >&2
    exit 1
    ;;
esac
out=$(awk -v id="$1" '/^## / { on = ($2 == id) } on' "$Q")
[ -n "$out" ] || {
  echo "ERROR: unknown task id '$1'" >&2
  exit 1
}
printf '%s\n' "$out"
