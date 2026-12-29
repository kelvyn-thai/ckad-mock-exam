#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin nightmare-01

D=payments-api
W=payments-worker
OLD_PASSWORD=Pa55-laurel

words() {
  printf '%s\n' $1 | grep -v '^$'
}

argv_of() {
  local c a
  c=$(drill_norm "$(drill_cjp "$1" "$2" '.command')")
  a=$(drill_norm "$(drill_cjp "$1" "$2" '.args')")
  drill_norm "$c $a"
}

port_is_80() {
  case "$1" in
    80) return 0 ;;
    '' | [0-9]*) return 1 ;;
  esac
  [ "$(drill_cjp $D api '.ports[?(@.name=="'"$1"'")].containerPort')" = 80 ]
}

secret_b64=$(drill_jp secret/payments-api-db '{.data.db-password}')
secret_val=$(printf '%s' "$secret_b64" | base64 --decode 2>/dev/null; printf x)
secret_val=${secret_val%x}

dep_json=$(k -n "$NS" get deployment/$D -o json 2>/dev/null)

r_path=$(drill_cjp $D api '.readinessProbe.httpGet.path')
r_port=$(drill_cjp $D api '.readinessProbe.httpGet.port')

mount_vol=$(drill_cjp $D api '.volumeMounts[?(@.mountPath=="/etc/payments")].name')
mount_ro=$(drill_cjp $D api '.volumeMounts[?(@.mountPath=="/etc/payments")].readOnly')
mount_cm=''
if [ -n "$mount_vol" ]; then
  mount_cm=$(drill_jp deployment/$D '{.spec.template.spec.volumes[?(@.name=="'"$mount_vol"'")].configMap.name} {.spec.template.spec.volumes[?(@.name=="'"$mount_vol"'")].projected.sources[*].configMap.name}')
fi

audit_extras="$(drill_cjp $D audit '.resources.requests')$(drill_cjp $D audit '.resources.limits')$(drill_cjp $D audit '.readinessProbe')$(drill_cjp $D audit '.volumeMounts[*].name')"

drill_expect_exists "Deployment payments-api exists" deployment/$D
drill_expect_eq "The API container runs nginx:1.27-alpine" nginx:1.27-alpine "$(drill_cjp $D api '.image')"
drill_expect_jp "Deployment payments-api runs 4 replicas" deployment/$D '{.spec.replicas}' 4
drill_expect_jp "Updates replace Pods gradually, a few at a time" deployment/$D '{.spec.strategy.type}' RollingUpdate
drill_expect_jp "During updates at most 25% of the Pods may be unavailable, written as a percentage" deployment/$D '{.spec.strategy.rollingUpdate.maxUnavailable}' '25%'
drill_expect_jp "During updates at most 50% extra Pods may exist, written as a percentage" deployment/$D '{.spec.strategy.rollingUpdate.maxSurge}' '50%'

if [ "$secret_val" = "$OLD_PASSWORD" ]; then
  drill_pass "Secret payments-api-db holds the original password, unchanged, under key db-password"
else
  drill_fail "Secret payments-api-db holds the original password, unchanged, under key db-password" "the Secret is missing, lacks the key, or stores a different value"
fi
drill_expect_eq "DB_PASSWORD in the API container reads key db-password of Secret payments-api-db" secret:payments-api-db/db-password "$(drill_env_source $D api DB_PASSWORD)"
if [ -n "$dep_json" ] && ! printf '%s' "$dep_json" | grep -F -- "$OLD_PASSWORD" >/dev/null; then
  drill_pass "The password no longer appears anywhere in Deployment payments-api"
else
  drill_fail "The password no longer appears anywhere in Deployment payments-api" "the original password is still stored in the Deployment"
fi
drill_expect_eq "The API container has no v1 gateway settings left" "" "$(words "$(drill_cjp $D api '.env[*].name')" | grep '^GATEWAY_V1_')"
drill_expect_eq "DB_HOST in the API container is unchanged" value:postgres.laurel.svc.cluster.local "$(drill_env_source $D api DB_HOST)"
drill_expect_eq "LOG_LEVEL in the API container is unchanged" value:info "$(drill_env_source $D api LOG_LEVEL)"

drill_expect_eq "The API container requests 50m CPU and 64Mi memory" '50m|64Mi' "$(drill_cjp $D api '.resources.requests.cpu')|$(drill_cjp $D api '.resources.requests.memory')"
drill_expect_eq "The API container is limited to 200m CPU and 128Mi memory" '200m|128Mi' "$(drill_cjp $D api '.resources.limits.cpu')|$(drill_cjp $D api '.resources.limits.memory')"

if [ "$r_path" = / ] && port_is_80 "$r_port"; then
  drill_pass "The API container is ready only while the root page on port 80 answers successfully"
else
  drill_fail "The API container is ready only while the root page on port 80 answers successfully" "found path: ${r_path:-none}, port: ${r_port:-none}"
fi

if [ -n "$mount_vol" ] && words "$mount_cm" | grep -x 'payments-api-conf' >/dev/null; then
  drill_pass "The files of ConfigMap payments-api-conf are available to the API container under /etc/payments"
else
  drill_fail "The files of ConfigMap payments-api-conf are available to the API container under /etc/payments" "nothing from that ConfigMap is mounted at that path"
fi
drill_expect_eq "The ConfigMap files under /etc/payments are read-only" true "$mount_ro"

drill_expect_eq "Every Pod carries the label version=v2" v2 "$(drill_jp deployment/$D '{.spec.template.metadata.labels.version}')"
drill_expect_eq "Every Pod still carries the label app=payments-api" payments-api "$(drill_jp deployment/$D '{.spec.template.metadata.labels.app}')"
drill_expect_jp "Deployment payments-api still selects its Pods by app=payments-api only" deployment/$D '{.spec.selector.matchLabels}' '{"app":"payments-api"}'

drill_expect_eq "The audit container keeps its image and its command" 'busybox:1.36|sh -c while true; do echo audit-ok; sleep 30; done' "$(drill_cjp $D audit '.image')|$(argv_of $D audit)"
drill_expect_eq "The audit container gets no environment variables" "" "$(drill_cjp $D audit '.env[*].name')"
drill_expect_eq "The audit container gets no resource settings, readiness check or mounts" "" "$audit_extras"

drill_expect_untouched $W
drill_expect_jp "Service payments-api still selects the same Pods" service/payments-api '{.spec.selector}' '{"app":"payments-api"}'

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
