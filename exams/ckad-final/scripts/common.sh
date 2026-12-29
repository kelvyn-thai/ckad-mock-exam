# shellcheck shell=bash
# Drill kit library (extended with
# ingressclass/docker/sidecar/metrics/helm prerequisites and teardown hooks for CKAD Final).
# Sourced by the dispatchers, Verifiers, seed hooks and reference solves; never run directly.
# Sourcing sets no shell options, never prompts and never contacts the cluster.
# Bash 3.2 compatible on BSD and GNU userlands. Everything task-specific is read from tasks.txt.
#
# Globals:    DRILL_ROOT DRILL_SKILL DRILL_TOPIC DRILL_OWNER_LABEL DRILL_TASK_LABEL DRILL_SEED_ANNOTATION
#             DRILL_MARKER DRILL_WORK_BASE DRILL_WAIT CTX   (NS WORK DRILL_ID are set by drill_use_task)
# Messages:   drill_die MSG...  drill_notrun MSG...  drill_info MSG...
# Cluster:    k ARGS...  drill_require_tools  drill_require_cluster  drill_require NEED [ID]
# Registry:   drill_ids  drill_field ID COLUMN  drill_resolve_ids ARGS...
# Namespace:  drill_ns_owned NS  drill_ns_guard NS  drill_workdir ID  drill_workdir_reset ID
# Lifecycle:  drill_seed ID  drill_teardown ID  drill_reset ID  drill_cleanup ID  drill_wait_ready NS  drill_record_seed NS
# Verifiers:  drill_use_task ID  drill_begin ID  drill_jp REF JSONPATH  drill_cjp DEPLOY CONTAINER SUBPATH
#             drill_env_source DEPLOY CONTAINER VAR  drill_revision DEPLOY  drill_current_rs DEPLOY
#             drill_intstr VALUE REPLICAS up|down  drill_norm TEXT  drill_wait_rollout DEPLOY [SECONDS]
# Checks:     drill_pass DESC  drill_fail DESC [DETAIL]  drill_expect_eq DESC EXPECTED ACTUAL
#             drill_expect_match DESC ERE ACTUAL  drill_expect_jp DESC REF JSONPATH EXPECTED
#             drill_expect_exists DESC REF  drill_expect_absent DESC REF  drill_expect_rollout_complete DEPLOY
#             drill_expect_not_recreated DEPLOY  drill_expect_untouched DEPLOY
#             drill_expect_file DESC PATH EXPECTED [sorted]  drill_expect_eventually DESC SECONDS CMD...
#             drill_report
# Status codes of every kit script and Verifier: 0 success, 1 failure or invalid input, 2 NOT RUN.
# Verifier helpers only read the cluster: no create, apply, patch, delete or other writes.

# --- globals ---------------------------------------------------------------

DRILL_ROOT=$(CDPATH= cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." >/dev/null 2>&1 && pwd)

_drill_skill_name() {
  [ -f "$DRILL_ROOT/SKILL.md" ] || return 0
  awk '
    /^---[[:space:]]*$/ { fence++; next }
    fence == 1 && /^name:/ && !done { sub(/^name:[[:space:]]*/, ""); print; done = 1 }
  ' "$DRILL_ROOT/SKILL.md" 2>/dev/null | tr -d "\"'\\r "
}

DRILL_SKILL=$(_drill_skill_name)
[ -n "$DRILL_SKILL" ] || DRILL_SKILL=$(basename "$DRILL_ROOT")
DRILL_TOPIC=${DRILL_SKILL#ckad-drill-}
DRILL_OWNER_LABEL=ckad-drill/owner
DRILL_TASK_LABEL=ckad-drill/task
DRILL_SEED_ANNOTATION=ckad-drill/seed
DRILL_MARKER=.ckad-drill-owner
DRILL_WORK_BASE=${HOME:-}/ckad/$DRILL_TOPIC
# 300s (kit default 150s): first image pulls on a practice cluster took longer than 150s.
DRILL_WAIT=${DRILL_WAIT:-300}
case $DRILL_WAIT in
  '' | *[!0-9]*) DRILL_WAIT=300 ;;
esac
DRILL_PASSED=0
DRILL_TOTAL=0

CTX=${DRILL_CONTEXT:-}
if [ -z "$CTX" ] && command -v kubectl >/dev/null 2>&1; then
  CTX=$(kubectl config current-context 2>/dev/null) || CTX=
fi

# --- messages and cluster access ---------------------------------------------

drill_die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

drill_notrun() {
  printf 'NOT RUN: %s\n' "$*"
  exit 2
}

drill_info() {
  printf '%s\n' "$*"
}

k() {
  kubectl --context "$CTX" "$@"
}

drill_require_tools() {
  command -v kubectl >/dev/null 2>&1 || drill_notrun "kubectl is not installed or not on PATH"
}

drill_require_cluster() {
  local versions
  [ -n "$CTX" ] || drill_notrun "no kube context is selected (current-context is unset; export DRILL_CONTEXT=<name> to choose one)"
  k --request-timeout=5s get --raw /version >/dev/null 2>&1 || drill_notrun "the cluster behind context $CTX is not reachable"
  versions=$(k api-versions 2>/dev/null) || versions=
  printf '%s\n' "$versions" | grep -x 'apps/v1' >/dev/null || drill_notrun "the cluster behind context $CTX does not serve apps/v1"
}

# Scripts that write to the cluster call this: only the exam's own kind context, or an explicit choice.
drill_require_target() {
  printf 'Cluster context: %s\n' "${CTX:-none}"
  [ -n "${DRILL_CONTEXT:-}" ] || [ "$CTX" = kind-ckad-mock-exam ] ||
    drill_notrun "context ${CTX:-none} is not kind-ckad-mock-exam and this script creates and deletes objects; export DRILL_CONTEXT=<name> to use it"
}

# NEED is "-", a keyword, or a comma list of keywords; ID only names the task in the message.
drill_require() {
  local def
  case "$1" in
    -) return 0 ;;
    *,*)
      drill_require "${1%%,*}" "${2:-}"
      drill_require "${1#*,}" "${2:-}"
      return 0
      ;;
    storageclass)
      def=$(k get storageclass -o 'jsonpath={range .items[?(@.metadata.annotations.storageclass\.kubernetes\.io/is-default-class=="true")]}{.metadata.name}{"\n"}{end}' 2>/dev/null) || def=
      [ -n "$def" ] || drill_die "no default StorageClass (needed by ${2:-this task})"
      ;;
    ingressclass)
      def=$(k get ingressclass -o name 2>/dev/null) || def=
      [ -n "$def" ] || drill_die "no IngressClass and no Ingress controller in the cluster (needed by ${2:-this task})"
      ;;
    docker)
      ${DOCKER:-docker} info >/dev/null 2>&1 || drill_die "docker is not usable on this host; export DOCKER='sudo docker' if it needs root (needed by ${2:-this task})"
      ;;
    sidecar)
      def=$(k version -o json 2>/dev/null | awk -F'"' '/"minor"/ { gsub(/[^0-9]/, "", $4); print $4; exit }') || def=
      [ "${def:-0}" -ge 29 ] 2>/dev/null || drill_die "native sidecar containers need Kubernetes 1.29 or later (needed by ${2:-this task})"
      ;;
    metrics)
      k get --raw /apis/metrics.k8s.io/v1beta1/nodes >/dev/null 2>&1 || drill_die "metrics-server does not serve metrics.k8s.io (needed by ${2:-this task})"
      ;;
    helm)
      command -v helm >/dev/null 2>&1 || drill_die "helm is not installed or not on PATH (needed by ${2:-this task})"
      ;;
    *) drill_die "unknown prerequisite '$1' in tasks.txt" ;;
  esac
  return 0
}

# --- registry ----------------------------------------------------------------

_drill_registry() {
  if [ ! -r "$DRILL_ROOT/tasks.txt" ]; then
    printf 'ERROR: task registry %s/tasks.txt is missing\n' "$DRILL_ROOT" >&2
    return 1
  fi
  tr -d '\r' <"$DRILL_ROOT/tasks.txt" | awk '/^[[:space:]]*#/ { next } NF == 0 { next } { print }'
}

_drill_value() {
  local c v
  case "$2" in
    namespace) c=2 ;;
    difficulty) c=3 ;;
    minutes) c=4 ;;
    needs) c=5 ;;
    wait) c=6 ;;
    *) return 1 ;;
  esac
  v=$(_drill_registry | awk -v id="$1" -v c="$c" '$1 == id && !done { print $c; done = 1 }')
  [ -n "$v" ] || return 1
  printf '%s\n' "$v"
}

drill_ids() {
  _drill_registry | awk '{ print $1 }'
}

drill_field() {
  _drill_value "$1" "$2" || drill_die "unknown task id or column: '$1' '$2'"
}

drill_resolve_ids() {
  local a all out
  [ $# -gt 0 ] || drill_die "no task id given; use all or one or more ids"
  all=$(drill_ids)
  out=
  for a in "$@"; do
    if [ "$a" = all ]; then
      out="$out
$all"
      continue
    fi
    case "$a" in
      task-[0-9][0-9] | nightmare-[0-9][0-9]) ;;
      *) drill_die "invalid task id '$a'; use all or ids shaped like task-NN or nightmare-NN" ;;
    esac
    printf '%s\n' "$all" | grep -Fx -- "$a" >/dev/null || drill_die "unknown task id '$a'; known ids: $(printf '%s' "$all" | tr '\n' ' ')"
    out="$out
$a"
  done
  printf '%s\n' "$out" | awk 'NF && !seen[$0]++'
}

# --- namespaces and workdirs ---------------------------------------------------

_drill_ns_exists() {
  k get namespace "$1" -o name >/dev/null 2>&1
}

_drill_ns_owner() {
  k get namespace "$1" -o "jsonpath={.metadata.labels.${DRILL_OWNER_LABEL}}" 2>/dev/null || true
}

drill_ns_owned() {
  [ "$(_drill_ns_owner "$1")" = "$DRILL_SKILL" ]
}

drill_ns_guard() {
  local owner
  _drill_ns_exists "$1" || return 0
  owner=$(_drill_ns_owner "$1")
  [ "$owner" = "$DRILL_SKILL" ] && return 0
  drill_die "namespace $1 exists and is not owned by $DRILL_SKILL (owner: ${owner:-none})"
}

_drill_wait_ns_gone() {
  local end
  end=$(($(date +%s) + DRILL_WAIT))
  while _drill_ns_exists "$1"; do
    [ "$(date +%s)" -lt "$end" ] || return 1
    sleep 2
  done
  return 0
}

drill_workdir() {
  printf '%s\n' "$DRILL_WORK_BASE/$1"
}

_drill_workdir_owned() {
  [ "$(cat "$1/$DRILL_MARKER" 2>/dev/null)" = "$DRILL_SKILL" ]
}

# Removes a marked workdir; refuses anything outside HOME or without the marker.
_drill_workdir_remove() {
  case "$1" in
    "${HOME:-/nonexistent}"/?*) ;;
    *) drill_die "refusing to remove $1: it is outside the home directory" ;;
  esac
  [ -L "$1" ] && return 1
  _drill_workdir_owned "$1" || return 1
  rm -rf -- "$1" || drill_die "could not remove $1"
  return 0
}

drill_workdir_reset() {
  local id=$1 w f
  w=$(drill_workdir "$id")
  if [ -L "$w" ]; then
    drill_die "workdir $w is a symbolic link; move it away first"
  fi
  if [ -e "$w" ]; then
    _drill_workdir_owned "$w" || drill_die "workdir $w exists and is not owned by $DRILL_SKILL; move it away first"
    _drill_workdir_remove "$w" || drill_die "could not reset workdir $w"
  fi
  mkdir -p -- "$w" || drill_die "could not create workdir $w"
  printf '%s\n' "$DRILL_SKILL" >"$w/$DRILL_MARKER" || drill_die "could not write the ownership marker in $w"
  for f in "$DRILL_ROOT/manifests/$id"--*; do
    [ -f "$f" ] || continue
    cp -- "$f" "$w/${f##*/$id--}" || drill_die "could not copy the starter file ${f##*/} into $w"
  done
  return 0
}

# --- waiting -------------------------------------------------------------------

# One verdict for every Deployment of NS, or only for DEPLOY when given. Complete = not paused,
# observed generation caught up, and all replica counters equal spec.replicas (empty counts as 0).
_drill_deploys_done() {
  local out res one all
  one='{.metadata.name}|{.spec.paused}|{.metadata.generation}|{.status.observedGeneration}|{.spec.replicas}|{.status.replicas}|{.status.updatedReplicas}|{.status.availableReplicas}'
  all='{range .items[*]}'"$one"'{"\n"}{end}'
  if [ -n "${2:-}" ]; then
    out=$(k -n "$1" get deployment "$2" -o "jsonpath=$one" 2>/dev/null) || return 1
    [ -n "$out" ] || return 1
  else
    out=$(k -n "$1" get deployments -o "jsonpath=$all" 2>/dev/null) || return 1
    [ -n "$out" ] || return 0
  fi
  res=$(printf '%s\n' "$out" | awk -F'|' '
    NF == 0 { next }
    { if ($2 == "true") bad = 1
      if (($4 + 0) < ($3 + 0)) bad = 1
      if (($6 + 0) != ($5 + 0) || ($7 + 0) != ($5 + 0) || ($8 + 0) != ($5 + 0)) bad = 1 }
    END { print (bad ? "no" : "ok") }')
  [ "$res" = ok ]
}

_drill_pods_ready() {
  local out res
  out=$(k -n "$1" get pods -o 'jsonpath={range .items[*]}{.metadata.name}{" "}{.status.conditions[?(@.type=="Ready")].status}{"\n"}{end}' 2>/dev/null) || return 1
  [ -n "$out" ] || return 0
  res=$(printf '%s\n' "$out" | awk 'NF == 0 { next } $2 != "True" { bad = 1 } END { print (bad ? "no" : "ok") }')
  [ "$res" = ok ]
}

drill_wait_ready() {
  local end
  end=$(($(date +%s) + DRILL_WAIT))
  while :; do
    if _drill_deploys_done "$1" && _drill_pods_ready "$1"; then
      return 0
    fi
    [ "$(date +%s)" -lt "$end" ] || return 1
    sleep 2
  done
}

# Verifiers only: every later wait ends at most SECONDS from now.
drill_allow_wait() {
  DRILL_DEADLINE=$(($(date +%s) + $1))
}

# Prints the end time for a wait of SECONDS, capped by the Verifier deadline when one is set.
_drill_wait_end() {
  local end
  end=$(($(date +%s) + $1))
  if [ -n "${DRILL_DEADLINE:-}" ] && [ "$end" -gt "$DRILL_DEADLINE" ]; then
    end=$DRILL_DEADLINE
  fi
  printf '%s\n' "$end"
}

drill_wait_rollout() {
  local d=$1 secs=${2:-$DRILL_WAIT} end
  end=$(_drill_wait_end "$secs")
  while :; do
    if _drill_deploys_done "$NS" "$d"; then
      return 0
    fi
    [ "$(date +%s)" -lt "$end" ] || return 1
    sleep 2
  done
}

# Seed record: namespace annotation "<name>=<uid>:<generation>;..." ("-" when no Deployment exists).
drill_record_seed() {
  local rec
  rec=$(k -n "$1" get deployments -o 'jsonpath={range .items[*]}{.metadata.name}={.metadata.uid}:{.metadata.generation};{end}' 2>/dev/null) || drill_die "could not read the Deployments of namespace $1"
  [ -n "$rec" ] || rec=-
  k annotate namespace "$1" "$DRILL_SEED_ANNOTATION=$rec" --overwrite >/dev/null || drill_die "could not record the starting state of namespace $1"
}

# --- lifecycle -----------------------------------------------------------------

# Setup for one id. An owned namespace with a finished seed is kept (in-progress work survives);
# an owned namespace without the seed record is an unfinished earlier attempt and is rebuilt.
drill_seed() {
  local id=$1 ns mode needs w f out hook phase
  ns=$(_drill_value "$id" namespace) || drill_die "unknown task id: $id"
  mode=$(_drill_value "$id" wait) || drill_die "tasks.txt has no wait value for $id"
  needs=$(_drill_value "$id" needs) || needs=-
  drill_ns_guard "$ns"
  if _drill_ns_exists "$ns"; then
    phase=$(k get namespace "$ns" -o 'jsonpath={.status.phase}' 2>/dev/null) || phase=
    if [ "$phase" = Terminating ]; then
      _drill_wait_ns_gone "$ns" || drill_die "namespace $ns is still being deleted; try again shortly"
    elif [ -n "$(k get namespace "$ns" -o "jsonpath={.metadata.annotations.${DRILL_SEED_ANNOTATION}}" 2>/dev/null)" ]; then
      printf 'SKIP   %s  already set up (./reset.sh %s restores it)\n' "$id" "$id"
      return 0
    else
      drill_teardown "$id" # objects outside the namespace, for example a CRD or a second namespace
      k delete namespace "$ns" --ignore-not-found --wait=true --timeout="${DRILL_WAIT}s" >/dev/null || drill_die "could not remove the unfinished namespace $ns"
    fi
  fi
  drill_require "$needs" "$id"
  drill_workdir_reset "$id"
  w=$(drill_workdir "$id")
  printf 'apiVersion: v1\nkind: Namespace\nmetadata:\n  name: %s\n  labels:\n    %s: %s\n    %s: %s\n' \
    "$ns" "$DRILL_OWNER_LABEL" "$DRILL_SKILL" "$DRILL_TASK_LABEL" "$id" | k create -f - >/dev/null || drill_die "could not create namespace $ns"
  f=$DRILL_ROOT/manifests/$id.yaml
  if [ -f "$f" ]; then
    out=$(k -n "$ns" create -f "$f" 2>&1) || drill_die "could not create the starting objects of $id in namespace $ns: $out"
  fi
  hook=$DRILL_ROOT/scripts/seed-$id.sh
  if [ -f "$hook" ]; then
    out=$(NS=$ns CTX=$CTX DRILL_CONTEXT=$CTX DRILL_ID=$id WORK=$w bash "$hook" 2>&1) || drill_die "could not prepare $id in namespace $ns: $out"
  fi
  case "$mode" in
    available)
      drill_wait_ready "$ns" || drill_die "$id did not become ready within ${DRILL_WAIT}s in namespace $ns; check that the cluster can pull public images"
      ;;
    created) ;;
    *) drill_die "tasks.txt: unknown wait value '$mode' for $id" ;;
  esac
  drill_record_seed "$ns"
  printf 'READY  %s  namespace %s\n' "$id" "$ns"
  return 0
}

# Optional scripts/teardown-<id>.sh removes what a task creates outside its namespace (cluster-scoped
# objects, extra namespaces, host containers). It must be idempotent.
drill_teardown() {
  local hook=$DRILL_ROOT/scripts/teardown-$1.sh ns
  [ -f "$hook" ] || return 0
  ns=$(_drill_value "$1" namespace) || ns=
  NS=$ns CTX=$CTX DRILL_CONTEXT=$CTX DRILL_ID=$1 WORK=$(drill_workdir "$1") DRILL_OWNER_LABEL=$DRILL_OWNER_LABEL DRILL_SKILL=$DRILL_SKILL bash "$hook" >/dev/null 2>&1 || drill_info "NOTE   $1  teardown hook reported an error"
  return 0
}

drill_reset() {
  local ns
  ns=$(_drill_value "$1" namespace) || drill_die "unknown task id: $1"
  drill_ns_guard "$ns"
  drill_teardown "$1"
  if _drill_ns_exists "$ns"; then
    k delete namespace "$ns" --ignore-not-found --wait=true --timeout="${DRILL_WAIT}s" >/dev/null || drill_die "could not remove namespace $ns"
  fi
  drill_seed "$1"
}

drill_cleanup() {
  local ns w
  ns=$(_drill_value "$1" namespace) || drill_die "unknown task id: $1"
  drill_ns_guard "$ns"
  drill_teardown "$1"
  if _drill_ns_exists "$ns"; then
    k delete namespace "$ns" --ignore-not-found --wait=true --timeout="${DRILL_WAIT}s" >/dev/null || drill_die "could not remove namespace $ns"
  fi
  w=$(drill_workdir "$1")
  if [ -d "$w" ] && ! _drill_workdir_remove "$w"; then
    drill_info "NOTE   $1  $w has no ownership marker and was left in place"
  fi
  drill_info "CLEAN  $1"
  return 0
}

# --- Verifier and solve entry points ---------------------------------------------

drill_use_task() {
  drill_require_tools
  drill_require_cluster
  NS=$(_drill_value "$1" namespace) || drill_die "unknown task id: $1"
  DRILL_ID=$1
  DRILL_CONTEXT=$CTX
  WORK=$(drill_workdir "$1")
  export NS CTX DRILL_CONTEXT WORK DRILL_ID
  drill_ns_owned "$NS" || drill_notrun "$1 is not set up (./setup.sh $1)"
}

drill_begin() {
  drill_use_task "$1"
  DRILL_PASSED=0
  DRILL_TOTAL=0
  # shortcut: all waits of one Verifier share 15s, call drill_allow_wait where the cluster is known to need longer.
  drill_allow_wait 15
  printf '== %s · namespace %s · context %s\n' "$1" "$NS" "$CTX"
}

# --- read-only query helpers --------------------------------------------------------

# REF may carry extra get arguments, for example "rs -l app=name".
drill_jp() {
  # shellcheck disable=SC2086
  k -n "$NS" get $1 -o "jsonpath=$2" 2>/dev/null || true
  return 0
}

drill_cjp() {
  drill_jp "deployment/$1" "{.spec.template.spec.containers[?(@.name==\"$2\")]$3}"
}

drill_env_source() {
  local sel tpl out n sn sk cn ck vf v
  sel="{.spec.template.spec.containers[?(@.name==\"$2\")].env[?(@.name==\"$3\")]"
  tpl="${sel}.name}|${sel}.valueFrom.secretKeyRef.name}|${sel}.valueFrom.secretKeyRef.key}|${sel}.valueFrom.configMapKeyRef.name}|${sel}.valueFrom.configMapKeyRef.key}|${sel}.valueFrom}|${sel}.value}"
  out=$(drill_jp "deployment/$1" "$tpl")
  IFS='|' read -r n sn sk cn ck vf v <<EOF
$out
EOF
  if [ -z "$n" ]; then
    printf 'none\n'
  elif [ -n "$sn" ]; then
    printf 'secret:%s/%s\n' "$sn" "$sk"
  elif [ -n "$cn" ]; then
    printf 'configmap:%s/%s\n' "$cn" "$ck"
  elif [ -n "$vf" ]; then
    printf 'other\n'
  else
    printf 'value:%s\n' "$v"
  fi
}

# Sorted, space-separated IPs: ready endpoints of Service SVC / Pods matching SELECTOR (ready or not).
drill_svc_ready_ips() {
  drill_jp "endpointslices -l kubernetes.io/service-name=$1" '{range .items[*].endpoints[*]}{.addresses[0]}|{.conditions.ready}{"\n"}{end}' |
    awk -F'|' '$2 == "true" { print $1 }' | LC_ALL=C sort -u | tr '\n' ' ' | sed 's/ $//'
}

drill_pod_ips() {
  drill_jp "pods -l $1" '{range .items[*]}{.status.podIP}|{.metadata.deletionTimestamp}{"\n"}{end}' |
    awk -F'|' '$1 != "" && $2 == "" { print $1 }' | LC_ALL=C sort -u | tr '\n' ' ' | sed 's/ $//'
}

drill_revision() {
  drill_jp "deployment/$1" '{.metadata.annotations.deployment\.kubernetes\.io/revision}'
}

drill_current_rs() {
  local uid rev
  uid=$(drill_jp "deployment/$1" '{.metadata.uid}')
  rev=$(drill_revision "$1")
  [ -n "$uid" ] && [ -n "$rev" ] || return 0
  drill_jp rs '{range .items[*]}{.metadata.name}|{.metadata.annotations.deployment\.kubernetes\.io/revision}|{.metadata.ownerReferences[*].uid}{"\n"}{end}' |
    awk -F'|' -v uid="$uid" -v rev="$rev" '$2 == rev && index($3, uid) && !done { print $1; done = 1 }'
}

# Resolves a rolling-update value (integer or N%) against REPLICAS: up rounds up, down rounds down.
drill_intstr() {
  local v=$1 r=$2 n
  case "$v" in
    *%)
      n=${v%\%}
      case "$n" in '' | *[!0-9]*) return 0 ;; esac
      case "$r" in '' | *[!0-9]*) return 0 ;; esac
      n=$((10#$n * 10#$r))
      if [ "$3" = up ]; then
        printf '%s\n' $(((n + 99) / 100))
      else
        printf '%s\n' $((n / 100))
      fi
      ;;
    '' | *[!0-9]*) return 0 ;;
    *) printf '%s\n' "$((10#$v))" ;;
  esac
}

# Collapses whitespace; turns JSON string arrays (one or several, as kubectl prints them) into plain words.
drill_norm() {
  printf '%s' "$1" | tr '\n\t\r' '   ' | awk '
    function hexval(h,   i, c, v) {
      v = 0
      h = tolower(h)
      for (i = 1; i <= length(h); i++) {
        c = index("0123456789abcdef", substr(h, i, 1))
        if (c == 0) return -1
        v = v * 16 + (c - 1)
      }
      return v
    }
    { s = s $0 }
    END {
      sub(/^ +/, "", s)
      sub(/ +$/, "", s)
      if (substr(s, 1, 2) != "[\"" && substr(s, 1, 2) != "[]") {
        gsub(/ +/, " ", s)
        print s
      } else {
        out = ""
        inq = 0
        n = length(s)
        for (i = 1; i <= n; i++) {
          c = substr(s, i, 1)
          if (inq) {
            if (c == "\\") {
              i++
              d = substr(s, i, 1)
              if (d == "u") {
                code = hexval(substr(s, i + 1, 4))
                if (code > 0 && code < 128) out = out sprintf("%c", code)
                else out = out "\\u" substr(s, i + 1, 4)
                i += 4
              } else if (d == "n" || d == "t" || d == "r") out = out " "
              else out = out d
            } else if (c == "\"") { inq = 0; out = out " " }
            else out = out c
          } else if (c == "\"") inq = 1
          else if (c == "[" || c == "]" || c == ",") out = out " "
          else out = out c
        }
        gsub(/ +/, " ", out)
        sub(/^ /, "", out)
        sub(/ $/, "", out)
        print out
      }
    }'
}

# --- checks --------------------------------------------------------------------------

# One line for FAIL details: newlines become " / ", long text is cut.
_drill_flat() {
  printf '%s\n' "$1" | awk '{ out = out (NR > 1 ? " / " : "") $0 } END { if (length(out) > 200) out = substr(out, 1, 200) "..."; printf "%s", out }'
}

drill_pass() {
  DRILL_PASSED=$((DRILL_PASSED + 1))
  DRILL_TOTAL=$((DRILL_TOTAL + 1))
  printf 'PASS  %s\n' "$1"
  return 0
}

drill_fail() {
  DRILL_TOTAL=$((DRILL_TOTAL + 1))
  if [ -n "${2:-}" ]; then
    printf 'FAIL  %s (%s)\n' "$1" "$2"
  else
    printf 'FAIL  %s\n' "$1"
  fi
  return 1
}

drill_expect_eq() {
  if [ "$2" = "$3" ]; then
    drill_pass "$1"
  else
    drill_fail "$1" "expected: $(_drill_flat "${2:-(empty)}"), found: $(_drill_flat "${3:-(empty)}")"
  fi
}

# The actual text always ends with a newline, so an empty value can match a pattern such as ^(x)?$.
drill_expect_match() {
  if printf '%s\n' "$3" | grep -E "$2" >/dev/null 2>&1; then
    drill_pass "$1"
  else
    drill_fail "$1" "found: $(_drill_flat "${3:-(empty)}")"
  fi
}

drill_expect_jp() {
  drill_expect_eq "$1" "$4" "$(drill_jp "$2" "$3")"
}

# Prints exists, absent, or unknown: <reason> for REF.
_drill_probe() {
  local out rc
  # shellcheck disable=SC2086
  out=$(k -n "$NS" get $1 -o name 2>&1) && rc=0 || rc=$?
  if [ "$rc" -eq 0 ]; then
    if printf '%s\n' "$out" | grep -E '^[A-Za-z0-9.-]+/[^[:space:]]+$' >/dev/null; then
      printf 'exists\n'
    else
      printf 'absent\n'
    fi
  elif printf '%s\n' "$out" | grep -E 'NotFound|not found' >/dev/null; then
    printf 'absent\n'
  else
    printf 'unknown: %s\n' "$out"
  fi
}

drill_expect_exists() {
  local r
  r=$(_drill_probe "$2")
  case "$r" in
    exists) drill_pass "$1" ;;
    absent) drill_fail "$1" "not found" ;;
    *) drill_fail "$1" "$(_drill_flat "$r")" ;;
  esac
}

drill_expect_absent() {
  local r
  r=$(_drill_probe "$2")
  case "$r" in
    absent) drill_pass "$1" ;;
    exists) drill_fail "$1" "still present" ;;
    *) drill_fail "$1" "$(_drill_flat "$r")" ;;
  esac
}

drill_expect_rollout_complete() {
  if drill_wait_rollout "$1"; then
    drill_pass "Deployment $1 finished its rollout with all replicas available"
  else
    drill_fail "Deployment $1 finished its rollout with all replicas available" "not complete yet; if it is still progressing, wait and verify again"
  fi
}

# Prints "<uid>:<generation>" recorded for DEPLOY at setup, or nothing.
_drill_seed_entry() {
  k get namespace "$NS" -o "jsonpath={.metadata.annotations.${DRILL_SEED_ANNOTATION}}" 2>/dev/null |
    tr ';' '\n' |
    awk -F= -v n="$1" '$1 == n && !done { print substr($0, length(n) + 2); done = 1 }'
}

drill_expect_not_recreated() {
  local desc="Deployment $1 kept (not deleted and recreated)" rec have
  rec=$(_drill_seed_entry "$1")
  have=$(drill_jp "deployment/$1" '{.metadata.uid}')
  if [ -z "$rec" ]; then
    drill_fail "$desc" "no record of this Deployment from setup"
  elif [ -z "$have" ]; then
    drill_fail "$desc" "Deployment not found"
  elif [ "${rec%%:*}" = "$have" ]; then
    drill_pass "$desc"
  else
    drill_fail "$desc" "Deployment was replaced by a new object"
  fi
}

drill_expect_untouched() {
  local desc="Deployment $1 left unchanged" rec uid gen
  rec=$(_drill_seed_entry "$1")
  uid=$(drill_jp "deployment/$1" '{.metadata.uid}')
  gen=$(drill_jp "deployment/$1" '{.metadata.generation}')
  if [ -z "$rec" ]; then
    drill_fail "$desc" "no record of this Deployment from setup"
  elif [ -z "$uid" ]; then
    drill_fail "$desc" "Deployment not found"
  elif [ "${rec%%:*}" != "$uid" ]; then
    drill_fail "$desc" "Deployment was replaced by a new object"
  elif [ "${rec#*:}" != "$gen" ]; then
    drill_fail "$desc" "Deployment was modified"
  else
    drill_pass "$desc"
  fi
}

# Normalises text for file comparison: CR and trailing blanks removed, trailing blank lines dropped.
_drill_prep() {
  local t
  t=$(printf '%s\n' "$1" | tr -d '\r' | sed 's/[[:space:]]*$//')
  if [ "$2" = sorted ]; then
    t=$(printf '%s\n' "$t" | LC_ALL=C sort)
  fi
  printf '%s' "$t"
}

# EXPECTED holds real newlines; a literal backslash-n sequence is accepted as a line break too.
drill_expect_file() {
  local desc=$1 path=$2 mode=${4:-} want have alt shown
  case "$path" in
    "${HOME:-/nonexistent}"/*) shown="~/${path#"$HOME"/}" ;;
    *) shown=$path ;;
  esac
  if [ ! -f "$path" ]; then
    drill_fail "$desc" "file not found: $shown"
    return 1
  fi
  have=$(_drill_prep "$(cat "$path")" "$mode")
  want=$(_drill_prep "$3" "$mode")
  if [ "$have" != "$want" ] && printf '%s' "$3" | grep -F '\n' >/dev/null; then
    alt=$(_drill_prep "$(printf '%s' "$3" | awk '{ gsub(/\\n/, "\n"); print }')" "$mode")
    [ "$have" = "$alt" ] && want=$alt
  fi
  if [ "$have" = "$want" ]; then
    drill_pass "$desc"
  else
    drill_fail "$desc" "expected: $(_drill_flat "${want:-(empty)}"), found: $(_drill_flat "${have:-(empty)}")"
  fi
}

drill_expect_eventually() {
  local desc=$1 secs=$2 end
  shift 2
  end=$(_drill_wait_end "$secs")
  while :; do
    if "$@" >/dev/null 2>&1; then
      drill_pass "$desc"
      return 0
    fi
    if [ "$(date +%s)" -ge "$end" ]; then
      drill_fail "$desc" "not reached in time"
      return 1
    fi
    sleep 2
  done
}

drill_report() {
  printf 'SCORE %s/%s\n' "$DRILL_PASSED" "$DRILL_TOTAL"
  if [ "$DRILL_TOTAL" -gt 0 ] && [ "$DRILL_PASSED" -eq "$DRILL_TOTAL" ]; then
    printf 'RESULT PASS\n'
    exit 0
  fi
  printf 'RESULT FAIL\n'
  exit 1
}

# Final extension: impersonated authorization check. DESC WANT SUBJECT ARGS...
# WANT is yes or no; ARGS follow "auth can-i", e.g. get configmap cm1 -n NS.
# Extra flags (for example --as-group) go in ARGS; SUBJECT is a single --as value.
drill_expect_can_i() {
  local desc=$1 want=$2 subj=$3 ans
  shift 3
  # shellcheck disable=SC2086
  # can-i prints yes/no on stdout but exits 1 on "no": capture without
  # letting the exit status erase the answer.
  ans=$(k auth can-i "$@" --as="$subj" 2>/dev/null) || true
  if [ -z "$ans" ]; then
    drill_fail "$desc" "can-i gave no answer (cluster or syntax error)"
    return 1
  fi
  if [ "$ans" = "$want" ]; then
    drill_pass "$desc"
  else
    drill_fail "$desc" "expected can-i $want, got: $(_drill_flat "${ans:-(no answer)}")"
  fi
}

# Final extension: expect a Namespace to carry LABEL=value (desc, ns, label, expected).
# Dotted label keys (pod-security.kubernetes.io/enforce) need escaped dots.
drill_expect_ns_label() {
  local have esc
  esc=$(printf '%s' "$3" | sed 's/\./\\./g')
  have=$(k get namespace "$2" -o "jsonpath={.metadata.labels.$esc}" 2>/dev/null) || have=
  drill_expect_eq "$1" "$4" "$have"
}
