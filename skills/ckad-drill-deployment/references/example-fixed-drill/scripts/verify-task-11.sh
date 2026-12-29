#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-11

D=frontend

port_number() {
  case "$1" in
    '') ;;
    *[!0-9]*) drill_cjp $D web ".ports[?(@.name==\"$1\")].containerPort" ;;
    *) printf '%s' "$1" ;;
  esac
}

http_probe() {
  local p=$1 path
  path=$(drill_cjp $D web ".$p.httpGet.path")
  [ -n "$path" ] || path=/
  printf '%s|%s|%s|%s' "$path" "$(port_number "$(drill_cjp $D web ".$p.httpGet.port")")" "$(drill_cjp $D web ".$p.periodSeconds")" "$(drill_cjp $D web ".$p.failureThreshold")"
}

tcp_probe() {
  printf '%s|%s|%s' "$(port_number "$(drill_cjp $D web '.livenessProbe.tcpSocket.port')")" "$(drill_cjp $D web '.livenessProbe.periodSeconds')" "$(drill_cjp $D web '.livenessProbe.initialDelaySeconds')"
}

warm_probe=$(drill_norm "$(drill_cjp $D cache-warmer '.livenessProbe.exec.command')")

drill_expect_eq "Container web is ready only while GET / on port 80 succeeds, checked every 5 seconds, and is marked not ready after 3 consecutive failures" '/|80|5|3' "$(http_probe readinessProbe)"
drill_expect_eq "Container web is restarted when port 80 stops accepting TCP connections, checked every 10 seconds, starting 15 seconds after the container starts" '80|10|15' "$(tcp_probe)"
drill_expect_eq "Container web may take up to 60 seconds to start: until GET / on port 80 succeeds, checked every 5 seconds, no other health check runs" '/|80|5|12' "$(http_probe startupProbe)"
drill_expect_match "Container cache-warmer is restarted whenever the file /tmp/warm does not exist" '^((/usr)?/bin/)?(test|cat|ls|\[|sh) .*/tmp/warm' "$warm_probe"
drill_expect_untouched frontend-assets

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
