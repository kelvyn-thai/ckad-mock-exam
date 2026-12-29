#!/usr/bin/env bash
# Hint-free lint for drill question files (drill kit, byte-identical in every drill skill).
#
#   scripts/lint-questions.sh [FILE...]          default: questions/*.md of this skill
#   scripts/lint-questions.sh --stdin part-a|exam
#
# Profile comes from the file name: part-a-*.md -> part-a, every other file -> exam.
# Output: FILE:LINE: Lx: message   Exit: 0 clean, 1 hits or invalid input.
# Rules L1-L11 are defined in drill-conventions.md (Hint-free rule and lint profiles).
set -u

usage() {
  cat <<'EOF'
usage: scripts/lint-questions.sh [FILE...]
       scripts/lint-questions.sh --stdin part-a|exam
Profile by file name: part-a-*.md -> part-a, any other file -> exam.
Prints FILE:LINE: Lx: message per hit. Exit 0 clean, 1 hits or invalid input.
EOF
}

LINT_AWK='
function hit(rule, msg) {
  printf "%s:%d: %s: %s\n", file, NR, rule, msg
  bad = 1
}
function trimtok(t) {
  gsub(/^[^A-Za-z0-9_]+/, "", t)
  gsub(/[^A-Za-z0-9_]+$/, "", t)
  return t
}
function strip_spans(s,    out, i, j) {
  out = ""
  while ((i = index(s, "`")) > 0) {
    j = index(substr(s, i + 1), "`")
    if (j == 0) break
    out = out substr(s, 1, i - 1) "_"
    s = substr(s, i + j + 1)
  }
  return out s
}
function charlen(s,    t, n) {
  t = s
  n = gsub(/[\200-\277]/, "", t)
  return length(s) - n
}
BEGIN {
  bad = 0
  seen_h2 = 0
  intro = 0
  n3 = split("answer:;answer key;solution;hint;tip:;fastest;shortcut;=>;\342\206\222", m3, ";")
}
{
  line = $0
  sub(/\r$/, "", line)
  lc = tolower(line)

  if (line ~ /^[ \t]*(```|~~~)/) hit("L1", "fenced block line")

  if (index(lc, "<!--") > 0) hit("L2", "comment marker <!--")
  if (match(lc, /(^|[^a-z0-9_])(todo|fixme|tbd)([^a-z0-9_]|$)/)) hit("L2", "marker " trimtok(substr(lc, RSTART, RLENGTH)))

  for (i = 1; i <= n3; i++)
    if (index(lc, m3[i]) > 0) hit("L3", "answer marker " m3[i])

  if (prof == "exam") {
    if (match(lc, /(^|[^a-z0-9_])(kubectl|helm|kustomize)([^a-z0-9_]|$)/))
      hit("L4", "command name " trimtok(substr(lc, RSTART, RLENGTH)))
    if (match(lc, /(^|[^a-z0-9_])k[ \t]+(get|create|apply|edit|patch|set|scale|rollout|delete|describe|explain|label|annotate|expose|run)([^a-z0-9_]|$)/))
      hit("L4", "command name " trimtok(substr(lc, RSTART, RLENGTH)))

    if (match(lc, /--[a-z]/)) {
      tok = substr(lc, RSTART)
      sub(/[^a-z0-9_=-].*$/, "", tok)
      hit("L5", "long flag " tok)
    }

    s = strip_spans(line)
    if (match(s, /(^|[ \t])-[A-Za-z]([ \t]|$)/)) hit("L6", "short flag " trimtok(substr(s, RSTART, RLENGTH)))

    t = line
    gsub(/(spec|metadata|status|template|containers|data|stringData)\.(txt|yaml|yml|json|md)([^A-Za-z0-9_]|$)/, "# ", t)
    if (match(t, /(spec|metadata|status|template|containers|data|stringData)\.[A-Za-z]/)) {
      tok = substr(t, RSTART)
      sub(/[^A-Za-z0-9_.-].*$/, "", tok)
      sub(/[.]+$/, "", tok)
      hit("L7", "field path " tok)
    }
    else if (match(line, /[{][.]/)) hit("L7", "field path {.")
    else if (match(line, /[[][*][]]/)) hit("L7", "field path [*]")
    else if (match(line, /[[][?][(]/)) hit("L7", "field path [?(")

    if (match(line, /(^|[^A-Za-z0-9_])[a-z]+[A-Z][A-Za-z0-9]*([^A-Za-z0-9_]|$)/))
      hit("L8", "lowerCamelCase token " trimtok(substr(line, RSTART, RLENGTH)))

    if (line ~ /^[ \t]*-?[ \t]*[a-z][A-Za-z0-9]*:[ \t]/) hit("L9", "YAML key line")

    if (match(lc, /(^|[^a-z0-9_])(patch(es|ed|ing)?|edit(s|ed|ing)?|apply|applies|applied|applying|scale(s|d)?|scaling|explain|jsonpath|dry-run|dry[ \t]+run|imperative(ly)?|declarative(ly)?|annotate|pause(s|d)?|pausing|resume(s|d)?|undo|rollout[ \t]+(status|history|undo|pause|resume|restart))([^a-z0-9_]|$)/))
      hit("L10", "method word " trimtok(substr(lc, RSTART, RLENGTH)))
  }

  if (prof == "part-a") {
    if (line ~ /^#+[ \t]/) {
      if (line ~ /^##[ \t]/) seen_h2 = 1
    } else if (line ~ /^[ \t]*$/) {
    } else if (line ~ /^Target:/) {
    } else if (line ~ /^- \*\*A[1-9]\.[1-5]\*\* /) {
      if (charlen(line) > 240) hit("L11", "item longer than 240 characters (" charlen(line) ")")
    } else if (!seen_h2 && intro == 0) {
      intro = 1
    } else {
      hit("L11", "content line is not a single-line item")
    }
  }
}
END { exit bad }
'

lint_stream() {
  LC_ALL=C awk -v file="$1" -v prof="$2" "$LINT_AWK"
}

profile_for() {
  case "$(basename "$1")" in
    part-a-*.md) printf 'part-a' ;;
    *) printf 'exam' ;;
  esac
}

run_lint() {
  local label="$1" prof="$2" rc
  lint_stream "$label" "$prof"
  rc=$?
  case "$rc" in
    0) return 0 ;;
    1) return 1 ;;
    *) printf 'ERROR: lint failed to run on %s (awk exit %s)\n' "$label" "$rc" >&2; return 1 ;;
  esac
}

ROOT=$(cd -P "$(dirname "$0")/.." && pwd)
status=0

case "${1:-}" in
  -h|--help)
    usage
    exit 0
    ;;
  --stdin)
    if [ $# -ne 2 ]; then
      usage >&2
      exit 1
    fi
    case "$2" in
      part-a|exam) ;;
      *) usage >&2; exit 1 ;;
    esac
    run_lint "<stdin>" "$2" || status=1
    exit "$status"
    ;;
  -*)
    usage >&2
    exit 1
    ;;
esac

if [ $# -eq 0 ]; then
  set -- "$ROOT"/questions/*.md
  if [ ! -e "$1" ]; then
    printf 'ERROR: no question files found in %s/questions\n' "$ROOT" >&2
    exit 1
  fi
fi

for f in "$@"; do
  if [ ! -f "$f" ]; then
    printf 'ERROR: %s: no such file\n' "$f" >&2
    status=1
    continue
  fi
  label="${f#"$ROOT"/}"
  run_lint "$label" "$(profile_for "$f")" < "$f" || status=1
done

exit "$status"
