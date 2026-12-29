#!/usr/bin/env bash
# Repo-level checks; needs no cluster. Usage: tests/check-repo.sh   (bash 3.2, macOS and Linux)
set -u
cd "$(dirname -- "$0")/.." || exit 1
fails=0
bad() {
  printf 'FAIL  %s\n' "$*"
  fails=$((fails + 1))
}

# 1. The five dispatchers are copies across exams; they must not drift.
first=
for e in exams/*/; do
  [ -n "$first" ] || { first=$e; continue; }
  for f in setup.sh reset.sh cleanup.sh show.sh context.sh; do
    cmp -s "$first$f" "$e$f" || bad "dispatcher differs: $e$f vs $first$f"
  done
done
echo "done  shared dispatchers"

# 2. Each exam's own offline gate.
for e in exams/*/; do
  out=$("${e}scripts/check-offline.sh" 2>&1) || bad "offline check: $e
$out"
  printf '%s\n' "$out" | grep '^SKIP' | sed "s|^|      ${e} |"
done
echo "done  offline checks"

# 3. Relative Markdown links.
while IFS= read -r f; do
  while IFS= read -r t; do
    case "$t" in '' | http:* | https:* | mailto:* | '#'* | '<'*) continue ;; esac
    [ -e "$(dirname -- "$f")/${t%%#*}" ] || bad "broken link: $f -> $t"
  done <<LINKS
$(grep -oE '\]\([^) ]+\)' "$f" | sed -e 's/^](//' -e 's/)$//')
LINKS
done <<FILES
$(git ls-files '*.md')
FILES
echo "done  relative links"

# 4. Private terms in tracked files.
hits=$(git grep -nIE -e '172\.16\.' -e '/Users/' -e '(^|[^[:alnum:]_.-])/home/' -e '~/\.agents' -e '/opt/exam' -- . ':!tests/check-repo.sh')
case $? in
  0) bad "forbidden term:
$hits" ;;
  1) ;;
  *) bad "git grep could not run" ;;
esac
echo "done  forbidden terms"

if [ "$fails" -eq 0 ]; then
  echo "RESULT PASS"
  exit 0
fi
echo "RESULT FAIL ($fails)"
exit 1
