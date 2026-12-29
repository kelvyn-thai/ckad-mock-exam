#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-07

# Route: list the variables of container app, then adjust only that container with the env setters.
k -n "$NS" set env deployment/catalog -c app --list | grep -v '^#' | cut -d= -f1 > "$WORK/env-before.txt"
k -n "$NS" set env deployment/catalog -c app LEGACY_CACHE- LEGACY_CDN- LOG_LEVEL=info
k -n "$NS" set env deployment/catalog -c app --from=configmap/catalog-config --keys=currency,region
k -n "$NS" set env deployment/catalog -c app --from=configmap/catalog-config --keys=page-size --prefix=CATALOG_
k -n "$NS" rollout status deployment/catalog --timeout="${DRILL_WAIT}s"
