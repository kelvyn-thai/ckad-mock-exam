#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-01

# load-round and rate-clerk move to initContainers; the clerk restarts Always and gates on its ready file.
awk '
  /^      containers:$/ { print "      initContainers:"; next }
  /^        - name: rate-clerk$/ { print; print "          restartPolicy: Always"; print "          startupProbe:"; print "            exec:"; print "              command: [\"test\", \"-f\", \"/desk/clerk.ready\"]"; print "            periodSeconds: 1"; print "            failureThreshold: 30"; next }
  /^        - name: tally$/ { print "      containers:" }
  { print }
' "$WORK/tally-job.yaml" >"$WORK/tally-job.fixed.yaml"
k -n "$NS" delete job milk-tally --ignore-not-found >/dev/null
k -n "$NS" create -f "$WORK/tally-job.fixed.yaml" >/dev/null
k -n "$NS" wait --for=condition=complete job/milk-tally --timeout=120s >/dev/null
