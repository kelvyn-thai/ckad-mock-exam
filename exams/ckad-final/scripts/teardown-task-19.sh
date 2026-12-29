#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

SRCNS=basalt-src
owner=$(k get namespace "$SRCNS" -o "jsonpath={.metadata.labels.$DRILL_OWNER_LABEL}" 2>/dev/null) || owner=
if [ "$owner" = "$DRILL_SKILL" ]; then
  k delete namespace "$SRCNS" --ignore-not-found --wait=true --timeout=180s >/dev/null 2>&1 || true
fi
exit 0
