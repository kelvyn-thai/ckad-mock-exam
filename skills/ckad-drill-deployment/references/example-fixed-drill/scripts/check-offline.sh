#!/usr/bin/env bash
# Offline gate for a drill skill (drill kit, byte-identical in every drill skill). Needs no cluster.
#
#   scripts/check-offline.sh
#
# Prints one line per check, PASS|FAIL|SKIP Cn <name>; detail lines under a FAIL are indented.
# Exit 0 when no check failed (SKIP never fails), 1 otherwise.
# Everything skill-specific is read at run time from tasks.txt, questions/, solutions/, manifests/ and SKILL.md.
#   C1 bash syntax            C2 context.sh              C3 portability and library rules
#   C4 Hint-free lint         C5 registry and files      C6 question files
#   C7 solution files         C8 manifest parsing        C9 seed structure
#   C10 seed hygiene          C11 Verifier, solve, hook  C13 links
#   C13 links and hygiene     C14 kit drift              C15 executable bits
# bash 3.2 and BSD/GNU userland only: grep -E, awk, sed without in-place edits, no regex operator in [[ ]].
set -u
export LC_ALL=C

usage() {
  printf 'usage: scripts/check-offline.sh   (no arguments; prints PASS|FAIL|SKIP Cn name per check)\n'
}
case "${1:-}" in
  '') ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac

ROOT=$(cd -P "$(dirname "$0")/.." >/dev/null 2>&1 && pwd) || ROOT=
if [ -z "$ROOT" ] || [ ! -d "$ROOT" ]; then
  printf 'ERROR: cannot resolve the skill root from %s\n' "$0" >&2
  exit 1
fi
SKILL_DIR=${ROOT##*/}
TOPIC=${SKILL_DIR#ckad-drill-}
PARENT=$(dirname "$ROOT")

NL='
'
TAB=$(printf '\t')
MIDDOT=$(printf '\302\267')
EMDASH=$(printf '\342\200\224')
STOP=$(printf '\360\237\233\221')
CP="(${TAB}|[;&|(]|[\$][(])[[:space:]]*"

KIT_FILES='context.sh
setup.sh
reset.sh
verify.sh
cleanup.sh
scripts/common.sh
scripts/lint-questions.sh
scripts/check-offline.sh
scripts/selftest.sh
references/drill-conventions.md'

REQUIRED_FILES='README.md tasks.txt context.sh setup.sh reset.sh verify.sh cleanup.sh questions/part-a-muscle.md questions/part-b-exam.md questions/nightmare.md solutions/part-a-muscle.md solutions/part-b-exam.md solutions/nightmare.md drill-conventions.md coverage.md scripts/common.sh scripts/lint-questions.sh scripts/check-offline.sh scripts/selftest.sh'

COMMON_FUNCS='k drill_die drill_notrun drill_info drill_require_tools drill_require_cluster drill_require drill_ids drill_field drill_resolve_ids drill_ns_owned drill_ns_guard drill_workdir drill_workdir_reset drill_seed drill_reset drill_cleanup drill_wait_ready drill_record_seed drill_use_task drill_begin drill_jp drill_cjp drill_env_source drill_revision drill_current_rs drill_intstr drill_norm drill_wait_rollout drill_pass drill_fail drill_expect_eq drill_expect_match drill_expect_jp drill_expect_exists drill_expect_absent drill_expect_rollout_complete drill_expect_not_recreated drill_expect_untouched drill_expect_file drill_expect_eventually drill_report'

ALLOWED_IMAGES='nginx:1.25-alpine
nginx:1.26-alpine
nginx:1.27-alpine
busybox:1.36
httpd:2.4-alpine'

ALLOWED_URL_PREFIX='https:'"//kubernetes.io/"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/ckad-drill.XXXXXX") || {
  printf 'ERROR: cannot create a temporary directory\n' >&2
  exit 1
}
trap 'rm -rf "$TMP"' EXIT
trap 'exit 1' INT TERM

NPASS=0
NFAIL=0
NSKIP=0
CID=
CNAME=
CFAIL=0
CDETAIL=
CNOTE=

# --- result helpers -------------------------------------------------------------------

begin() {
  CID=$1
  CNAME=$2
  CFAIL=0
  CDETAIL=
  CNOTE=
}

bad() {
  CFAIL=$((CFAIL + 1))
  CDETAIL="$CDETAIL$NL$*"
}

note() {
  CNOTE=$*
}

finish() {
  if [ "$CFAIL" -eq 0 ]; then
    if [ -n "$CNOTE" ]; then
      printf 'PASS %s %s (%s)\n' "$CID" "$CNAME" "$CNOTE"
    else
      printf 'PASS %s %s\n' "$CID" "$CNAME"
    fi
    NPASS=$((NPASS + 1))
  else
    printf 'FAIL %s %s\n' "$CID" "$CNAME"
    printf '%s\n' "$CDETAIL" | awk 'NF { n++; if (n <= 30) printf "     %s\n", $0 } END { if (n > 30) printf "     ... %d more lines\n", n - 30 }'
    NFAIL=$((NFAIL + 1))
  fi
}

skip_check() {
  printf 'SKIP %s %s (%s)\n' "$1" "$2" "$3"
  NSKIP=$((NSKIP + 1))
}

# --- generic helpers ------------------------------------------------------------------

rel() {
  printf '%s' "${1#"$ROOT"/}"
}

# Files of DIR (below the skill root) matching NAME, sorted, one per line.
files_in() {
  find "$ROOT/$1" -maxdepth 1 -type f -name "$2" 2>/dev/null | sort
}

# Copy of FILE with comment lines blanked, so grep -n line numbers stay valid.
nocomment() {
  awk '/^[[:space:]]*#/ { print ""; next } { print }' "$1" >"$2"
}

# Non-comment, non-blank lines of FILE as "LINE:TEXT".
code_lines() {
  awk '!/^[[:space:]]*#/ && NF { print NR ":" $0 }' "$1" 2>/dev/null
}

known_id() {
  printf '%s\n' "$IDS" | grep -Fx -- "$1" >/dev/null 2>&1
}

# Adds the output of a grep as one failure, shortened.
add_hits() {
  if [ -n "$2" ]; then
    bad "$1:$NL$2"
  fi
}

have() {
  command -v "$1" >/dev/null 2>&1
}

# --- registry (read once) ---------------------------------------------------------------

REG=
if [ -r "$ROOT/tasks.txt" ]; then
  REG=$(tr -d '\r' <"$ROOT/tasks.txt" | awk '/^[[:space:]]*#/ { next } NF == 0 { next } { print }')
fi
IDS=$(printf '%s\n' "$REG" | awk 'NF { print $1 }')
printf '%s\n' "$IDS" >"$TMP/ids"

reg_col() {
  printf '%s\n' "$REG" | awk -v id="$1" -v c="$2" '$1 == id { print $c; exit }'
}

# --- C1 -----------------------------------------------------------------------------------

c1() {
  local f n out
  begin C1 'bash -n on every script'
  n=0
  find "$ROOT" -type f -name '*.sh' | sort >"$TMP/c1.list"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    n=$((n + 1))
    out=$(bash -n "$f" 2>&1 </dev/null) || bad "$(rel "$f"): $out"
  done <"$TMP/c1.list"
  [ "$n" -gt 0 ] || bad "no *.sh files found under the skill root"
  finish
}

# --- C2 -----------------------------------------------------------------------------------

ctx_probe() {
  "$1" -c 'cd "$1" || exit 9; probe_id=$2; set --; NS=keep; WORK=keep; unset DRILL_CONTEXT; if [ -n "$probe_id" ]; then . ./context.sh "$probe_id" >/dev/null 2>&1; else . ./context.sh >/dev/null 2>&1; fi; rc=$?; printf "%s|%s|%s\n" "$rc" "$NS" "$WORK"' ctxprobe "$ROOT" "$2" 2>/dev/null </dev/null
}

ctx_behaviour() {
  local sh=$1 id ns want got rc rest first_id first_ns
  while IFS= read -r id; do
    [ -n "$id" ] || continue
    ns=$(reg_col "$id" 2)
    want="0|$ns|${HOME:-}/ckad/$TOPIC/$id"
    got=$(ctx_probe "$sh" "$id")
    [ "$got" = "$want" ] || bad "$sh: source ./context.sh $id gave '$got', expected '$want'"
  done <"$TMP/ids"
  first_id=$(sed -n '1p' "$TMP/ids")
  if [ -n "$first_id" ]; then
    first_ns=$(reg_col "$first_id" 2)
    got=$(ctx_probe "$sh" "")
    rest=${got#*|}
    [ "${got%%|*}" = 0 ] && [ "${rest%%|*}" = "$first_ns" ] || bad "$sh: source ./context.sh without an id gave '$got', expected NS=$first_ns"
  fi
  got=$(ctx_probe "$sh" "no-such-id")
  rc=${got%%|*}
  rest=${got#*|}
  if [ -z "$got" ]; then
    bad "$sh: source ./context.sh with an unknown id ended the shell; it must return non-zero instead"
  elif [ "$rc" = 0 ] || [ "${rest%%|*}" != keep ]; then
    bad "$sh: an unknown id must return non-zero and leave NS unchanged (got '$got')"
  fi
}

# Runs a dispatcher with no kube context (an empty kubeconfig), so it can never reach a cluster.
disp_expect() {
  local s=$1 want=$2 pat=$3 out rc
  shift 3
  if [ ! -f "$ROOT/$s" ]; then
    bad "$s is missing"
    return
  fi
  out=$(env -u DRILL_CONTEXT KUBECONFIG=/dev/null bash "$ROOT/$s" "$@" 2>&1 </dev/null)
  rc=$?
  [ "$rc" -eq "$want" ] || bad "./$s $* exited $rc, expected $want"
  printf '%s\n' "$out" | grep -E "$pat" >/dev/null 2>&1 || bad "./$s $* printed no line matching $pat"
}

c2() {
  local f=$ROOT/context.sh out zsh_ok first_id
  begin C2 'context.sh and dispatchers: syntax, exports, exit codes without a cluster'
  first_id=$(sed -n '1p' "$TMP/ids")
  if [ -n "$first_id" ]; then
    disp_expect verify.sh 2 '^NOT RUN' "$first_id"
    disp_expect setup.sh 2 '^NOT RUN' "$first_id"
    disp_expect reset.sh 2 '^NOT RUN' "$first_id"
    disp_expect cleanup.sh 2 '^NOT RUN'
    disp_expect verify.sh 1 '[Uu]sage' no-such-id
    disp_expect reset.sh 1 '[Uu]sage'
  fi
  if [ ! -f "$f" ]; then
    bad "context.sh is missing"
    finish
    return
  fi
  out=$(sh -n "$f" 2>&1 </dev/null) || bad "sh -n: $out"
  zsh_ok=0
  if have zsh; then
    zsh_ok=1
    out=$(zsh -n "$f" 2>&1 </dev/null) || bad "zsh -n: $out"
  fi
  code_lines "$f" >"$TMP/ctx.code"
  add_hits "context.sh must never exit (it is sourced)" "$(grep -E '(^|[^A-Za-z0-9_])exit([^A-Za-z0-9_]|$)' "$TMP/ctx.code" | head -3)"
  add_hits "context.sh must not set shell options" "$(grep -E 'set[[:space:]]+(-[A-Za-z]*[eu][A-Za-z]*([[:space:]]|$)|-o[[:space:]]+(errexit|nounset))' "$TMP/ctx.code" | head -3)"
  add_hits "context.sh must not change kubeconfig" "$(grep -E 'config[[:space:]]+(set-context|use-context)' "$TMP/ctx.code" | head -3)"
  add_hits "context.sh must not source the kit library" "$(grep -E 'common\.sh' "$TMP/ctx.code" | head -3)"
  if [ -z "$REG" ]; then
    bad "tasks.txt is missing or empty, so the exports of context.sh cannot be checked"
  else
    ctx_behaviour bash
    [ "$zsh_ok" -eq 0 ] || ctx_behaviour zsh
  fi
  if [ "$CFAIL" -eq 0 ] && [ "$zsh_ok" -eq 0 ]; then
    skip_check C2 "$CNAME" "zsh is not installed; sh -n and the bash checks passed"
    return
  fi
  finish
}

# --- C3 -----------------------------------------------------------------------------------

scan_code() {
  local out
  out=$(grep -E -e "$2" "$TMP/code.all" | cut -c1-170 | head -4)
  [ -z "$out" ] || bad "$1:$NL$out"
}

c3() {
  local f common out fn
  begin C3 'portability rules and kit library rules'
  : >"$TMP/code.all"
  find "$ROOT" -type f -name '*.sh' | sort >"$TMP/c3.list"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    awk -v f="$(rel "$f")" -v t="$TAB" '!/^[[:space:]]*#/ && NF { print f ":" NR ":" t $0 }' "$f" >>"$TMP/code.all"
  done <"$TMP/c3.list"
  scan_code 'associative array' '[d]eclare[[:space:]]+-[a-zA-Z]*A|[t]ypeset[[:space:]]+-[a-zA-Z]*A'
  scan_code 'bash 4 array builtins' '(^|[^A-Za-z0-9_])([m]apfile|[r]eadarray)([^A-Za-z0-9_]|$)'
  scan_code 'case-conversion expansion' '[$][{][A-Za-z_][A-Za-z0-9_]*(\[[^]]*\])?(,,?|\^\^?)'
  scan_code 'pipe-ampersand redirect' '[|]&'
  scan_code 'append-both redirect' '&[>][>]'
  scan_code 'coproc' "${CP}[c]oproc[[:space:]]"
  scan_code 'name-reference variable' '[l]ocal[[:space:]]+-[a-zA-Z]*n'
  scan_code 'regex operator inside double brackets' '[[:space:]][=]~[[:space:]]'
  scan_code 'in-place sed' '[s]ed[[:space:]]+(-[A-Za-z]+[[:space:]]+)*(-[A-Za-z]*i|--in-place)'
  scan_code 'Perl-regex grep' '[g]rep[[:space:]]+(-[A-Za-z]+[[:space:]]+)*-[A-Za-z]*P'
  scan_code 'follow-symlinks readlink' '[r]eadlink[[:space:]]+(-[A-Za-z]+[[:space:]]+)*-[A-Za-z]*f'
  scan_code 'GNU-only time limit command' "${CP}[t]imeout[[:space:]]"
  scan_code 'xargs without input guard' '[x]args[[:space:]]+(-[A-Za-z0-9]+[[:space:]]+)*-[A-Za-z]*r([[:space:]]|$)'
  scan_code 'file-status command' "${CP}[s]tat[[:space:]]"
  scan_code 'short base64 decode flag (use the long form)' '[b]ase64[[:space:]]+(-[A-Za-z]+[[:space:]]+)*-[dD]([[:space:]]|$)'
  out=$(grep -E '(^|[^A-Za-z0-9_])[m]ktemp([^A-Za-z0-9_]|$)' "$TMP/code.all" | grep -v 'XXXXXX' | cut -c1-170 | head -4)
  add_hits "temporary file without a template ending in XXXXXX" "$out"
  out=$(grep -E '[$][{][A-Za-z_][A-Za-z0-9_]*\[[@*]\]' "$TMP/code.all" | grep -v '\[[@*]\]+' | cut -c1-170 | head -4)
  add_hits "unguarded array expansion (an empty array fails under set -u on bash 3.2)" "$out"
  common=$ROOT/scripts/common.sh
  if [ ! -f "$common" ]; then
    bad "scripts/common.sh is missing"
  else
    for fn in $COMMON_FUNCS; do
      grep -E "^${fn}[[:space:]]*\(\)" "$common" >/dev/null 2>&1 || bad "scripts/common.sh does not define $fn"
    done
    add_hits "scripts/common.sh must not set shell options at top level" "$(grep -nE '^(set|shopt)[[:space:]]' "$common" | head -3)"
    cat >"$TMP/exit.awk" <<'EOF'
/^[A-Za-z_][A-Za-z0-9_]*[ \t]*\(\)/ { fn = $0; sub(/[ \t]*\(\).*/, "", fn) }
/^}/ { fn = "" }
!/^[ \t]*#/ && /(^|[^A-Za-z0-9_])exit([^A-Za-z0-9_]|$)/ {
  if (fn != "drill_die" && fn != "drill_notrun" && fn != "drill_report") printf "%d: %s\n", NR, $0
}
EOF
    add_hits "scripts/common.sh may only exit inside drill_die, drill_notrun and drill_report" "$(awk -f "$TMP/exit.awk" "$common" | head -4)"
  fi
  finish
}

# --- C4 -----------------------------------------------------------------------------------

lint_expect() {
  local want=$1 profile=$2 text=$3 got
  printf '%s\n' "$text" | bash "$ROOT/scripts/lint-questions.sh" --stdin "$profile" >/dev/null 2>&1
  got=$?
  [ "$got" -eq "$want" ] || bad "lint self-test: profile $profile, expected exit $want, got $got for: $text"
}

c4() {
  local lint=$ROOT/scripts/lint-questions.sh out fence
  begin C4 'Hint-free lint on questions/*.md and its rule self-tests'
  if [ ! -f "$lint" ]; then
    bad "scripts/lint-questions.sh is missing"
    finish
    return
  fi
  out=$(bash "$lint" 2>&1 </dev/null) || bad "$out"
  fence='```'
  lint_expect 1 exam 'Update the Deployment using `kubectl set image`.'
  lint_expect 1 exam 'Run it with --replicas set to three.'
  lint_expect 1 exam 'Change the value under spec.template.spec for the container.'
  lint_expect 1 exam 'Use envFrom to load every key.'
  lint_expect 1 exam "$fence"
  lint_expect 1 exam 'Use a patch to change the image.'
  lint_expect 1 exam 'The Deployment is paused and must reach users.'
  lint_expect 1 exam 'Read .metadata.name for it.'
  lint_expect 0 exam 'In namespace `alpha`, update Deployment `web-app` so container `api` uses image `nginx:1.25`. Ensure the rollout completes successfully.'
  lint_expect 0 exam 'Write the names, one per line, to `~/work/containers.txt`.'
  lint_expect 1 part-a "$fence"
  lint_expect 1 part-a '- **A1.1** Say it. Answer: use it.'
  lint_expect 0 part-a '- **A1.1** What does `kubectl get deploy` print by default?'
  finish
}

# --- C5 -----------------------------------------------------------------------------------

c5() {
  local f name id wait diff seed hook noseed rp
  begin C5 'registry, required files and per-id files agree'
  for f in $REQUIRED_FILES; do
    [ -f "$ROOT/$f" ] || bad "missing file: $f"
  done
  if [ -z "$REG" ]; then
    bad "tasks.txt is missing or has no rows"
    finish
    return
  fi
  cat >"$TMP/reg.awk" <<'EOF'
{
  n++
  if (NF != 6) { printf "tasks.txt row %d has %d columns, expected 6 (id namespace difficulty minutes needs wait)\n", n, NF; next }
  if ($1 !~ /^(task|nightmare)-[0-9][0-9]$/) printf "tasks.txt row %d: id %s is not task-NN or nightmare-NN\n", n, $1
  if ($2 !~ /^[a-z0-9]([-a-z0-9]*[a-z0-9])?$/) printf "tasks.txt row %d: %s is not a valid namespace name\n", n, $2
  if ($3 != "Hard" && $3 != "Nightmare") printf "tasks.txt row %d: difficulty %s is not Hard or Nightmare\n", n, $3
  if ($4 !~ /^[0-9]+$/) printf "tasks.txt row %d: minutes %s is not a number\n", n, $4
  if ($5 != "-" && $5 !~ /^[a-z][a-z-]*(,[a-z][a-z-]*)*$/) printf "tasks.txt row %d: needs %s is not - or a keyword list\n", n, $5
  if ($6 != "available" && $6 != "created") printf "tasks.txt row %d: wait %s is not available or created\n", n, $6
  if ($1 in seen) printf "tasks.txt row %d: duplicate id %s\n", n, $1
  seen[$1] = 1
  if ($2 in ns) printf "tasks.txt: namespace %s is used by both %s and %s\n", $2, ns[$2], $1
  ns[$2] = $1
}
EOF
  add_hits "tasks.txt" "$(printf '%s\n' "$REG" | awk -f "$TMP/reg.awk")"
  noseed=
  while IFS= read -r id; do
    [ -n "$id" ] || continue
    [ -f "$ROOT/scripts/verify-$id.sh" ] || bad "missing scripts/verify-$id.sh"
    [ -f "$ROOT/solutions/solve-$id.sh" ] || bad "missing solutions/solve-$id.sh"
    wait=$(reg_col "$id" 6)
    diff=$(reg_col "$id" 3)
    seed=$ROOT/manifests/$id.yaml
    hook=$ROOT/scripts/seed-$id.sh
    if [ ! -f "$seed" ]; then
      if [ "$wait" = available ] || [ "$diff" = Nightmare ]; then
        bad "missing manifests/$id.yaml (a wait of available and every Nightmare task need seeded objects)"
      else
        noseed="$noseed $id"
      fi
      [ ! -f "$hook" ] || bad "scripts/seed-$id.sh exists but manifests/$id.yaml does not"
    fi
  done <"$TMP/ids"
  files_in scripts '*' >"$TMP/c5.scripts"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    name=${f##*/}
    case "$name" in
      common.sh | lint-questions.sh | check-offline.sh | selftest.sh) ;;
      verify-*.sh)
        id=${name#verify-}
        id=${id%.sh}
        known_id "$id" || bad "scripts/$name names the id $id, which tasks.txt does not list"
        ;;
      seed-*.sh)
        id=${name#seed-}
        id=${id%.sh}
        known_id "$id" || bad "scripts/$name names the id $id, which tasks.txt does not list"
        ;;
      .*) ;;
      *) bad "unexpected file scripts/$name (scripts/ holds the four kit scripts, verify-<id>.sh and seed-<id>.sh)" ;;
    esac
  done <"$TMP/c5.scripts"
  files_in solutions '*' >"$TMP/c5.solutions"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    name=${f##*/}
    case "$name" in
      part-a-muscle.md | part-b-exam.md | nightmare.md) ;;
      solve-*.sh)
        id=${name#solve-}
        id=${id%.sh}
        known_id "$id" || bad "solutions/$name names the id $id, which tasks.txt does not list"
        ;;
      .*) ;;
      *) bad "unexpected file solutions/$name" ;;
    esac
  done <"$TMP/c5.solutions"
  files_in questions '*' >"$TMP/c5.questions"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    name=${f##*/}
    case "$name" in
      part-a-muscle.md | part-b-exam.md | nightmare.md | .*) ;;
      *) bad "unexpected file questions/$name" ;;
    esac
  done <"$TMP/c5.questions"
  files_in manifests '*' >"$TMP/c5.manifests"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    name=${f##*/}
    case "$name" in
      .*) continue ;;
      *--*) id=${name%%--*} ;;
      *.yaml) id=${name%.yaml} ;;
      *)
        bad "unexpected file manifests/$name (use <id>.yaml or <id>--<file>)"
        continue
        ;;
    esac
    known_id "$id" || bad "manifests/$name names the id $id, which tasks.txt does not list"
  done <"$TMP/c5.manifests"
  find "$ROOT" -mindepth 2 -type d | sort >"$TMP/c5.deep"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    bad "directory nested too deep: $(rel "$f") (every directory is a direct child of the skill root)"
  done <"$TMP/c5.deep"
  rp=$ROOT/coverage.md
  if [ -f "$rp" ]; then
    grep -oE '(task|nightmare)-[0-9][0-9]' "$rp" | sort -u >"$TMP/cov.ids"
    while IFS= read -r id; do
      [ -n "$id" ] || continue
      known_id "$id" || bad "coverage.md names the unknown id $id"
    done <"$TMP/cov.ids"
    while IFS= read -r id; do
      [ -n "$id" ] || continue
      grep -Fx -- "$id" "$TMP/cov.ids" >/dev/null 2>&1 || bad "coverage.md never mentions $id"
    done <"$TMP/ids"
    if [ -f "$ROOT/questions/part-a-muscle.md" ]; then
      grep -oE '^- \*\*A[1-9]\.[1-5]\*\*' "$ROOT/questions/part-a-muscle.md" | sed -e 's/^- \*\*//' -e 's/\*\*$//' >"$TMP/pa.ids"
      awk '{ n = split($0, t, /[^A-Za-z0-9.]+/); for (i = 1; i <= n; i++) { sub(/\.+$/, "", t[i]); if (t[i] ~ /^A[1-9]\.[1-5]$/) print t[i] } }' "$rp" | sort -u >"$TMP/cov.pa"
      while IFS= read -r id; do
        [ -n "$id" ] || continue
        grep -Fx -- "$id" "$TMP/pa.ids" >/dev/null 2>&1 || bad "coverage.md names the unknown Part A id $id"
      done <"$TMP/cov.pa"
    fi
  fi
  if [ -n "$noseed" ]; then
    note "$(grep -c . "$TMP/ids") ids; no seed manifest for:$noseed"
  else
    note "$(grep -c . "$TMP/ids") ids"
  fi
  finish
}

# --- C6 -----------------------------------------------------------------------------------

c6() {
  local f out cnt_a cnt_b cnt_n n
  begin C6 'question files: Part A items, headings and meta lines against the registry'
  cnt_a=0
  cnt_b=0
  cnt_n=0
  f=$ROOT/questions/part-a-muscle.md
  if [ ! -f "$f" ]; then
    bad "questions/part-a-muscle.md is missing"
  else
    cat >"$TMP/qa.awk" <<'EOF'
{ sub(/\r$/, "") }
/^## Set A[1-9][ \t]*$/ {
  sets++
  s = substr($0, 9); sub(/[ \t]+$/, "", s)
  if ((s + 0) != sets) printf "questions/part-a-muscle.md:%d: heading %s is out of order (expected Set A%d)\n", NR, $0, sets
  cur = s + 0
  next
}
/^## / { printf "questions/part-a-muscle.md:%d: unexpected heading %s\n", NR, $0; next }
/^- \*\*A[1-9]\.[1-5]\*\* / {
  id = $2
  gsub(/\*/, "", id)
  sid = id
  sub(/^A/, "", sid)
  split(sid, q, ".")
  if (!sets) { printf "questions/part-a-muscle.md:%d: item %s comes before the first Set heading\n", NR, id; next }
  cnt[cur]++
  tot++
  if ((q[1] + 0) != cur || (q[2] + 0) != cnt[cur]) printf "questions/part-a-muscle.md:%d: item %s is out of order (expected A%d.%d)\n", NR, id, cur, cnt[cur]
  next
}
END {
  if (sets != 9) printf "questions/part-a-muscle.md: expected 9 Set headings, found %d\n", sets
  for (i = 1; i <= 9; i++) if (cnt[i] != 5) printf "questions/part-a-muscle.md: Set A%d has %d items, expected 5\n", i, cnt[i] + 0
  if (tot != 45) printf "questions/part-a-muscle.md: expected 45 items, found %d\n", tot
  printf "COUNT %d\n", tot
}
EOF
    out=$(awk -f "$TMP/qa.awk" "$f")
    cnt_a=$(printf '%s\n' "$out" | awk '/^COUNT / { print $2 }')
    add_hits "Part A" "$(printf '%s\n' "$out" | grep -v '^COUNT ')"
  fi
  cat >"$TMP/qb.awk" <<'EOF'
NR == FNR {
  split($0, p, "\t")
  eid[++ne] = p[1]
  emeta[p[1]] = p[2]
  next
}
{ sub(/\r$/, "") }
function check_pending() {
  if (pending != "") printf "%s:%d: the line after heading ## %s must be: %s\n", label, pline, pending, emeta[pending]
  pending = ""
}
/^## / {
  check_pending()
  id = substr($0, 4)
  sub(/[ \t]+$/, "", id)
  nh++
  head[nh] = id
  pending = id
  pline = FNR + 1
  want_meta = 1
  next
}
want_meta == 1 {
  want_meta = 0
  if ($0 == emeta[pending]) pending = ""
  else { printf "%s:%d: the line after heading ## %s must be: %s\n", label, FNR, pending, emeta[pending]; pending = "" }
}
END {
  check_pending()
  m = (nh > ne) ? nh : ne
  for (i = 1; i <= m; i++) if (head[i] != eid[i]) printf "%s: heading %d is '%s', expected '%s'\n", label, i, (head[i] == "" ? "(none)" : "## " head[i]), (eid[i] == "" ? "(none)" : "## " eid[i])
  printf "COUNT %d\n", nh
}
EOF
  for n in task nightmare; do
    printf '%s\n' "$REG" | awk -v pre="$n" -v dot="$MIDDOT" 'index($1, pre "-") == 1 { printf "%s\tDifficulty: %s %s Target: %s min %s Namespace: %s\n", $1, $3, dot, $4, dot, $2 }' >"$TMP/exp.$n"
    case "$n" in
      task) f=$ROOT/questions/part-b-exam.md ;;
      *) f=$ROOT/questions/nightmare.md ;;
    esac
    if [ ! -f "$f" ]; then
      bad "$(rel "$f") is missing"
      continue
    fi
    if [ ! -s "$TMP/exp.$n" ]; then
      [ "$(grep -c '^## ' "$f")" -eq 0 ] || bad "$(rel "$f") has headings but tasks.txt lists no $n- ids"
      continue
    fi
    out=$(awk -v label="$(rel "$f")" -f "$TMP/qb.awk" "$TMP/exp.$n" "$f")
    case "$n" in
      task) cnt_b=$(printf '%s\n' "$out" | awk '/^COUNT / { print $2 }') ;;
      *) cnt_n=$(printf '%s\n' "$out" | awk '/^COUNT / { print $2 }') ;;
    esac
    add_hits "$(rel "$f")" "$(printf '%s\n' "$out" | grep -v '^COUNT ')"
  done
  if [ -f "$ROOT/README.md" ] && [ -n "$cnt_a" ] && [ -n "$cnt_b" ] && [ -n "$cnt_n" ]; then
    for n in "$cnt_a" "$cnt_b" "$cnt_n"; do
      grep -E "(^|[^0-9])$n([^0-9]|$)" "$ROOT/README.md" >/dev/null 2>&1 || bad "README.md does not state the count $n"
    done
  fi
  [ "$CFAIL" -ne 0 ] || note "Part A $cnt_a items, Part B $cnt_b tasks, Nightmare $cnt_n tasks"
  finish
}

# --- C7 -----------------------------------------------------------------------------------

c7() {
  local n f out ids
  begin C7 'solution files: sections, markers and Part A items'
  cat >"$TMP/sb.awk" <<'EOF'
BEGIN {
  n = split(ids, want, " ")
  for (i = 1; i <= n; i++) wanted[want[i]] = 1
}
{ sub(/\r$/, "") }
/^[ \t]*(```|~~~)/ {
  if (infence) infence = 0
  else { infence = 1; if (sub_h == "### Fastest (CKAD)") ffence[cur]++ }
  next
}
infence { next }
/^## / { cur = substr($0, 4); sub(/[ \t]+$/, "", cur); seen[cur]++; sub_h = ""; next }
/^### / {
  sub_h = $0
  sub(/[ \t]+$/, "", sub_h)
  if (sub_h == "### Fastest (CKAD)") fastest[cur]++
  else if (index(sub_h, "### Alternative " dash " ") == 1 || index(sub_h, "### Alternative - ") == 1) alt[cur]++
  else if (sub_h == "### Trade-offs") trade[cur]++
  else if (sub_h == "### Traps") traps[cur]++
  else if (sub_h == "### Verify") verify[cur]++
  next
}
END {
  for (i = 1; i <= n; i++) {
    id = want[i]
    if (!(id in seen)) { printf "%s: no section '## %s'\n", label, id; continue }
    if (seen[id] > 1) printf "%s: section '## %s' appears %d times\n", label, id, seen[id]
    if (fastest[id] != 1) printf "%s: '## %s' needs exactly one '### Fastest (CKAD)' (found %d)\n", label, id, fastest[id]
    if (ffence[id] < 1) printf "%s: '## %s' has no fenced block under '### Fastest (CKAD)'\n", label, id
    if (alt[id] < 1) printf "%s: '## %s' needs at least one '### Alternative - <method>'\n", label, id
    if (trade[id] != 1) printf "%s: '## %s' needs exactly one '### Trade-offs' (found %d)\n", label, id, trade[id]
    if (traps[id] != 1) printf "%s: '## %s' needs exactly one '### Traps' (found %d)\n", label, id, traps[id]
    if (verify[id] != 1) printf "%s: '## %s' needs exactly one '### Verify' (found %d)\n", label, id, verify[id]
  }
  for (id in seen) if (!(id in wanted)) printf "%s: section '## %s' is not in tasks.txt\n", label, id
}
EOF
  for n in task nightmare; do
    case "$n" in
      task) f=$ROOT/solutions/part-b-exam.md ;;
      *) f=$ROOT/solutions/nightmare.md ;;
    esac
    if [ ! -f "$f" ]; then
      bad "$(rel "$f") is missing"
      continue
    fi
    ids=$(printf '%s\n' "$IDS" | grep "^$n-" | tr '\n' ' ')
    add_hits "$(rel "$f")" "$(awk -v ids="$ids" -v label="$(rel "$f")" -v dash="$EMDASH" -f "$TMP/sb.awk" "$f")"
  done
  f=$ROOT/solutions/part-a-muscle.md
  if [ ! -f "$f" ]; then
    bad "solutions/part-a-muscle.md is missing"
  else
    cat >"$TMP/sa.awk" <<'EOF'
BEGIN {
  dot = dot_in
  nk = split("command field what-if difference jsonpath imperative-declarative", kl, " ")
  for (i = 1; i <= nk; i++) valid[kl[i]] = 1
  lead = " " dot " Kind: "
}
{ sub(/\r$/, "") }
/^## Set A[1-9]([ \t]|$)/ { sets++; cur = ""; next }
/^## / { cur = ""; next }
/^- \*\*A[1-9]\.[1-5]\*\*/ {
  match($0, /^- \*\*A[1-9]\.[1-5]\*\*/)
  id = substr($0, 5, RLENGTH - 6)
  rest = substr($0, RLENGTH + 1)
  seq++
  cur = id
  pos[id] = seq
  s = int((seq - 1) / 5) + 1
  q = (seq - 1) % 5 + 1
  if (id != "A" s "." q) printf "solutions/part-a-muscle.md:%d: item %s is out of order (expected A%d.%d)\n", NR, id, s, q
  if (index(rest, lead) != 1) { printf "solutions/part-a-muscle.md:%d: item %s must read '- **%s** %s Kind: <kind>'\n", NR, id, id, dot; next }
  kind = substr(rest, length(lead) + 1)
  sub(/[ \t]+$/, "", kind)
  if (!(kind in valid)) { printf "solutions/part-a-muscle.md:%d: item %s has the unknown kind '%s'\n", NR, id, kind; next }
  kinds[kind]++
  next
}
/^  - Answer:/ { if (cur != "") hasans[cur] = 1; next }
/^  - Partial:/ { if (cur != "") haspar[cur] = 1; next }
END {
  if (sets != 9) printf "solutions/part-a-muscle.md: expected 9 Set headings, found %d\n", sets
  if (seq != 45) printf "solutions/part-a-muscle.md: expected 45 items, found %d\n", seq
  for (id in pos) {
    if (!(id in hasans)) printf "solutions/part-a-muscle.md: item %s has no '  - Answer:' line\n", id
    if (!(id in haspar)) printf "solutions/part-a-muscle.md: item %s has no '  - Partial:' line\n", id
  }
  for (i = 1; i <= nk; i++) if (kinds[kl[i]] < 1) printf "solutions/part-a-muscle.md: no item has the kind %s\n", kl[i]
  s = ""
  for (i = 1; i <= nk; i++) s = s (i > 1 ? ", " : "") kl[i] " " (kinds[kl[i]] + 0)
  printf "NOTE kinds: %s\n", s
}
EOF
    out=$(awk -v dot_in="$MIDDOT" -f "$TMP/sa.awk" "$f")
    add_hits "Part A solutions" "$(printf '%s\n' "$out" | grep -v '^NOTE ')"
    [ "$CFAIL" -ne 0 ] || note "$(printf '%s\n' "$out" | sed -n 's/^NOTE //p')"
  fi
  finish
}

# --- C8 -----------------------------------------------------------------------------------

c8() {
  local f out n
  if ! have kubectl; then
    skip_check C8 'every manifests/* file parses offline' 'kubectl is not installed'
    return
  fi
  begin C8 'every manifests/* file parses offline'
  files_in manifests '*' >"$TMP/c8.list"
  n=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    case "${f##*/}" in .*) continue ;; esac
    n=$((n + 1))
    out=$(KUBECONFIG=/dev/null kubectl patch -f "$f" --local --type=merge -p '{}' -o name 2>&1 </dev/null) || {
      bad "$(rel "$f"): $(printf '%s' "$out" | head -2 | tr '\n' ' ')"
      continue
    }
    printf '%s\n' "$out" | grep -E '^[A-Za-z0-9.]+/[^[:space:]]+$' >/dev/null 2>&1 || bad "$(rel "$f"): no objects were parsed"
  done <"$TMP/c8.list"
  [ "$n" -gt 0 ] || bad "manifests/ holds no files"
  [ "$CFAIL" -ne 0 ] || note "$n files"
  finish
}

# --- C9 -----------------------------------------------------------------------------------

c9() {
  local f out json rc n
  if ! have jq; then
    skip_check C9 'seed manifests: kinds, namespaces, apps/v1, selectors, images' 'jq is not installed'
    return
  fi
  if ! have kubectl; then
    skip_check C9 'seed manifests: kinds, namespaces, apps/v1, selectors, images' 'kubectl is needed to convert the manifests to JSON'
    return
  fi
  begin C9 'seed manifests: kinds, namespaces, apps/v1, selectors, images'
  cat >"$TMP/seed.jq" <<'EOF'
["Deployment","ReplicaSet","Pod","ConfigMap","Secret","Service","PersistentVolumeClaim"] as $ok
| (if type == "object" and .kind == "List" then .items[] else . end)
| . as $o
| ($o.kind // "?") as $k
| ($k + "/" + (($o.metadata // {}).name // "?")) as $who
| (
    (if ($ok | index($k)) == null then "\($who): kind \($k) is not allowed in a seed" else empty end),
    (if (($o.metadata // {}) | has("namespace")) then "\($who): metadata.namespace must not be set" else empty end),
    (if ($k == "Deployment" or $k == "ReplicaSet") and $o.apiVersion != "apps/v1" then "\($who): apiVersion must be apps/v1" else empty end),
    (if $k == "Deployment" or $k == "ReplicaSet" then
        (($o.spec.selector.matchLabels // {}) as $sel
         | ($o.spec.template.metadata.labels // {}) as $tl
         | if ($sel | length) == 0 then "\($who): selector.matchLabels is missing"
           elif ($sel | to_entries | all(. as $e | $tl[$e.key] == $e.value)) then empty
           else "\($who): selector.matchLabels is not a subset of the template labels" end)
      else empty end),
    ((if $k == "Pod" then $o.spec elif ($k == "Deployment" or $k == "ReplicaSet") then $o.spec.template.spec else null end) as $ps
     | if $ps == null then empty else
         (if $ps.terminationGracePeriodSeconds != 5 then "\($who): terminationGracePeriodSeconds must be 5" else empty end),
         ((($ps.containers // []) + ($ps.initContainers // []))[]
          | (.image // "") as $img
          | if ($img | test(":[^/:]+$") | not) then "\($who): image \($img) has no tag"
            elif ($img | test(":latest$")) then "\($who): image \($img) uses latest"
            else empty end)
       end)
  )
EOF
  n=0
  files_in manifests '*.yaml' >"$TMP/c9.list"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    case "${f##*/}" in *--*) continue ;; esac
    n=$((n + 1))
    json=$(KUBECONFIG=/dev/null kubectl patch -f "$f" --local --type=merge -p '{}' -o json 2>/dev/null </dev/null) || {
      bad "$(rel "$f"): cannot be parsed (see C8)"
      continue
    }
    out=$(printf '%s\n' "$json" | jq -r -f "$TMP/seed.jq" 2>&1)
    rc=$?
    if [ "$rc" -ne 0 ]; then
      bad "$(rel "$f"): jq failed: $(printf '%s' "$out" | head -2 | tr '\n' ' ')"
    elif [ -n "$out" ]; then
      printf '%s\n' "$out" | sed "s|^|$(rel "$f"): |" >"$TMP/c9.out"
      bad "$(cat "$TMP/c9.out")"
    fi
  done <"$TMP/c9.list"
  [ "$n" -gt 0 ] || bad "manifests/ holds no seed manifest"
  [ "$CFAIL" -ne 0 ] || note "$n seed files"
  finish
}

# --- C10 ----------------------------------------------------------------------------------

c10() {
  local f out img
  begin C10 'seed hygiene: comment-free manifests and hooks, no solution words, allowed images'
  files_in manifests '*' >"$TMP/c10.manifests"
  files_in scripts 'seed-*.sh' >"$TMP/c10.hooks"
  : >"$TMP/c10.all"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    case "${f##*/}" in .*) continue ;; esac
    printf '%s\n' "$f" >>"$TMP/c10.all"
    out=$(grep -nE '^[[:space:]]*#' "$f" | head -3)
    add_hits "$(rel "$f"): comment line" "$out"
  done <"$TMP/c10.manifests"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    printf '%s\n' "$f" >>"$TMP/c10.all"
    out=$(awk 'NR > 1 && /^[ \t]*#/ { printf "%d:%s\n", NR, $0 }' "$f" | head -3)
    add_hits "$(rel "$f"): comment line after line 1" "$out"
  done <"$TMP/c10.hooks"
  if [ -s "$TMP/c10.all" ]; then
    out=$(xargs grep -niwE 'broken|wrong|fixme|todo|solution|answer|hint|typo|incorrect|fix|fixed' <"$TMP/c10.all" 2>/dev/null | sed "s|^$ROOT/||" | cut -c1-170 | head -5)
    add_hits "solution or defect words in seeds and hooks" "$out"
  fi
  : >"$TMP/c10.images"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    case "${f##*/}" in .*) continue ;; esac
    grep -E '^[[:space:]-]*image:[[:space:]]' "$f" | awk '{ sub(/^[ \t-]*image:[ \t]*/, ""); sub(/[ \t]+#.*$/, ""); gsub(/["\047]/, ""); sub(/[ \t]+$/, ""); print }' >>"$TMP/c10.images"
  done <"$TMP/c10.manifests"
  sort -u "$TMP/c10.images" >"$TMP/c10.images.u"
  printf '%s\n' "$ALLOWED_IMAGES" >"$TMP/c10.allowed"
  while IFS= read -r img; do
    [ -n "$img" ] || continue
    grep -Fx -- "$img" "$TMP/c10.allowed" >/dev/null 2>&1 || bad "manifests use the image $img, which is not on the allow-list"
  done <"$TMP/c10.images.u"
  finish
}

# --- C11 ----------------------------------------------------------------------------------

c11() {
  local f id name n out last used fn
  begin C11 'Verifier, reference solve and hook rules'
  cat >"$TMP/desc.awk" <<'EOF'
function firstarg(s,    c, i, out, ch) {
  sub(/^[ \t]+/, "", s)
  c = substr(s, 1, 1)
  if (c == "\"") {
    out = ""
    for (i = 2; i <= length(s); i++) {
      ch = substr(s, i, 1)
      if (ch == "\\") { out = out substr(s, i, 2); i++; continue }
      if (ch == "\"") break
      out = out ch
    }
    return out
  }
  if (c == "\047") {
    i = index(substr(s, 2), "\047")
    if (i == 0) return substr(s, 2)
    return substr(s, 2, i - 1)
  }
  return ""
}
function forbidden(d) {
  if (index(d, "kubectl")) return "kubectl"
  if (index(d, "--")) return "--"
  if (index(d, "spec.")) return "spec."
  if (index(d, "metadata.")) return "metadata."
  if (index(d, "template.")) return "template."
  if (index(d, ".containers")) return ".containers"
  return ""
}
!/^[ \t]*#/ {
  line = $0
  while (match(line, /(^|[^A-Za-z0-9_])drill_(expect_(eq|match|jp|exists|absent|file|eventually)|pass|fail)([ \t]|$)/)) {
    rest = substr(line, RSTART + RLENGTH)
    d = firstarg(rest)
    w = forbidden(d)
    if (w != "") printf "%s:%d: check description contains %s: %s\n", label, NR, w, d
    line = rest
  }
}
EOF
  awk '/^[A-Za-z_][A-Za-z0-9_]*[ \t]*\(\)/ { n = $0; sub(/[ \t]*\(\).*/, "", n); print n }' "$ROOT/scripts/common.sh" 2>/dev/null | sort -u >"$TMP/defined.fns"
  files_in scripts 'verify-*.sh' >"$TMP/c11.verify"
  n=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    name=${f##*/}
    id=${name#verify-}
    id=${id%.sh}
    n=$((n + 1))
    grep -E 'common\.sh' "$f" >/dev/null 2>&1 || bad "scripts/$name does not source common.sh"
    grep -E "(^|[;&[:space:]])drill_begin[[:space:]]+[\"']?$id[\"']?([[:space:]]|\$)" "$f" >/dev/null 2>&1 || bad "scripts/$name does not call drill_begin $id with its own id"
    last=$(awk 'NF { l = $0 } END { print l }' "$f" | sed -e 's/[[:space:]]*$//')
    [ "$last" = drill_report ] || bad "scripts/$name must end with drill_report (last line is '$last')"
    nocomment "$f" "$TMP/v.nc"
    out=$(grep -cE '(^|[^A-Za-z0-9_])drill_(expect_[a-z_]+|pass|fail)([[:space:]]|$)' "$TMP/v.nc")
    [ "${out:-0}" -ge 5 ] || bad "scripts/$name makes only ${out:-0} check calls; at least 5 are required"
    add_hits "scripts/$name must not use set -e" "$(grep -nE '^[[:space:]]*set[[:space:]]+-[a-zA-Z]*e' "$TMP/v.nc" | head -2)"
    out=$(grep -nE '(^|[;&|(]|[$][(])[[:space:]]*(k|kubectl)[[:space:]].*[^A-Za-z0-9_.-](create|apply|patch|edit|delete|replace|set|scale|label|annotate|expose|run|cordon|taint)([^A-Za-z0-9_.-]|$)' "$TMP/v.nc" | cut -c1-170 | head -3)
    add_hits "scripts/$name: mutating kubectl call in a Verifier" "$out"
    out=$(grep -nE '(^|[;&|(]|[$][(])[[:space:]]*(k|kubectl)[[:space:]].*[[:space:]]rollout[[:space:]]+(undo|pause|resume|restart)([^A-Za-z0-9_-]|$)' "$TMP/v.nc" | cut -c1-170 | head -3)
    add_hits "scripts/$name: mutating rollout call in a Verifier" "$out"
    add_hits "scripts/$name" "$(awk -v label="scripts/$name" -f "$TMP/desc.awk" "$f" | head -4)"
  done <"$TMP/c11.verify"
  [ "$n" -gt 0 ] || bad "no scripts/verify-<id>.sh found"
  files_in solutions 'solve-*.sh' >"$TMP/c11.solve"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    name=${f##*/}
    id=${name#solve-}
    id=${id%.sh}
    grep -E 'scripts/common\.sh' "$f" >/dev/null 2>&1 || bad "solutions/$name does not source scripts/common.sh"
    grep -E "drill_use_task[[:space:]]+[\"']?$id[\"']?([[:space:]]|\$)" "$f" >/dev/null 2>&1 || bad "solutions/$name does not call drill_use_task $id with its own id"
    nocomment "$f" "$TMP/s.nc"
    add_hits "solutions/$name calls drill_use_task for another id" "$(grep -nE 'drill_use_task[[:space:]]+' "$TMP/s.nc" | grep -vE "drill_use_task[[:space:]]+[\"']?$id[\"']?([[:space:]]|\$)" | head -2)"
    out=$(grep -nE "(^|[;&|(]|[\$][(])[[:space:]]*(k|kubectl)[[:space:]].*[[:space:]]edit([[:space:]]|\$)|(^|[;&|(]|[\$][(])[[:space:]]*(vi|vim|nano|emacs|read)[[:space:]]" "$TMP/s.nc" | cut -c1-170 | head -3)
    add_hits "solutions/$name uses an interactive command" "$out"
  done <"$TMP/c11.solve"
  files_in scripts 'seed-*.sh' >"$TMP/c11.hooks"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    grep -E 'common\.sh' "$f" >/dev/null 2>&1 || bad "scripts/${f##*/} does not source common.sh"
  done <"$TMP/c11.hooks"
  : >"$TMP/c11.users"
  find "$ROOT/scripts" "$ROOT/solutions" -maxdepth 1 -type f -name '*.sh' ! -name common.sh 2>/dev/null | sort >>"$TMP/c11.users"
  for fn in setup.sh reset.sh verify.sh cleanup.sh; do
    [ ! -f "$ROOT/$fn" ] || printf '%s\n' "$ROOT/$fn" >>"$TMP/c11.users"
  done
  [ -s "$TMP/defined.fns" ] || : >"$TMP/c11.users"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    nocomment "$f" "$TMP/u.nc"
    grep -oE '(^|[^A-Za-z0-9_])drill_[a-z0-9_]+' "$TMP/u.nc" | sed 's/^[^d]*//' | sort -u >"$TMP/u.used"
    awk '/^[A-Za-z_][A-Za-z0-9_]*[ \t]*\(\)/ { n = $0; sub(/[ \t]*\(\).*/, "", n); print n }' "$f" >"$TMP/u.local"
    while IFS= read -r used; do
      [ -n "$used" ] || continue
      grep -Fx -- "$used" "$TMP/defined.fns" >/dev/null 2>&1 && continue
      grep -Fx -- "$used" "$TMP/u.local" >/dev/null 2>&1 && continue
      bad "$(rel "$f") uses $used, which scripts/common.sh does not define"
    done <"$TMP/u.used"
  done <"$TMP/c11.users"
  finish
}

# --- C13 ----------------------------------------------------------------------------------

c13() {
  local f dir t path out n
  begin C13 'relative Markdown links resolve; no private data or external links'
  find "$ROOT" -type f -name '*.md' | sort >"$TMP/c13.list"
  n=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    dir=${f%/*}
    grep -oE '\]\([^) ]+\)' "$f" | sed -e 's/^](//' -e 's/)$//' >"$TMP/c13.targets"
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      case "$t" in
        http:* | https:* | mailto:* | '#'* | '<'*) continue ;;
      esac
      path=${t%%#*}
      path=${path%%\?*}
      [ -n "$path" ] || continue
      n=$((n + 1))
      [ -e "$dir/$path" ] || bad "$(rel "$f"): link target $t does not exist"
    done <"$TMP/c13.targets"
  done <"$TMP/c13.list"
  out=$(grep -rIniE -e '/[U]sers/|BEGIN [A-Z ]*PRIVATE [K]EY|[A]KIA|sk_[l]ive|gh[p]_' "$ROOT" 2>/dev/null | sed "s|^$ROOT/||" | cut -c1-160 | head -5)
  add_hits "private data" "$out"
  out=$(grep -rIohE 'https?:/{2}[^ )>]+' "$ROOT" 2>/dev/null | sort -u | grep -v "^$ALLOWED_URL_PREFIX" | head -5)
  add_hits "external links other than $ALLOWED_URL_PREFIX" "$out"
  [ "$CFAIL" -ne 0 ] || note "$n relative links"
  finish
}

# --- C14 ----------------------------------------------------------------------------------

c14() {
  local d p f nsib ncmp
  nsib=0
  ncmp=0
  : >"$TMP/c14.drift"
  for d in "$PARENT"/ckad-drill-*/; do
    [ -d "$d" ] || continue
    p=$(cd -P "$d" >/dev/null 2>&1 && pwd) || continue
    [ "$p" != "$ROOT" ] || continue
    nsib=$((nsib + 1))
    printf '%s\n' "$KIT_FILES" >"$TMP/c14.kit"
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      [ -f "$p/$f" ] || continue
      ncmp=$((ncmp + 1))
      [ -f "$ROOT/$f" ] || continue
      cmp -s "$ROOT/$f" "$p/$f" || printf 'kit file %s differs from the one in %s\n' "$f" "${p##*/}" >>"$TMP/c14.drift"
    done <"$TMP/c14.kit"
  done
  if [ "$nsib" -eq 0 ]; then
    skip_check C14 'kit files match every sibling drill skill' 'no sibling ckad-drill-* skill found next to this one'
    return
  fi
  begin C14 'kit files match every sibling drill skill'
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    bad "$f"
  done <"$TMP/c14.drift"
  [ "$CFAIL" -ne 0 ] || note "$nsib siblings, $ncmp files compared"
  finish
}

# --- C15 ----------------------------------------------------------------------------------

c15() {
  local f rp want first
  begin C15 'executable bits and shebangs'
  find "$ROOT" -type f ! -name '.*' | sort >"$TMP/c15.list"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    rp=$(rel "$f")
    case "$rp" in
      setup.sh | reset.sh | verify.sh | cleanup.sh | scripts/lint-questions.sh | scripts/check-offline.sh | scripts/selftest.sh) want=x ;;
      scripts/verify-*.sh | scripts/seed-*.sh | solutions/solve-*.sh) want=x ;;
      *) want=n ;;
    esac
    if [ "$want" = x ]; then
      [ -x "$f" ] || bad "$rp must be executable (mode 100755)"
      first=$(head -n 1 "$f")
      [ "$first" = '#!/usr/bin/env bash' ] || bad "$rp must start with #!/usr/bin/env bash"
    else
      [ ! -x "$f" ] || bad "$rp must not be executable (mode 100644)"
    fi
  done <"$TMP/c15.list"
  finish
}

c1
c2
c3
c4
c5
c6
c7
c8
c9
c10
c11
c13
c14
c15

printf 'check-offline: %d PASS, %d FAIL, %d SKIP\n' "$NPASS" "$NFAIL" "$NSKIP"
[ "$NFAIL" -eq 0 ]
