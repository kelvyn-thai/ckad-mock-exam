#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-03

D=image-processor

argv_of() {
  local c a
  c=$(drill_norm "$(drill_cjp "$1" "$2" '.command')")
  a=$(drill_norm "$(drill_cjp "$1" "$2" '.args')")
  drill_norm "$c $a"
}

no_obsolete_pods() {
  [ -z "$(drill_jp pods '{.items[?(@.metadata.labels.app=="image-processor-legacy")].metadata.name}')" ]
}

uid=$(drill_jp deployment/$D '{.metadata.uid}')
[ -n "$uid" ] || uid=missing-uid
rs=$(drill_current_rs $D)
owned=$(drill_jp rs '{range .items[*]}{.metadata.ownerReferences[0].uid}{"\n"}{end}' | grep -c -x -F -- "$uid")

drill_expect_jp "Deployment image-processor runs 5 replicas" deployment/$D '{.spec.replicas}' 5
drill_expect_absent "The ReplicaSet no Deployment manages is gone" rs/image-processor-legacy
drill_expect_eventually "No Pod of the obsolete ReplicaSet is left" 60 no_obsolete_pods
drill_expect_eq "Deployment image-processor is on its second revision" 2 "$(drill_revision $D)"
drill_expect_eq "Container worker still runs busybox:1.36" busybox:1.36 "$(drill_cjp $D worker '.image')"
drill_expect_eq "Container worker keeps its original command" 'sh -c while true; do sleep 30; done' "$(argv_of $D worker)"
drill_expect_eq "Container worker still reads its settings from ConfigMap image-processor-config" image-processor-config "$(drill_cjp $D worker '.envFrom[*].configMapRef.name')"
drill_expect_eq "The ReplicaSet now managing the Pods carries the cause config reload" 'config reload' "$(drill_jp "rs/$rs" '{.metadata.annotations.kubernetes\.io/change-cause}')"
drill_expect_eq "Exactly two ReplicaSets belong to Deployment image-processor" 2 "$owned"
drill_expect_file "current-rs.txt names the ReplicaSet that now manages the Pods" "$WORK/current-rs.txt" "$rs"

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
