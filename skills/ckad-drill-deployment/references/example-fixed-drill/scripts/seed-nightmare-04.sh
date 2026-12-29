#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

drill_wait_rollout core-api
drill_wait_rollout core-api-docs

k -n "$NS" rollout pause deployment/core-api >/dev/null
k -n "$NS" set image deployment/core-api api=nginx:1.27-alpine >/dev/null
k -n "$NS" set env deployment/core-api -c api CORE_MODE=maintenance >/dev/null
