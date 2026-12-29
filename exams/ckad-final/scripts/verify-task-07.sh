#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-07

drill_expect_not_recreated beryl-web
drill_expect_rollout_complete beryl-web
drill_expect_jp "three replicas run" "deployment/beryl-web" "{.spec.replicas}" "3"
drill_expect_jp "the upgraded image tag runs" "deployment/beryl-web" \
  "{.spec.template.spec.containers[0].image}" "busybox:1.36"
drill_expect_eq "the pinned value survived the upgrade" "value:keep-me" \
  "$(drill_env_source beryl-web web PINNED)"

status=$(helm -n "$NS" status beryl-web -o json 2>/dev/null | sed -n 's/.*"status":"\([^"]*\)".*/\1/p' | head -n 1)
drill_expect_eq "the release is deployed (not pending or failed)" "deployed" "$status"
rev=$(helm -n "$NS" history beryl-web -o json 2>/dev/null | python3 -c '
import json,sys
try:
    rows=json.load(sys.stdin)
except Exception:
    print(0); raise SystemExit
done=[r.get("revision",0) for r in rows if r.get("status")=="deployed"]
print(max(done) if done else 0)
')
case "${rev:-0}" in
  '' | *[!0-9]*) rev=0 ;;
esac
if [ "$rev" -ge 2 ]; then
  drill_pass "the release history shows the upgrade revision deployed"
else
  drill_fail "the release history shows the upgrade revision deployed" "latest deployed revision: ${rev:-none}"
fi
# Any upgrade revision counts: the question does not limit how many upgrades it takes.
drill_expect_match "saved release history shows an upgrade revision deployed" "^([2-9]|[1-9][0-9]+)[[:space:]].*[[:space:]]deployed[[:space:]]" \
  "$(cat "$WORK/history.txt" 2>/dev/null)"

drill_report
