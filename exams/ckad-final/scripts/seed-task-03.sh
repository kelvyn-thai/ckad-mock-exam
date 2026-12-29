#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

# Put last season's standings on the claim once the Pod has it mounted.
n=0
until k -n "$NS" exec deployment/race-desk -c timing -- sh -c "printf 'boat,points\nKittiwake,41\nMarlin,37\nSandpiper,29\n' >/data/season.csv" >/dev/null 2>&1; do
  n=$((n + 1))
  [ "$n" -lt 120 ] || drill_die "race-desk did not start"
  sleep 2
done
uid=$(k -n "$NS" get pvc race-data -o 'jsonpath={.metadata.uid}')
k annotate namespace "$NS" "final.example.com/task03-claim=$uid" --overwrite >/dev/null

# What must not change: the commands and the whole archivist container.
shape=$({
  for c in timing marshal noticeboard; do
    k -n "$NS" get deployment race-desk -o "jsonpath={.spec.template.spec.containers[?(@.name==\"$c\")].command}{.spec.template.spec.containers[?(@.name==\"$c\")].args}" 2>/dev/null
    echo
  done
  k -n "$NS" get deployment race-desk -o 'jsonpath={.spec.template.spec.containers[?(@.name=="archivist")]}' 2>/dev/null
} | cksum | tr ' ' '-')
k annotate namespace "$NS" "final.example.com/task03-shape=$shape" --overwrite >/dev/null
