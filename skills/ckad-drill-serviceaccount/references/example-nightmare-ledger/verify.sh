#!/usr/bin/env bash
# Verifier for nightmare-ledger. exit 0 pass, 1 fail, 2 not run.
command -v kubectl >/dev/null && command -v jq >/dev/null && kubectl -n ledger-ops get deploy ledger-sync >/dev/null 2>&1 || { echo 'NOT RUN: lab missing'; exit 2; }
pass=0; total=0
chk(){ total=$((total+1)); if eval "$2"; then pass=$((pass+1)); echo "PASS $1"; else echo "FAIL $1"; fi; }
d(){ kubectl -n ledger-ops get deploy ledger-sync -o json; }
can(){ kubectl auth can-i "$1" "$2" -n "$3" --as="system:serviceaccount:$4:ledger-sync" -q; }
pod="$(kubectl -n ledger-ops get pods -l app=ledger-sync -o json | jq -r '[.items[]|select(.metadata.deletionTimestamp==null)]|sort_by(.metadata.creationTimestamp)|last|.metadata.name // empty')"

chk "deployment runs as ledger-sync" "[ \"\$(d | jq -r .spec.template.spec.serviceAccountName)\" = ledger-sync ]"
chk "deployment ready" "[ \"\$(d | jq -r '.status.readyReplicas // 0')\" -ge 1 ]"
chk "pod has SA token mounted" "[ -n '$pod' ] && kubectl -n ledger-ops get pod '$pod' -o json | jq -e '[.spec.volumes[]?|select(.projected.sources[]?.serviceAccountToken)]|length>0' >/dev/null"
chk "latest log SYNC OK" "[ -n '$pod' ] && kubectl -n ledger-ops logs '$pod' --tail=1 | grep -q '^SYNC OK'"
chk "SA can list configmaps in ledger-ops" "can list configmaps ledger-ops ledger-ops"
chk "least privilege: no secrets, no other ns" "! can list secrets ledger-ops ledger-ops && ! can list configmaps ledger-shadow ledger-ops && ! can delete configmaps ledger-ops ledger-ops"
chk "look-alike SA no longer granted in ledger-ops" "! can list configmaps ledger-ops ledger-shadow"
chk "only original RoleBindings, no ClusterRoleBinding" "[ \"\$(kubectl -n ledger-ops get rolebindings -o json | jq '.items|length')\" = 2 ] && ! kubectl get clusterrolebindings -o json | jq -e '.items[]|select(any(.subjects[]?; .kind==\"ServiceAccount\" and .namespace==\"ledger-ops\"))' >/dev/null"
chk "container spec unchanged" "d | jq -e '.spec.template.spec.containers[0]|.image==\"curlimages/curl:8.12.1\" and .readinessProbe.exec.command==[\"test\",\"-f\",\"/tmp/ready\"] and (.command[2]|contains(\"SYNC OK\"))' >/dev/null"
chk "ops-admin decoy untouched" "kubectl -n ledger-ops get rolebinding ops-admin-edit -o json | jq -e '.roleRef.name==\"edit\" and (.subjects|length)==1 and .subjects[0].name==\"ops-admin\"' >/dev/null"
chk "ledger-shadow untouched" "[ \"\$(kubectl -n ledger-shadow get deploy ledger-sync -o jsonpath='{.metadata.generation}')\" = 1 ] && kubectl -n ledger-shadow get role configmap-reader -o json | jq -e '.rules[0].apiGroups==[\"\"]' >/dev/null && kubectl -n ledger-shadow get rolebinding ledger-sync-read -o json | jq -e '.subjects==[{\"kind\":\"ServiceAccount\",\"name\":\"ledger-sync\",\"namespace\":\"ledger-shadow\"}]' >/dev/null"
echo "SCORE $pass/$total"; [ "$pass" = "$total" ] && { echo 'RESULT PASS'; exit 0; } || { echo 'RESULT FAIL'; exit 1; }
