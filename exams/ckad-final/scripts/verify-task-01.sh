#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-01
drill_allow_wait 45

j() { drill_jp job/milk-tally "$1"; }
spec() { j "{.spec.template.spec.$1[?(@.name==\"$2\")]$3}"; }
_t01_done() { [ "$(j '{.status.succeeded}')" = 1 ] && [ "$(j '{.status.conditions[?(@.type=="Complete")].status}')" = True ]; }
drill_expect_eventually "Job milk-tally completes" 40 _t01_done
drill_expect_eq "the run needed no failed Pod" "" "$(j '{.status.failed}')"
drill_expect_eq "preparation is the first step and runs to completion" "load-round|" \
  "$(j '{.spec.template.spec.initContainers[0].name}|{.spec.template.spec.initContainers[0].restartPolicy}')"
drill_expect_eq "the clerk is a helper that runs beside the work and stops with it" "Always" "$(spec initContainers rate-clerk .restartPolicy)"
drill_expect_eq "the tally is the Job's only ordinary container" "tally" "$(j '{.spec.template.spec.containers[*].name}')"
# Images and scripts are the ones shipped in the starter.
want=$(k create --dry-run=client -f "$DRILL_ROOT/manifests/task-01--tally-job.yaml" -o 'jsonpath={range .spec.template.spec.containers[*]}{.image}{.command}{"\n"}{end}' 2>/dev/null)
have=$(for c in load-round rate-clerk tally; do
  a=$(spec initContainers $c '.image}{.spec.template.spec.initContainers[?(@.name=="'$c'")].command')
  [ -n "$a" ] || a=$(spec containers $c '.image}{.spec.template.spec.containers[?(@.name=="'$c'")].command')
  printf '%s\n' "$a"
done)
drill_expect_eq "images and commands of the three containers are unchanged" "$want" "$have"
drill_expect_eq "the deliveries are unchanged" "hollowfield,412 brackenridge,268 saltmarsh-end,355" \
  "$(drill_norm "$(drill_jp configmap/milk-round '{.data.deliveries\.csv}')")"
log=$(k -n "$NS" logs job/milk-tally -c tally 2>/dev/null)
drill_expect_eq "the tally printed the night's result" "TALLY litres=1035 cents=48645" "$log"
drill_report
