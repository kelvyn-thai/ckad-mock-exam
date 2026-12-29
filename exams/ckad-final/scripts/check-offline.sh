#!/usr/bin/env bash
# Offline gate for CKAD Final; needs no cluster. Usage: scripts/check-offline.sh
set -u
ROOT=$(CDPATH= cd -P -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1
fails=0
ok() { printf 'OK    %s\n' "$*"; }
bad() {
  printf 'FAIL  %s\n' "$*"
  fails=$((fails + 1))
}

ids=$(tr -d '\r' <tasks.txt | awk '/^[[:space:]]*#/ { next } NF { print $1 }')
[ "$(printf '%s\n' "$ids" | wc -l | tr -d ' ')" -eq 20 ] && ok "20 tasks registered" || bad "tasks.txt does not list 20 tasks"

mins=$(tr -d '\r' <tasks.txt | awk '/^[[:space:]]*#/ { next } NF { s += $4 } END { print s }')
[ "$mins" -le 120 ] 2>/dev/null && ok "target minutes sum to $mins (<= 120)" || bad "target minutes sum to $mins (> 120)"
grep -Fq '100 points' questions/exam.md && ok "100-point scale stated" || bad "exam header does not state 100 points"

# 1. Shell syntax and executable bits.
for f in *.sh scripts/*.sh solutions/*.sh; do
  bash -n "$f" 2>/dev/null || bad "syntax: $f"
  case "$f" in context.sh | scripts/common.sh) continue ;; esac
  [ -x "$f" ] || bad "not executable: $f"
done
ok "shell syntax and executable bits checked"

# 2. Registry columns and file coverage.
nslist=$(tr -d '\r' <tasks.txt | awk '/^[[:space:]]*#/ { next } NF { print $2 }')
[ -z "$(printf '%s\n' "$nslist" | sort | uniq -d)" ] && ok "task namespaces are unique" || bad "duplicate namespace in tasks.txt"
for id in $ids; do
  row=$(awk -v id="$id" '$1 == id' tasks.txt)
  set -- $row
  [ $# -eq 6 ] || bad "$id: tasks.txt row needs 6 columns"
  case "$3" in Nightmare) ;; *) bad "$id: unknown difficulty $3" ;; esac
  case "$6" in available | created) ;; *) bad "$id: unknown wait $6" ;; esac
  case "$5" in - | docker | ingressclass | sidecar | metrics | helm | sidecar,helm) ;; *) bad "$id: unknown needs $5" ;; esac
  [ -f "scripts/verify-$id.sh" ] || bad "$id: no Verifier"
  [ -f "solutions/solve-$id.sh" ] || bad "$id: no reference solve"
  grep -F "drill_begin $id" "scripts/verify-$id.sh" >/dev/null 2>&1 || bad "$id: Verifier does not begin $id"
  grep -F "drill_use_task $id" "solutions/solve-$id.sh" >/dev/null 2>&1 || bad "$id: solve does not use $id"
  meta="Difficulty: $3 · Target: $4 min · Namespace: $2"
  q=$(awk -v id="$id" '/^## / { on = ($2 == id); n = 0; next } on && NF && !n { print; n = 1 }' questions/exam.md)
  [ "$q" = "$meta" ] || bad "$id: question meta line differs from tasks.txt ($q)"
  grep -F "## $id" solutions/answer-key.md >/dev/null || bad "$id: missing from the answer key"
done
ok "registry, questions, Verifiers, solves and answer key are consistent"
for f in manifests/*.yaml; do
  case "$f" in *--*) continue ;; esac
  grep -Eq '^[[:space:]]*namespace:' "$f" && bad "$f: seed manifest sets a namespace"
done

# 3. Candidate text names no command, flag or field path (hint-free).
if grep -nE 'kubectl|--[a-z]|\.spec\.|startupProbe|livenessProbe|readinessProbe|imagePullPolicy|maxSurge|maxUnavailable|securityContext|readOnlyRootFilesystem|emptyDir|ephemeralContainers|automountServiceAccountToken|ttlSecondsAfterFinished|backoffLimit|activeDeadlineSeconds|defaultMode|preStop|targetPort|nodePort|configMapKeyRef|secretKeyRef|valueFrom' questions/exam.md; then
  bad "questions/exam.md leaks commands or field names (lines above)"
else
  ok "questions/exam.md is hint-free"
fi

# 4. Seeded secret values never ship to candidate-facing files.
grep -Fq 'ivory-token-9' questions/exam.md && bad "question text reveals a seeded secret" || ok "question text reveals no seeded secret"

# 5. Manifests parse; seeds carry no namespace (setup chooses it); starters may.
# Note on section 3: task-04 naming the host docker tool is an intentional
# exception (host-side build instruction; it reveals no
# cluster method), so the lint bans kubectl/flags/field paths, not docker.
if python3 -c 'import yaml' 2>/dev/null; then
  for f in manifests/*.yaml; do
    python3 - "$f" <<'PY' || bad "yaml: $f"
import sys, yaml
docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
assert docs, "empty"
for d in docs:
    assert d.get("apiVersion") and d.get("kind") and d.get("metadata", {}).get("name"), "missing apiVersion/kind/name"
    if "--" not in sys.argv[1]:
        assert "namespace" not in d["metadata"], "seed sets a namespace"
PY
  done
  ok "manifests parse as Kubernetes objects"
else
  printf 'SKIP  python3 yaml module not installed; manifest parsing not checked\n'
fi

# 6. Images pinned and on the allow-list.
allow='^(nginx:1\.27-alpine|busybox:1\.(35|36)|nginxinc/nginx-unprivileged:1\.27-alpine|bash:5)$'
imgs=$(grep -hoE 'image: *[^ ]+' manifests/*.yaml solutions/*.sh scripts/seed-*.sh 2>/dev/null | awk '{ print $2 }' | tr -d '"' | grep -v '{{' | sort -u)
for i in $imgs; do
  printf '%s\n' "$i" | grep -E "$allow" >/dev/null || bad "image not on the allow-list: $i"
done
ok "images pinned and allowed"

if [ "$fails" -eq 0 ]; then
  echo "RESULT PASS"
  exit 0
fi
echo "RESULT FAIL ($fails)"
exit 1
