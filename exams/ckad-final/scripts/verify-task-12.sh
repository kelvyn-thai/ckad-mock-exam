#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-12

drill_expect_not_recreated ivory-web
drill_expect_eq "greeting env reads the greeting key" "configmap:ivory-text/greeting" \
  "$(drill_env_source ivory-web web GREETING)"
drill_expect_eq "token env reads the token key" "secret:ivory-secret/token" \
  "$(drill_env_source ivory-web web API_TOKEN)"
drill_expect_jp "the ConfigMap stayed immutable" "configmap/ivory-text" "{.immutable}" "true"
drill_expect_jp "the ConfigMap content is unchanged" "configmap/ivory-text" "{.data.greeting}" "hello ivory"
tok=$(k -n "$NS" get secret ivory-secret -o 'jsonpath={.data.token}' 2>/dev/null | base64 -d 2>/dev/null)
drill_expect_eq "the Secret content is unchanged" "ivory-token-9" "$tok"
drill_expect_jp "the mounted file carries the greeting key" "deployment/ivory-web" \
  "{.spec.template.spec.volumes[?(@.name==\"text\")].configMap.items[0].path}" "greeting.txt"
drill_expect_rollout_complete ivory-web
drill_expect_file "saved response body joins the mounted greeting and the token" \
  "$WORK/curl.txt" "hello ivory ivory-token-9"

drill_report
