# Source this file, do not run it:  source ./context.sh [<id>]
# Works in bash and zsh. Reads tasks.txt next to this file, sets and exports CTX, NS and WORK
# for the chosen task (the first task when no id is given) and prints how each value was chosen.
# It never contacts the cluster, never changes the kubeconfig and leaves the shell options alone,
# so passing -n to kubectl stays your job, as in the exam.

_drill_context_run() {
  _dctx_src=$1
  shift
  _dctx_rc=0
  _dctx_dir=$(CDPATH= cd -P -- "$(dirname -- "$_dctx_src")" >/dev/null 2>&1 && pwd) || _dctx_dir=
  _dctx_reg=$_dctx_dir/tasks.txt
  if [ "$#" -gt 1 ]; then
    printf 'usage: source ./context.sh [<id>]\n' >&2
    _dctx_rc=1
  elif [ -z "$_dctx_dir" ] || [ ! -r "$_dctx_reg" ]; then
    printf 'context.sh: cannot read tasks.txt next to %s\n' "$_dctx_src" >&2
    _dctx_rc=1
  else
    _dctx_row=$(tr -d '\r' <"$_dctx_reg" | ID=${1:-} awk '
      /^[[:space:]]*#/ { next }
      NF == 0 { next }
      (ENVIRON["ID"] == "" || $1 == ENVIRON["ID"]) && !done { print $1, $2; done = 1 }')
    if [ -z "$_dctx_row" ]; then
      if [ -n "${1:-}" ]; then
        _dctx_known=$(tr -d '\r' <"$_dctx_reg" | awk '/^[[:space:]]*#/ { next } NF == 0 { next } { printf "%s%s", sep, $1; sep = " " }')
        printf "context.sh: unknown task id '%s'; known ids: %s\n" "$1" "$_dctx_known" >&2
      else
        printf 'context.sh: tasks.txt lists no tasks\n' >&2
      fi
      _dctx_rc=1
    else
      _dctx_id=${_dctx_row%% *}
      _dctx_ns=${_dctx_row#* }
      _dctx_skill=$(awk '/^---[[:space:]]*$/ { fence++; next } fence == 1 && /^name:/ && !done { sub(/^name:[[:space:]]*/, ""); print; done = 1 }' "$_dctx_dir/SKILL.md" 2>/dev/null | tr -d "\"'\\r ")
      [ -n "$_dctx_skill" ] || _dctx_skill=$(basename -- "$_dctx_dir")
      _dctx_work=${HOME:-}/ckad/${_dctx_skill#ckad-drill-}/$_dctx_id
      if [ -n "${DRILL_CONTEXT:-}" ]; then
        _dctx_ctx=$DRILL_CONTEXT
        _dctx_how='from DRILL_CONTEXT'
      else
        _dctx_ctx=
        if command -v kubectl >/dev/null 2>&1; then
          _dctx_ctx=$(kubectl config current-context 2>/dev/null) || _dctx_ctx=
        fi
        if [ -n "$_dctx_ctx" ]; then
          _dctx_how='current context of the kubeconfig'
        else
          _dctx_how='none selected'
          printf 'context.sh: warning: no kube context is selected (export DRILL_CONTEXT=<name> to choose one)\n' >&2
        fi
      fi
      if [ -n "${1:-}" ]; then
        _dctx_nshow="task $_dctx_id in tasks.txt"
      else
        _dctx_nshow="first task in tasks.txt, $_dctx_id"
      fi
      CTX=$_dctx_ctx
      NS=$_dctx_ns
      WORK=$_dctx_work
      export CTX NS WORK
      printf 'CTX=%s  (%s)\n' "$CTX" "$_dctx_how"
      printf 'NS=%s  (%s)\n' "$NS" "$_dctx_nshow"
      printf 'WORK=%s  (workdir of %s)\n' "$WORK" "$_dctx_id"
    fi
  fi
  set -- "$_dctx_rc"
  unset _dctx_src _dctx_rc _dctx_dir _dctx_reg _dctx_row _dctx_known _dctx_id _dctx_ns _dctx_skill _dctx_work _dctx_ctx _dctx_how _dctx_nshow
  unset -f _drill_context_run
  return "$1"
}

_drill_context_run "${BASH_SOURCE:-$0}" "$@"
