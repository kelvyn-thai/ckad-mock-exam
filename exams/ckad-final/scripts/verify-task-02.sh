#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-02

J=job/tide-crunch
drill_expect_jp "batch Job gives every shard its own completion index" "$J" '{.spec.completionMode}' "Indexed"
drill_expect_jp "six shards" "$J" '{.spec.completions}' "6"
drill_expect_jp "three shards at a time" "$J" '{.spec.parallelism}' "3"
_t02_done() {
  [ "$(drill_jp "$J" '{.status.succeeded}|{.status.completedIndexes}')" = "6|0-5" ]
}
drill_expect_eventually "all six shards succeeded" 10 _t02_done
_t02_logs() {
  local rows pod idx i=0 name
  rows=$(k -n "$NS" get pods -l job-name=tide-crunch --field-selector=status.phase=Succeeded \
    -o 'jsonpath={range .items[*]}{.metadata.name} {.metadata.annotations.batch\.kubernetes\.io/job-completion-index}{"\n"}{end}' 2>/dev/null)
  for name in kelp-point gannet-rock mussel-bank heron-slip pilot-steps lantern-quay; do
    pod=$(printf '%s\n' "$rows" | awk -v i="$i" '$2 == i && !done { print $1; done = 1 }')
    [ -n "$pod" ] || return 1
    k -n "$NS" logs "$pod" 2>/dev/null | grep -Fx "shard $i station $name" >/dev/null || return 1
    i=$((i + 1))
  done
}
drill_expect_eventually "every shard reported its own station" 10 _t02_logs
drill_expect_jp "failed workers are replaced, not restarted in place" "$J" '{.spec.template.spec.restartPolicy}' "Never"
drill_expect_jp "failure budget is 4" "$J" '{.spec.backoffLimit}' "4"
drill_expect_jp "Job is cut off after 5 minutes" "$J" '{.spec.activeDeadlineSeconds}' "300"
rules=$(drill_jp "$J" '{range .spec.podFailurePolicy.rules[*]}{.action}|{.onExitCodes.operator}|{.onExitCodes.values[*]}|{.onPodConditions[*].type}{"\n"}{end}')
drill_expect_match "exit status 42 fails the whole Job" '^FailJob\|In\|42\|$' "$rules"
drill_expect_match "disruptions do not count against the budget" '^Ignore\|\|\|DisruptionTarget$' "$rules"

C=cronjob/tide-digest
sched=$(drill_jp "$C" '{.spec.schedule}' | tr '[:upper:]' '[:lower:]')
drill_expect_match "digest timetable is 06:40 and 18:40, Monday to Saturday" \
  '^40 (6,18|06,18|18,6|6-18/12) \* \* (1-6|mon-sat|1,2,3,4,5,6)$' "$sched"
drill_expect_jp "timetable is read in Lisbon time" "$C" '{.spec.timeZone}' "Europe/Lisbon"
drill_expect_eq "timetable is active" "false" "$(drill_jp "$C" '{.spec.suspend}')"
drill_expect_jp "a newer run replaces one still going" "$C" '{.spec.concurrencyPolicy}' "Replace"
drill_expect_jp "a late run may start within 10 minutes" "$C" '{.spec.startingDeadlineSeconds}' "600"
drill_expect_eq "keeps 2 successful and 4 failed runs" "2 4" \
  "$(drill_jp "$C" '{.spec.successfulJobsHistoryLimit} {.spec.failedJobsHistoryLimit}')"

B=job/tide-digest-backfill
_t02_backfill() {
  [ "$(drill_jp "$B" '{.status.succeeded}')" = 1 ] &&
    k -n "$NS" logs "$B" 2>/dev/null | grep -Fx 'tide digest ready' >/dev/null
}
drill_expect_eventually "backfill run succeeded and printed the digest line" 10 _t02_backfill
want=$(drill_jp "$C" '{range .spec.jobTemplate.spec.template.spec.containers[*]}{.image}{.command}{.args}{end}')
have=$(drill_jp "$B" '{range .spec.template.spec.containers[*]}{.image}{.command}{.args}{end}')
drill_expect_eq "backfill runs what the CronJob runs" "${want:-a CronJob to copy}" "$have"
drill_report
