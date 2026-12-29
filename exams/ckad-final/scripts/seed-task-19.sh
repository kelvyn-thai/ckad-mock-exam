#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

SRCNS=basalt-src
if k get namespace "$SRCNS" >/dev/null 2>&1; then
  _src_owner=$(k get namespace "$SRCNS" -o "jsonpath={.metadata.labels.$DRILL_OWNER_LABEL}" 2>/dev/null) || _src_owner=
  [ "$_src_owner" = "$DRILL_SKILL" ] || drill_die "namespace $SRCNS exists and is not owned by $DRILL_SKILL (owner: ${_src_owner:-none}); refusing to seed into it"
fi
k get namespace "$SRCNS" >/dev/null 2>&1 || \
  printf 'apiVersion: v1\nkind: Namespace\nmetadata:\n  name: %s\n  labels:\n    %s: %s\n    %s: %s\n' \
    "$SRCNS" "$DRILL_OWNER_LABEL" "$DRILL_SKILL" "$DRILL_TASK_LABEL" task-19 | k create -f - >/dev/null

k -n "$SRCNS" run src-allowed --image=busybox:1.36 --restart=Never --labels=client=allowed -- sh -c 'sleep 86400' >/dev/null
k -n "$SRCNS" run src-denied --image=busybox:1.36 --restart=Never --labels=client=other -- sh -c 'sleep 86400' >/dev/null
k -n "$NS" run local-allowed --image=busybox:1.36 --restart=Never --labels=client=allowed -- sh -c 'sleep 86400' >/dev/null
k -n "$NS" run local-denied --image=busybox:1.36 --restart=Never --labels=client=other -- sh -c 'sleep 86400' >/dev/null
k -n "$SRCNS" wait --for=condition=ready pod/src-allowed pod/src-denied --timeout=180s >/dev/null 2>&1 || true
k -n "$NS" wait --for=condition=ready pod/local-allowed pod/local-denied --timeout=180s >/dev/null 2>&1 || true
