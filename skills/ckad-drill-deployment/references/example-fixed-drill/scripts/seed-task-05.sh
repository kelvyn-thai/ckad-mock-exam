#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

drill_wait_rollout checkout

k -n "$NS" patch deployment checkout --type=merge -p '{"metadata":{"annotations":{"kubernetes.io/change-cause":"hotfix pricing"}},"spec":{"template":{"spec":{"containers":[{"name":"web","image":"nginx:1.26-alpine","ports":[{"containerPort":80}],"env":[{"name":"PRICING_ENGINE","value":"v2"}]}]}}}}' >/dev/null
drill_wait_rollout checkout

k -n "$NS" patch deployment checkout --type=merge -p '{"metadata":{"annotations":{"kubernetes.io/change-cause":"pricing engine v3"}},"spec":{"template":{"spec":{"containers":[{"name":"web","image":"nginx:1.26-alpine","ports":[{"containerPort":80}],"env":[{"name":"PRICING_ENGINE","value":"v3"}]}]}}}}' >/dev/null
drill_wait_rollout checkout

k -n "$NS" patch deployment checkout --type=merge -p '{"metadata":{"annotations":{"kubernetes.io/change-cause":"upgrade web server"}},"spec":{"template":{"spec":{"containers":[{"name":"web","image":"nginx:1.27-alpine","ports":[{"containerPort":80}],"env":[{"name":"PRICING_ENGINE","value":"v3"}]}]}}}}' >/dev/null
drill_wait_rollout checkout
