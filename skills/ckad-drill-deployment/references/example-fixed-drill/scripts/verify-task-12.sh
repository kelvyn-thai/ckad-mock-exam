#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-12

D=checkout

words() {
  printf '%s\n' $1 | grep -v '^$'
}

ready_pod() {
  local rs
  rs=$(drill_current_rs $D)
  [ -n "$rs" ] || return 0
  drill_jp 'pods -l app=checkout' '{range .items[*]}{.metadata.name}|{.metadata.ownerReferences[0].name}|{.status.conditions[?(@.type=="Ready")].status}{"\n"}{end}' |
    awk -F'|' -v rs="$rs" '$2 == rs && $3 == "True" && !done { print $1; done = 1 }'
}

in_web() {
  [ -n "$pod" ] || return 0
  k -n "$NS" exec "$pod" -c web -- "$@" 2>/dev/null || true
}

config_map_of() {
  [ -n "$1" ] || return 0
  drill_jp deployment/$D '{.spec.template.spec.volumes[?(@.name=="'"$1"'")].configMap.name}{.spec.template.spec.volumes[?(@.name=="'"$1"'")].projected.sources[*].configMap.name}'
}

settled=0
drill_wait_rollout $D && settled=1
pod=
if [ "$settled" -eq 1 ]; then
  pod=$(ready_pod)
fi

html_vol=$(drill_cjp $D web '.volumeMounts[?(@.mountPath=="/usr/share/nginx/html")].name')
html_ro=$(drill_cjp $D web '.volumeMounts[?(@.mountPath=="/usr/share/nginx/html")].readOnly')
tls_mounts=$(drill_jp deployment/$D '{range .spec.template.spec.containers[?(@.name=="web")].volumeMounts[*]}{.mountPath}|{.readOnly}{"\n"}{end}' |
  awk -F'|' '$1 ~ /^\/etc\/checkout\/tls/ { n++; if ($2 != "true") bad++ } END { print n + 0, bad + 0 }')
cache_vol=$(drill_cjp $D web '.volumeMounts[?(@.mountPath=="/var/cache/checkout")].name')
cache_ro=$(drill_cjp $D web '.volumeMounts[?(@.mountPath=="/var/cache/checkout")].readOnly')

cache_state=missing
if [ -n "$cache_vol" ]; then
  case "$(drill_jp deployment/$D '{.spec.template.spec.volumes[?(@.name=="'"$cache_vol"'")].emptyDir}')" in
    '{'*) cache_state=writable-scratch ;;
    *) cache_state=not-scratch ;;
  esac
  [ "$cache_ro" = true ] && cache_state=read-only
fi

crt=$(in_web cat /etc/checkout/tls/tls.crt)
key_scan=$(in_web sh -c 'find / -name tls.key 2>/dev/null; echo scan-done')
secret_env=$(drill_jp deployment/$D '{.spec.template.spec.containers[*].env[*].valueFrom.secretKeyRef.name} {.spec.template.spec.containers[*].envFrom[*].secretRef.name}')
page=$(in_web cat /usr/share/nginx/html/index.html)
want=$(drill_jp configmap/checkout-html '{.data.index\.html}')
[ -n "$want" ] || want=no-content-found

drill_expect_eq "No volume of the checkout Pods refers to ConfigMap checkout-pages any more" "" "$(words "$(drill_jp deployment/$D '{.spec.template.spec.volumes[*].configMap.name} {.spec.template.spec.volumes[*].projected.sources[*].configMap.name}')" | grep -x 'checkout-pages')"
drill_expect_eq "Container web gets /usr/share/nginx/html from ConfigMap checkout-html, mounted read-only" "checkout-html|true" "$(drill_norm "$(config_map_of "$html_vol")")|$html_ro"
drill_expect_match "Everything mounted under /etc/checkout/tls in container web is read-only" '^[1-9][0-9]* 0$' "$tls_mounts"
drill_expect_match "Container web can read the certificate from key tls.crt of Secret checkout-tls at /etc/checkout/tls/tls.crt" 'FAKE-CERT-FOR-DRILL' "$crt"

if [ "$key_scan" = scan-done ] && ! words "$secret_env" | grep -qx 'checkout-tls'; then
  drill_pass "The private key of Secret checkout-tls is not available in container web"
elif [ -z "$key_scan" ]; then
  drill_fail "The private key of Secret checkout-tls is not available in container web" "no ready Pod could be inspected"
else
  drill_fail "The private key of Secret checkout-tls is not available in container web" "the key is reachable from the container"
fi

drill_expect_eq "Container web has a writable directory /var/cache/checkout that is erased when the Pod is replaced" writable-scratch "$cache_state"
drill_expect_eq "Container web serves the content of ConfigMap checkout-html" "$want" "$page"
drill_expect_jp "The draft in ConfigMap checkout-html-draft keeps its content" configmap/checkout-html-draft '{.data.index\.html}' '<h1>draft</h1>'

if [ "$settled" -eq 1 ]; then
  drill_expect_rollout_complete $D
else
  drill_fail "Deployment $D finished its rollout with all replicas available" "not complete after ${DRILL_WAIT}s"
fi
drill_expect_not_recreated $D
drill_report
