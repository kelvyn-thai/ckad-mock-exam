#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-02

D=frontend

argv_of() {
  local c a
  c=$(drill_norm "$(drill_cjp "$1" "$2" '.command')")
  a=$(drill_norm "$(drill_cjp "$1" "$2" '.args')")
  drill_norm "$c $a"
}

drill_expect_file "containers.txt lists the container names in definition order" "$WORK/containers.txt" $'http\nlog-shipper'
drill_expect_eq "Deployment frontend still has the containers http and log-shipper in that order" "http log-shipper" "$(drill_jp deployment/$D '{.spec.template.spec.containers[*].name}')"
drill_expect_eq "Container http runs nginx:1.27-alpine" nginx:1.27-alpine "$(drill_cjp $D http '.image')"
drill_expect_eq "Container http pulls its image from the registry every time it starts" Always "$(drill_cjp $D http '.imagePullPolicy')"
drill_expect_eq "Container log-shipper still runs busybox:1.36" busybox:1.36 "$(drill_cjp $D log-shipper '.image')"
drill_expect_eq "Container log-shipper keeps its pull behaviour" IfNotPresent "$(drill_cjp $D log-shipper '.imagePullPolicy')"
drill_expect_eq "Container log-shipper keeps its original command" 'sh -c while true; do sleep 30; done' "$(argv_of $D log-shipper)"
drill_expect_file "images.txt lists each container with its image in definition order" "$WORK/images.txt" $'http=nginx:1.27-alpine\nlog-shipper=busybox:1.36'

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
