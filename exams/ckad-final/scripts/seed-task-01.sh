#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

# Reproduce last night's run: the unrepaired Job, created from the starter the candidate receives.
k -n "$NS" create -f "$WORK/tally-job.yaml" >/dev/null
