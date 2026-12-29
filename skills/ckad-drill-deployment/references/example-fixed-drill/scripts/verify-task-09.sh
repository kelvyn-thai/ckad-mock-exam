#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-09

D=image-processor

flat() {
  printf '%s' "$1" | sed -e 's/>>/ >> /g' | tr '\n\t;' '   ' | tr -s ' ' | sed -e 's/^ //' -e 's/ $//'
}

argv_flat() {
  flat "$(drill_cjp $D "$1" '.command[*]') $(drill_cjp $D "$1" '.args[*]')"
}

first_word() {
  local f
  f=$(drill_cjp $D "$1" '.command[0]')
  [ -n "$f" ] || f=$(drill_cjp $D "$1" '.args[0]')
  printf '%s' "$f"
}

w_cmd=$(drill_norm "$(drill_cjp $D web '.command[*]')")
w_args=$(drill_norm "$(drill_cjp $D web '.args[*]')")
w_third=$(drill_cjp $D web '.args[2]')
w_fourth=$(drill_cjp $D web '.args[3]')

r_first=$(first_word resizer)
r_argv=$(argv_flat resizer)

vol=$(drill_cjp $D resizer '.volumeMounts[?(@.mountPath=="/scratch")].name')
vol_kind=''
vol_users=''
if [ -n "$vol" ]; then
  vol_kind=$(drill_jp deployment/$D '{.spec.template.spec.volumes[?(@.name=="'"$vol"'")].emptyDir}')
  vol_users=$(drill_jp deployment/$D '{.spec.template.spec.containers[*].volumeMounts[?(@.name=="'"$vol"'")].mountPath}')
fi

p_first=$(drill_cjp $D prefetch '.command[0]')
p_argv=$(argv_flat prefetch)

drill_expect_eq "Container web starts through the image's own entrypoint and does not replace it" "" "$w_cmd"

if [ "$w_args" = 'nginx -g daemon off; worker_processes 2;' ] && [ "$w_third" = 'daemon off; worker_processes 2;' ] && [ -z "$w_fourth" ]; then
  drill_pass "Container web is passed the arguments nginx -g \"daemon off; worker_processes 2;\""
else
  drill_fail "Container web is passed the arguments nginx -g \"daemon off; worker_processes 2;\"" "found: $w_args"
fi

case "$r_first" in
  sh|/bin/sh) r_shell=1 ;;
  *) r_shell=0 ;;
esac
if [ "$r_shell" -eq 1 ] && printf '%s' "$r_argv" | grep -Eq '^(/bin/)?sh -c while true do echo resized >> /scratch/out\.log sleep 5 done( .*)?$'; then
  drill_pass "Container resizer runs the shell loop: while true; do echo resized >> /scratch/out.log; sleep 5; done"
else
  drill_fail "Container resizer runs the shell loop: while true; do echo resized >> /scratch/out.log; sleep 5; done" "found: $r_argv"
fi

case "$vol_kind" in
  '{'*) drill_pass "Container resizer has scratch space at /scratch that is erased when the Pod is replaced" ;;
  *) drill_fail "Container resizer has scratch space at /scratch that is erased when the Pod is replaced" "no throwaway volume mounted at /scratch in resizer" ;;
esac

if [ -n "$vol" ] && [ "$vol_users" = "/scratch" ]; then
  drill_pass "Only container resizer mounts the scratch space"
else
  drill_fail "Only container resizer mounts the scratch space" "mounts of that volume: ${vol_users:-none}"
fi

drill_expect_eq "Container prefetch runs nginx:1.27-alpine" nginx:1.27-alpine "$(drill_cjp $D prefetch '.image')"

case "$p_first" in
  sleep|/bin/sleep|sh|/bin/sh) p_start=1 ;;
  *) p_start=0 ;;
esac
if [ "$p_start" -eq 1 ] && printf '%s' "$p_argv" | grep -Eq '(^| )sleep 3600$'; then
  drill_pass "Container prefetch runs sleep 3600 without running the image's entrypoint"
else
  drill_fail "Container prefetch runs sleep 3600 without running the image's entrypoint" "found: ${p_argv:-nothing}"
fi

drill_expect_rollout_complete $D
drill_expect_not_recreated $D
drill_report
