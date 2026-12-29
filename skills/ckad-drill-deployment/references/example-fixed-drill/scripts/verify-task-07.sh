#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-07

D=catalog

words() {
  printf '%s\n' $1 | grep -v '^$'
}

indexer_env() {
  local n
  for n in $(drill_cjp $D indexer '.env[*].name'); do
    printf '%s=%s\n' "$n" "$(drill_env_source $D indexer "$n")"
  done | LC_ALL=C sort | tr '\n' ' '
}

indexer_env_norm() {
  drill_norm "$(indexer_env)"
}

drill_expect_file "env-before.txt lists the variables container app had at the start" "$WORK/env-before.txt" $'CATALOG_PAGE_SIZE\nLEGACY_CACHE\nLEGACY_CDN\nLOG_LEVEL' sorted
drill_expect_eq "Container app has no variable whose name starts with LEGACY_" "" "$(words "$(drill_cjp $D app '.env[*].name')" | grep '^LEGACY_')"
drill_expect_eq "LOG_LEVEL in container app is info" value:info "$(drill_env_source $D app LOG_LEVEL)"
drill_expect_eq "CATALOG_PAGE_SIZE in container app comes from key page-size of ConfigMap catalog-config" configmap:catalog-config/page-size "$(drill_env_source $D app CATALOG_PAGE_SIZE)"
drill_expect_eq "CURRENCY in container app comes from key currency of ConfigMap catalog-config" configmap:catalog-config/currency "$(drill_env_source $D app CURRENCY)"
drill_expect_eq "REGION in container app comes from key region of ConfigMap catalog-config" configmap:catalog-config/region "$(drill_env_source $D app REGION)"
drill_expect_eq "Container app does not import the whole ConfigMap catalog-config" "" "$(words "$(drill_cjp $D app '.envFrom[*].configMapRef.name')" | grep -x 'catalog-config')"
drill_expect_eq "No other key of ConfigMap catalog-config reaches container app" "" "$(words "$(drill_cjp $D app '.env[*].valueFrom.configMapKeyRef.key')" | grep -vxE 'page-size|currency|region')"
drill_expect_eq "Container indexer keeps its current environment" 'INDEX_MODE=value:full LEGACY_CACHE=value:on' "$(indexer_env_norm)"

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
