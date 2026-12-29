#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"

k -n "$NS" rollout status deployment/kiosk-blue --timeout=240s >/dev/null
# The watcher calls the ClusterIP (no DNS noise) and records every failure after its first success.
k -n "$NS" run kiosk-watch --image=busybox:1.36 --restart=Never --labels=role=watch --command -- sh -c '
  seen=
  while true; do
    if r=$(wget -T 3 -qO- "http://$KIOSK_SERVICE_HOST/" 2>/dev/null); then echo "ok $r"; seen=1
    elif [ -n "$seen" ]; then echo MISS; fi
    sleep 0.5
  done' >/dev/null
k -n "$NS" wait --for=condition=ready pod/kiosk-watch --timeout=180s >/dev/null
n=0
until k -n "$NS" logs kiosk-watch 2>/dev/null | grep -q '^ok '; do
  n=$((n + 1))
  [ "$n" -lt 60 ] || drill_die "the watcher never reached Service kiosk"
  sleep 1
done
k annotate namespace "$NS" --overwrite \
  "final.example.com/task06-watch=$(k -n "$NS" get pod kiosk-watch -o 'jsonpath={.metadata.uid}')" \
  "final.example.com/task06-service=$(k -n "$NS" get service kiosk -o 'jsonpath={.metadata.uid}')" >/dev/null
