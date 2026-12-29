#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-03
drill_allow_wait 30

in_c() { local c=$1; shift; k -n "$NS" exec deployment/race-desk -c "$c" -- "$@" 2>/dev/null; }
starts() { case "$(in_c "$1" cat "$2")" in "$3 "*) return 0 ;; *) return 1 ;; esac; } # container file word
ro() { # container path: the mount that holds path is read-only
  in_c "$1" cat /proc/mounts | awk -v p="$2" '
    (p == $2 || index(p, $2 "/") == 1) && length($2) >= best { best = length($2); opt = $4 }
    END { exit !(opt ~ /^ro(,|$)/) }'
}

drill_expect_eq "claim race-data is the original one and bound" \
  "$(k get namespace "$NS" -o 'jsonpath={.metadata.annotations.final\.example\.com/task03-claim}' 2>/dev/null) Bound" \
  "$(drill_jp pvc/race-data '{.metadata.uid} {.status.phase}')"
drill_expect_not_recreated race-desk
drill_expect_rollout_complete race-desk
drill_expect_eq "last season's standings are intact" "boat,points Kittiwake,41 Marlin,37 Sandpiper,29" \
  "$(drill_norm "$(in_c archivist cat /claim/season.csv)")"
_t03_own() { starts "$1" /data/latest.txt "$1" && starts archivist "/claim/$1/latest.txt" "$1"; }
drill_expect_eventually "timing writes to directory timing on the claim" 10 _t03_own timing
drill_expect_eventually "marshal writes to directory marshal on the claim" 10 _t03_own marshal
_t03_read() { starts noticeboard /feeds/timing/latest.txt timing && starts noticeboard /feeds/marshal/latest.txt marshal; }
drill_expect_eventually "noticeboard reads both feeds" 10 _t03_read
_t03_ro() { _t03_read && ro noticeboard /feeds/timing/latest.txt && ro noticeboard /feeds/marshal/latest.txt; }
drill_expect_eventually "noticeboard cannot change either feed" 5 _t03_ro
vol=$(drill_cjp race-desk noticeboard '.volumeMounts[?(@.mountPath=="/scratch")].name')
limit=
[ -z "$vol" ] || limit=$(drill_jp deployment/race-desk "{.spec.template.spec.volumes[?(@.name==\"$vol\")].emptyDir.sizeLimit}")
drill_expect_eq "scratch space is temporary, off the claim and limited to 32Mi" "32Mi" "$limit"
shape=$({
  for c in timing marshal noticeboard; do
    k -n "$NS" get deployment race-desk -o "jsonpath={.spec.template.spec.containers[?(@.name==\"$c\")].command}{.spec.template.spec.containers[?(@.name==\"$c\")].args}" 2>/dev/null
    echo
  done
  k -n "$NS" get deployment race-desk -o 'jsonpath={.spec.template.spec.containers[?(@.name=="archivist")]}' 2>/dev/null
} | cksum | tr ' ' '-')
drill_expect_eq "container commands and the archivist container are unchanged" \
  "$(k get namespace "$NS" -o 'jsonpath={.metadata.annotations.final\.example\.com/task03-shape}' 2>/dev/null)" "$shape"
drill_report
