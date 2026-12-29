#!/usr/bin/env bash
# Verifier for nightmare-routing. exit 0 pass, 1 fail, 2 not run.
command -v kubectl >/dev/null && command -v jq >/dev/null && kubectl -n route-lab get pod client >/dev/null 2>&1 || { echo 'NOT RUN: lab missing'; exit 2; }
pass=0; total=0
chk(){ total=$((total+1)); if eval "$2"; then pass=$((pass+1)); echo "PASS $1"; else echo "FAIL $1"; fi; }
ctl_ip="$(kubectl get svc -A -o json | jq -r '[.items[]|select(.metadata.labels["app.kubernetes.io/name"]=="ingress-nginx" and .metadata.labels["app.kubernetes.io/component"]=="controller" and .spec.clusterIP!="None")][0].spec.clusterIP')"
exec_c(){ kubectl -n route-lab exec client -c "$1" -- "${@:2}"; }
chk "dns resolves to ingress controller" "exec_c dns nslookup amber.shop.test 2>/dev/null | awk '/^Address/ && !/#53/{print \$NF}' | grep -qx '$ctl_ip'"
chk "ingress backend port matches service" "[ \"\$(kubectl -n juniper get ing customer-route -o json | jq -r '.spec.rules[0].http.paths[0].backend.service|(.port.number // .port.name)|tostring')\" != 8080 ] && kubectl -n juniper get endpointslices -l kubernetes.io/service-name=customer-edge -o json | jq -e '[.items[].endpoints[]?|select(.conditions.ready!=false)]|length>0' >/dev/null"
chk "service has ready endpoints on 8080" "kubectl -n juniper get endpointslices -l kubernetes.io/service-name=customer-edge -o json | jq -e '[.items[].ports[]?.port]|index(8080)' >/dev/null"
chk "customer URL returns customer page" "exec_c http curl -fsSL --max-time 8 http://amber.shop.test/checkout/ | grep -q 'Audience: customers'"
chk "ingress still customer-edge" "[ \"\$(kubectl -n juniper get ing customer-route -o jsonpath='{.spec.rules[0].http.paths[0].backend.service.name}')\" = customer-edge ]"
chk "release-edge-31 unchanged" "[ \"\$(kubectl -n juniper get deploy release-edge-31 -o jsonpath='{.metadata.generation}')\" = 1 ]"
chk "preview untouched" "[ \"\$(kubectl -n juniper get deploy amber-cart -o jsonpath='{.metadata.generation}')\" = 1 ] && [ \"\$(kubectl -n juniper get svc amber-preview -o jsonpath='{.spec.selector.workload}')\" = preview-31 ]"
chk "client pod unchanged" "[ \"\$(kubectl -n route-lab get pod client -o jsonpath='{.spec.dnsConfig.options[0].value}')\" = 1 ]"
echo "SCORE $pass/$total"; [ "$pass" = "$total" ] && { echo 'RESULT PASS'; exit 0; } || { echo 'RESULT FAIL'; exit 1; }
