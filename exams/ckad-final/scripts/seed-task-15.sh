#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

# Label AFTER the Deployment exists: PSS restricted now rejects new pods,
# which is the seeded defect. The labels must never be relaxed.
k label namespace "$NS" \
  pod-security.kubernetes.io/enforce=restricted \
  pod-security.kubernetes.io/audit=restricted \
  pod-security.kubernetes.io/warn=restricted --overwrite >/dev/null
