# Drill Conventions

Family conventions for every `ckad-drill-<topic>` skill (a **Drill skill**). This file is part of the **Drill kit**: each drill skill carries it as a byte-identical copy, so it names no task, namespace or object of any one skill. Placeholders: `<topic>` the skill suffix, `<id>` a task id, `<ns>` a task namespace.

Terms: **Candidate**, **Muscle round** (Part A), **Exam task** (Part B), **Nightmare task**, **Difficulty label**, **Hint-free rule**, **Drill environment**, **Verifier**, **Drill kit**.

## Drill kit files

Ten resource-agnostic files, identical in every drill skill:

| File | Role |
|---|---|
| `context.sh` | Sourced by the Candidate: exports `CTX`, `NS`, `WORK` for one task. Passive: never exits, never changes kubeconfig. |
| `setup.sh` | Creates the Drill environment for `all` or listed ids; a no-op for tasks already set up. |
| `reset.sh` | Deletes a task's namespace and seeds it again. |
| `verify.sh` | Runs the Verifier for `all` or listed ids and prints the per-id result. |
| `cleanup.sh` | Removes every namespace and workdir this skill owns. |
| `scripts/common.sh` | Library sourced by all scripts: registry access, ownership, seeding, waits, check helpers. |
| `scripts/lint-questions.sh` | Hint-free lint for `questions/*.md`. |
| `scripts/check-offline.sh` | Offline gate; no cluster needed. |
| `scripts/selftest.sh` | Live proof that each task resets, fails on its seed, passes after its reference solve. |
| `drill-conventions.md` | This file. |

Everything resource-specific stays outside the kit: `tasks.txt`, `questions/`, `solutions/`, `manifests/`, `scripts/seed-<id>.sh`, `scripts/verify-<id>.sh`, `coverage.md`, the resource's muscle maps, `README.md`.

Kit files carry no task id, namespace or object name. Change a kit file in one skill and copy it to every sibling; `scripts/check-offline.sh` compares each kit file with every sibling `../ckad-drill-*/` it finds and fails on drift (SKIP when there is no sibling). The function list and signatures live in `scripts/common.sh`; read it there.

## Skill layout and naming

In the shipped example the kit sits in `references/example-fixed-drill/`, with this file and `coverage.md` at its top.

```
ckad-drill-<topic>/
├── SKILL.md  README.md  tasks.txt
├── context.sh  setup.sh  reset.sh  verify.sh  cleanup.sh
├── agents/openai.yaml
├── questions/{part-a-muscle,part-b-exam,nightmare}.md
├── solutions/{part-a-muscle,part-b-exam,nightmare}.md
├── solutions/solve-<id>.sh
├── manifests/<id>.yaml        manifests/<id>--<file>
├── references/
└── scripts/{common,lint-questions,check-offline,selftest}.sh  verify-<id>.sh  seed-<id>.sh
```

- Every directory is a direct child of the skill root; nothing nests deeper. `SKILL.md` stays under 100 lines.
- The skill directory and the frontmatter `name` are the same string `ckad-drill-<topic>`; `scripts/common.sh` reads it into `DRILL_SKILL`. The Candidate workdir base is `~/ckad/<topic>/`.
- Ids are `task-NN` (Part B) and `nightmare-NN` (Nightmare section), two digits.
- `tasks.txt`: `#` lines and blank lines ignored; columns `id namespace difficulty minutes needs wait`. `needs` is `-` or a comma list of prerequisite keywords (`storageclass`). `wait` is `available` or `created`.
- Each hands-on task owns exactly one namespace, unique across the skill. Reuse the same object names across namespaces so a wrong `-n` hits a real but wrong object.
- Object names, labels and ConfigMap or Secret keys are kebab-case or UPPER_SNAKE, never lowerCamelCase.
- Images are pinned to a tag, never `latest`, and come from a short allow-list kept in `scripts/check-offline.sh`. Names, hostnames (`*.svc.cluster.local`) and secret values are fictional and obviously fake.
- Two drill skills must not share a namespace. Setup refuses an unowned namespace; run the other drill skill's `./cleanup.sh` first.

## Difficulty labels

Hard and Nightmare only; there is no easy level.

- **Hard**: 6 to 10 minutes, 3 to 8 changes.
- **Nightmare**: 12 to 16 minutes, about 6 to 10 changes, starts broken, has at least one distractor object and at least one irrelevant sentence in the task text.
- Part A target: 3 minutes per set.

## Question format

- `questions/part-a-muscle.md`: `# Part A — Muscle round`, one intro line, then `## Set A1` to `## Set A9`. Each set has `Target: 3 min` and five single-line items `- **A<s>.<n>** <question>`. No answers, no kind labels, no themes.
- `questions/part-b-exam.md` and `questions/nightmare.md`: one `## <id>` per task, then the meta line `Difficulty: <Hard|Nightmare> · Target: <N> min · Namespace: <ns>` equal to the registry row, a blank line, one to three short scenario sentences in operational language that name the namespace, then requirement bullets in outcome language. The last bullet states that the rollout or the result must complete. No internal titles.
- Task text is shown to the Candidate verbatim.

## Hint-free rule and lint profiles

No question text, seeded object, comment or script output may name a command, field location, partial manifest or method that solves the task.

`scripts/lint-questions.sh [FILE...]` (default `questions/*.md`) picks the profile from the file name: `part-a-*.md` uses profile `part-a`, every other file uses `exam`. `scripts/lint-questions.sh --stdin part-a|exam` reads standard input. Output is `FILE:LINE: Lx: message`; exit 0 clean, 1 on hits.

| Rule | Profiles | Meaning |
|---|---|---|
| L1 | all | No fenced block line (three backticks or tildes). |
| L2 | all | No HTML comment opener, `TODO`, `FIXME`, `TBD`. |
| L3 | all | No answer markers: `answer:`, `answer key`, `solution`, `hint`, `tip:`, `fastest`, `shortcut`, `=>`, arrows. |
| L4 | exam | No command names: `kubectl`, `helm`, `kustomize`, or the alias `k` followed by a kubectl verb. |
| L5 | exam | No long flag (`--` plus a letter). |
| L6 | exam | No short flag, after inline code spans are removed. |
| L7 | exam | No field path (`spec.`, `metadata.`, `status.`, `template.`, `containers.`, `data.`, `stringData.` plus a letter), no JSONPath braces, wildcards or filters. |
| L8 | exam | No lowerCamelCase token (field identifiers). |
| L9 | exam | No YAML key line. |
| L10 | exam | No method words: patch, edit, apply, scale, explain, jsonpath, dry-run, imperative, declarative, annotate, pause, resume, undo, and `rollout` subcommands. |
| L11 | part-a | Every content line is one item of at most 240 characters. |

Profile `part-a` lets a question name a command or field in backticks as the subject of the question; it still forbids fences and answer markers. Rephrase a task instead of loosening a rule for one file.

Seeds and hooks are comment-free and use no solution words in object or file names (`scripts/check-offline.sh` checks it). Verifier output and setup messages never name a defect or a solving command.

## Solutions format

- `solutions/part-a-muscle.md`: `## Set A<s> — <theme>`, then per id `- **A<s>.<n>** · Kind: <command|field|what-if|difference|jsonpath|imperative-declarative>` with sub-bullets `Answer:`, `Accept:` (equivalent forms), `Partial:` (what earns 1) and `Why:` (one line). A fact not proven on a live cluster says "(verify on a live cluster)".
- `solutions/part-b-exam.md` and `solutions/nightmare.md`: per id `## <id>`, `Inspect:` lines, exactly one `### Fastest (CKAD)` fenced block with `-n <ns>`, at least one `### Alternative — <method>`, exactly one `### Trade-offs` (at most three bullets), exactly one `### Traps`, and `### Verify` with `./verify.sh <id>`. Concise, no tutorial prose.
- `solutions/solve-<id>.sh` is the non-interactive reference solve of the Fastest route; an interactive editing step becomes the equivalent patch. It sources `scripts/common.sh`, calls `drill_use_task <id>` and ends with a wait for the result.

## Drill environment

- **Ownership.** Each task namespace carries labels `ckad-drill/owner=<skill name>` and `ckad-drill/task=<id>`. No other cluster object is labelled.
- **Setup** per id: refuse if the namespace exists and is not owned; skip if it exists and is owned (work in progress is kept); otherwise create the namespace, reset the workdir, create the seed, run the hook, wait as the `wait` column says, record seed fingerprints. Running setup twice is a no-op.
- **Reset**: refuse if not owned; delete the namespace and wait; then the setup path. The result is identical every time because the namespace is new.
- **Cleanup**: delete every namespace labelled `ckad-drill/owner=<skill name>` (including stale ones) and every workdir carrying this skill's marker. It never touches unowned objects.
- **Seeds.** `manifests/<id>.yaml` is multi-document YAML with no comments and no `metadata.namespace`; the kit creates it with `kubectl create -n <ns> -f`. `create`, not `apply`, leaves no last-applied annotation, so a seeded literal vanishes completely once the Candidate replaces it. Seeds hold only namespaced kinds. Seeded Pod specs set `terminationGracePeriodSeconds: 5` so rollouts and resets are fast.
- **Hooks.** `scripts/seed-<id>.sh` (optional) runs after the manifest for state one manifest cannot express: revision history, a stalled rollout, a paused workload. It sources `scripts/common.sh`, runs `k -n "$NS" ...`, has no comments and prints nothing. It builds each new revision with one merge patch that changes the `kubernetes.io/change-cause` annotation and the Pod template together.
- **Starters.** `manifests/<id>--<file>` is copied verbatim to `<workdir>/<file>` and may be invalid on purpose.
- **Workdir.** `~/ckad/<topic>/<id>/` holds files the Candidate writes or edits. Setup creates it with a marker file `.ckad-drill-owner` containing the skill name. Reset and cleanup remove a workdir only when the marker matches; an unmarked existing directory makes setup fail without touching it.
- **Waits.** `available`: setup waits until every workload completes and every Pod is Ready. `created`: setup waits for creation only, used when the start is deliberately broken, so broken starts stay quick and quiet. The wait limit is `DRILL_WAIT` seconds (default 150).
- **Fingerprints.** After seeding, the namespace annotation `ckad-drill/seed` records `name=uid:generation;...` for every Deployment present. Verifiers use it to detect delete-and-recreate (UID) and changes to distractors (generation).
- **Cluster scope.** The skill never creates or changes a cluster-scoped object: no Node, PersistentVolume, StorageClass, IngressClass, node label or taint.
- **Prerequisites.** The `needs` column names a keyword that `drill_require` checks at setup (`storageclass`: a default StorageClass exists). A gap fails setup for that task with a message naming the gap.
- **Context.** `CTX` is `$DRILL_CONTEXT` if set, else the current kube context. `context.sh` never changes kubeconfig: passing `-n` stays the Candidate's job, as in the exam.

## Verification format

A Verifier is `scripts/verify-<id>.sh`, run through `./verify.sh <id>`.

- It reads cluster state and workdir files only and never mutates. Allowed kubectl verbs: `get`, `exec` (read-only commands), `auth can-i`. It uses kubectl JSONPath, not `jq`.
- It never checks which commands the Candidate used and accepts every state shape that meets the requirement: integer or percentage values that resolve to the same numbers, Pod-level or container-level fields, equivalent selectors or affinities, named or numeric ports, `command` and `args` splits with the same effective argv.
- Check descriptions restate the requirement in the question's own words. They contain no kubectl command, flag or field path.
- Rollout checks wait up to `DRILL_WAIT` seconds before judging, so a Candidate who just changed something is not failed by timing.
- Output: `== <id> · namespace <ns> · context <ctx>`, then `PASS  <description>` and `FAIL  <description> (<detail>)` lines, then `SCORE p/t` and `RESULT PASS|FAIL`. A run that cannot judge prints a line starting `NOT RUN:`.
- `./verify.sh all|<id>...` also prints `RESULT <id> PASS|FAIL|NOT RUN` per id and a final `TOTAL <passed>/<ids>`.
- Exit codes for every kit script and Verifier: `0` success or all checks pass; `1` a check failed, invalid input or an ownership conflict; `2` NOT RUN (no kubectl, no kube context, cluster unreachable, task not set up).

## Scoring

- **Muscle round**: Correct 2, Partially correct 1, Incorrect 0 per question. For a "what command" question the fastest correct command earns 2; a correct but slower route (edit, full manifest) earns 1.
- **Exam and Nightmare tasks**, 10 points each:
  - Correctness 0 to 5: floor(5 × passed checks / total checks) from the Verifier.
  - Completion 0 or 1: 1 when the Verifier prints `RESULT PASS`.
  - Non-destructive 0 to 2: 2 when nothing was deleted or recreated beyond what the task requires and distractors are untouched; 1 when one such action was later repaired; 0 otherwise.
  - Technique 0 to 2: 2 when each change used the fastest technique class shown in the solution or an equivalent; 1 when correct but slower; 0 for trial and error or guessing without inspection.
- If the Candidate does not share commands, Technique is N/A and the task is scored out of 8.
- Time over target is reported, not deducted. Pass mark per part: 66%.

## Session flow

1. Environment check: `kubectl` on PATH and a reachable cluster. Show `kubectl config current-context` and wait for the user to confirm it is a disposable practice cluster before anything changes it. Without a cluster, hands-on work is NOT RUN; offer Part A only.
2. `./setup.sh` once; before each hands-on task `./reset.sh <id>`. Never reset or reseed during a live attempt.
3. Part A: one question at a time, or one set on request; wait for the answer; grade 2/1/0; one-line explanation of a miss; next.
4. Part B and Nightmare: show the exact task text and the time target, nothing added. The Candidate runs `source ./context.sh <id>` and works.
5. When the Candidate says done, run `./verify.sh <id>` against the live cluster (the Candidate runs it and pastes the output when the agent cannot reach the cluster).
6. Score from the Verifier output, then reveal the solution; repeat failed concepts through `coverage.md`.
7. Offer `./cleanup.sh`.

Never give an answer, solution or hint before an attempt. Grade hands-on work from Verifier output on real cluster state only.

## Adding a sibling drill skill

1. Create `skills/ckad-drill-<topic>/` and copy the ten kit files byte-identical from an existing drill skill.
2. Write `SKILL.md` (frontmatter `name: ckad-drill-<topic>`, under 100 lines), `agents/openai.yaml`, `README.md` from the existing sibling's shape.
3. Fill `tasks.txt`, `questions/`, `solutions/`, `manifests/`, `scripts/verify-<id>.sh`, `scripts/seed-<id>.sh` (where needed), `solutions/solve-<id>.sh`, `coverage.md` and the resource's muscle maps. Pick namespaces no other drill skill uses.
4. Run `scripts/check-offline.sh` until it exits 0 (kit drift against the sibling must pass), then `scripts/selftest.sh` on a practice cluster.
5. Change the root `skills/ckad/SKILL.md` bullet from planned to built.

## Maintainer checks

- `scripts/check-offline.sh` (no cluster) prints `PASS|FAIL|SKIP Cn <name>` and exits 1 on any FAIL. It covers: bash syntax of every script; `sh` and `zsh` syntax of `context.sh`; portability greps; the Hint-free lint; registry against files; question headings and meta lines against the registry; solution structure; manifest parsing and structure; comment-free seeds; Verifier read-only and wording rules; relative Markdown links; kit drift; executable bits.
- `scripts/selftest.sh [--keep] [all|<id>...]` needs a cluster. Per id: reset twice, the Verifier must fail on the seed, the reference solve must exit 0, the Verifier must pass, a further setup must report SKIP, then cleanup unless `--keep`.
- Portability: scripts run on bash 3.2 with BSD and GNU userlands. No associative arrays, `mapfile`, `readarray`, case-conversion expansions, `|&`, `&>>`, `coproc`, `local -n`, `[[ =~ ]]`, `sed -i`, `grep -P`, `readlink -f`, `timeout`, `xargs -r`, `stat`; empty arrays are never expanded under `set -u`; temporary files use `mktemp "${TMPDIR:-/tmp}/ckad-drill.XXXXXX"`.
- Live behaviour is only proven by `scripts/selftest.sh`; an authoring run without a cluster reports it NOT RUN.
