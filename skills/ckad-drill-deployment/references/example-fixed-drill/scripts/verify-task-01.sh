#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-01

D=catalog
FILE="$WORK/catalog.yaml"

# Parses the saved manifest on this machine only (client-side, no cluster call).
file_view() {
  command kubectl patch -f "$FILE" --local --type=merge -p '{}' -o jsonpath="$1" 2>/dev/null || true
}

sorted_words() {
  drill_norm "$(printf '%s\n' $1 | LC_ALL=C sort | tr '\n' ' ')"
}

argv_of() {
  local c a
  c=$(drill_norm "$(drill_cjp "$1" "$2" '.command')")
  a=$(drill_norm "$(drill_cjp "$1" "$2" '.args')")
  drill_norm "$c $a"
}

drill_expect_exists "Deployment catalog exists" deployment/$D
drill_expect_jp "Deployment catalog runs 3 replicas" deployment/$D '{.spec.replicas}' 3
drill_expect_eq "Deployment catalog has exactly two containers, web and sync" "sync web" "$(sorted_words "$(drill_jp deployment/$D '{.spec.template.spec.containers[*].name}')")"
drill_expect_eq "Container web runs nginx:1.27-alpine" nginx:1.27-alpine "$(drill_cjp $D web '.image')"
drill_expect_match "Container web exposes port 80" '(^| )80( |$)' "$(drill_cjp $D web '.ports[*].containerPort')"
drill_expect_eq "Container sync runs busybox:1.36" busybox:1.36 "$(drill_cjp $D sync '.image')"
drill_expect_match "Container sync sleeps for 3600 seconds" '(^| )sleep 3600$' "$(argv_of $D sync)"
drill_expect_jp "Deployment catalog selects its Pods by app=catalog only" deployment/$D '{.spec.selector.matchLabels}' '{"app":"catalog"}'
drill_expect_jp "Pods carry the label app=catalog" deployment/$D '{.spec.template.metadata.labels.app}' catalog
drill_expect_jp "Pods carry the label tier=storefront" deployment/$D '{.spec.template.metadata.labels.tier}' storefront
drill_expect_jp "The Deployment object carries the label team=catalog" deployment/$D '{.metadata.labels.team}' catalog

drill_expect_eq "The saved manifest describes Deployment catalog" "Deployment catalog" "$(file_view '{.kind} {.metadata.name}')"
drill_expect_eq "The saved manifest names namespace $NS itself" "$NS" "$(file_view '{.metadata.namespace}')"
drill_expect_eq "The saved manifest asks for 3 replicas" 3 "$(file_view '{.spec.replicas}')"
drill_expect_eq "The saved manifest defines the containers web and sync" "sync web" "$(sorted_words "$(file_view '{.spec.template.spec.containers[*].name}')")"

drill_expect_rollout_complete $D
drill_report
