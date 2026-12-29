#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

owner=$(k get crd crystals.final.example.com -o 'jsonpath={.metadata.annotations.final\.example\.com/owner}' 2>/dev/null) || owner=
if [ "$owner" = "ckad-final" ]; then
  k delete crd crystals.final.example.com --ignore-not-found --wait=false >/dev/null 2>&1 || true
fi
exit 0
