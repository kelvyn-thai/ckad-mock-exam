#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-13


# Enumerate every rule effectively granted to the account and reject
# anything outside the ConfigMap allow-list (sampling alone is not enough).
_t13_bad=""
_t13_rules_of() { # kind name -> one "apis|resources|verbs|resourceNames" line per rule
  local kind=$1 name=$2 n i
  n=$(k -n "$NS" get "$kind" "$name" -o 'jsonpath={range .rules[*]}x{end}' 2>/dev/null | wc -c | tr -d ' ')
  i=0
  while [ "$i" -lt "$n" ]; do
    printf '%s|%s|%s|%s\n' \
      "$(k -n "$NS" get "$kind" "$name" -o "jsonpath={.rules[$i].apiGroups[*]}" 2>/dev/null)" \
      "$(k -n "$NS" get "$kind" "$name" -o "jsonpath={.rules[$i].resources[*]}" 2>/dev/null)" \
      "$(k -n "$NS" get "$kind" "$name" -o "jsonpath={.rules[$i].verbs[*]}" 2>/dev/null)" \
      "$(k -n "$NS" get "$kind" "$name" -o "jsonpath={.rules[$i].resourceNames[*]}" 2>/dev/null)"
    i=$((i + 1))
  done
}
_t13_scan() { # binding kind -> "kind name" role refs bound to slate-reader in any form
  local bkind=$1
  k get "$bkind" -A -o 'jsonpath={range .items[*]}{.roleRef.kind}|{.roleRef.name}{"\n"}{range .subjects[*]}SUBJ:{.kind}:{.name}:{.namespace}{"\n"}{end}{end}' 2>/dev/null |
    awk -F'|' -v ns="$NS" '
      /^SUBJ:/ {
        if ($0 ~ /slate-reader/) hit=1
        # NOTE: the bare system:serviceaccounts group is deliberately not
        # matched: every cluster binds platform roles (issuer discovery)
        # to it, so including it would fail every correct solution.
        else if ($0 == "SUBJ:Group:system:serviceaccounts:" ns) hit=1
        else if ($0 == "SUBJ:User:system:serviceaccount:" ns ":slate-reader") hit=1
        next
      }
      { if (hit && ref != "") print ref; ref=$1" "$2; hit=0 }
      END { if (hit && ref != "") print ref }'
}
{
  _t13_scan rolebindings
  _t13_scan clusterrolebindings
} | while read -r _rkind _rname; do
  [ -n "$_rname" ] || continue
  _t13_rules_of "$_rkind" "$_rname"
done >"$WORK/.t13-rules.tmp" 2>/dev/null || true
while IFS='|' read -r _apis _res _verbs _rn; do
  [ -z "$_apis$_res$_verbs" ] && continue
  if [ "$_res" = "configmaps" ] && [ -z "$_apis" ]; then
    case "$_verbs" in
      get) [ "$_rn" = "slate-config" ] || _t13_bad="$_t13_bad get/$_rn" ;;
      list|watch|"list watch"|"watch list") [ -z "$_rn" ] || _t13_bad="$_t13_bad $_verbs(named)" ;;
      *) _t13_bad="$_t13_bad $_verbs" ;;
    esac
  else
    _t13_bad="$_t13_bad $_apis/$_res/$_verbs/$_rn"
  fi
done <"$WORK/.t13-rules.tmp"
rm -f "$WORK/.t13-rules.tmp"
drill_expect_eq "every rule granted to the reader stays inside the ConfigMap allow-list" "" "${_t13_bad# }"

SA="system:serviceaccount:$NS:slate-reader"
drill_expect_exists "the reader ServiceAccount exists" "serviceaccount/slate-reader"
drill_expect_exists "the reader Role exists" "role/slate-config-role"
drill_expect_exists "the reader RoleBinding exists" "rolebinding/slate-config-binding"
drill_expect_jp "binding grants the reader Role" "rolebinding/slate-config-binding" \
  "{.roleRef.name}" "slate-config-role"
drill_expect_jp "binding subjects the reader account" "rolebinding/slate-config-binding" \
  "{.subjects[0].name}" "slate-reader"
drill_expect_match "one rule allows get on the single named ConfigMap" "slate-config" \
  "$(drill_jp "role/slate-config-role" '{range .rules[*]}{.resourceNames}{" "}{end}')"

drill_expect_can_i "reader can get the named ConfigMap" yes "$SA" get configmaps/slate-config -n "$NS"
drill_expect_can_i "reader can list ConfigMaps" yes "$SA" list configmaps -n "$NS"
drill_expect_can_i "reader can watch ConfigMaps" yes "$SA" watch configmaps -n "$NS"
drill_expect_can_i "reader cannot get the other ConfigMap" no "$SA" get configmaps/slate-other -n "$NS"
drill_expect_can_i "reader cannot create ConfigMaps" no "$SA" create configmaps -n "$NS"
drill_expect_can_i "reader cannot update the named ConfigMap" no "$SA" update configmaps/slate-config -n "$NS"
drill_expect_can_i "reader cannot delete the named ConfigMap" no "$SA" delete configmaps/slate-config -n "$NS"
drill_expect_can_i "reader cannot read Secrets" no "$SA" get secrets -n "$NS"

drill_report
