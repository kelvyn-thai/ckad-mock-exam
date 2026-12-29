#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-14

D=frontend

uid=$(drill_jp deployment/$D '{.metadata.uid}')

previous_pods_gone() {
  [ -z "$(drill_jp 'pods -l app=frontend,tier!=edge' '{.items[*].metadata.name}')" ]
}

# ReplicaSets labelled app=frontend that do not belong to the current Deployment.
foreign_replicasets() {
  drill_jp 'rs -l app=frontend' '{range .items[*]}{.metadata.name}|{.metadata.ownerReferences[*].uid}{"\n"}{end}' |
    awk -F'|' -v u="$uid" 'NF && (u == "" || index($2, u) == 0) { print $1 }'
}

only_current_replicasets() {
  [ -n "$uid" ] && [ -z "$(foreign_replicasets)" ]
}

drill_expect_exists "Deployment frontend exists in namespace $NS" deployment/$D
drill_expect_jp "Deployment frontend selects its Pods by app=frontend and tier=edge together" deployment/$D '{.spec.selector.matchLabels}' '{"app":"frontend","tier":"edge"}'
drill_expect_eq "Every frontend Pod carries the labels app=frontend, tier=edge and team=web" 'frontend|edge|web' "$(drill_jp deployment/$D '{.spec.template.metadata.labels.app}|{.spec.template.metadata.labels.tier}|{.spec.template.metadata.labels.team}')"
drill_expect_jp "Every frontend Pod carries the annotation release=r42" deployment/$D '{.spec.template.metadata.annotations.release}' r42
drill_expect_jp "The Deployment object itself carries the label tier=edge" deployment/$D '{.metadata.labels.tier}' edge
drill_expect_jp "Deployment frontend runs 3 replicas" deployment/$D '{.spec.replicas}' 3
drill_expect_eventually "No Pod of the previous selection remains" 60 previous_pods_gone
drill_expect_eventually "No ReplicaSet of the previous selection remains" 60 only_current_replicasets
drill_expect_untouched frontend-legacy

drill_expect_rollout_complete $D
drill_report
