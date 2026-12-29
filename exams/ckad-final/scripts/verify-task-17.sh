#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-17

drill_expect_untouched ruby-web
drill_expect_jp "service selector targets the web pods" "service/ruby-web" "{.spec.selector.app}" "ruby-web"
drill_expect_jp "service selector keeps the tier" "service/ruby-web" "{.spec.selector.tier}" "web"
tp=$(drill_jp "service/ruby-web" "{.spec.ports[0].targetPort}")
case "$tp" in
  http | 8080) drill_pass "service reaches the container serving port" ;;
  *) drill_fail "service reaches the container serving port" "targetPort: ${tp:-unset}" ;;
esac
drill_expect_jp "cluster port stays 80" "service/ruby-web" "{.spec.ports[0].port}" "80"
drill_expect_eq "ready endpoints are exactly the web pods" \
  "$(drill_pod_ips 'app=ruby-web,tier=web')" "$(drill_svc_ready_ips ruby-web)"
drill_expect_rollout_complete ruby-web
drill_expect_file "saved response body is the release marker" "$WORK/curl.txt" "ruby-1"
drill_expect_match "saved headers show a successful response" "HTTP/1\.[01] 200" \
  "$(cat "$WORK/headers.txt" 2>/dev/null)"

drill_report
