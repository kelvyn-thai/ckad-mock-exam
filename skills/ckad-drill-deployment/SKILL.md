---
name: ckad-drill-deployment
description: Generates a NEW CKAD Deployment drill on every run - a Part A muscle round plus Part B exam tasks and a Nightmare task, each with a context setup script, exam-style request text, Verifier, hidden solution and cleanup on a live cluster. Use when the user wants CKAD Deployment practice, deploy drill, rollout/rollback, scale, set image/env/resources, probes, volumes, selectors, deployment nightmare, or $ckad-drill-deployment.
---

# CKAD Deployment Drill Generator

Fixed drills in [references/example-fixed-drill/](references/example-fixed-drill/) are **examples only** (format, depth, verifier style, scoring). Never replay them. Every run generates new tasks with new namespaces, names, images (pinned tags), numbers. Read `references/example-fixed-drill/drill-conventions.md` and 2-3 example tasks/verifiers before generating.

## Invocation

`$name` below means however your agent invokes a skill (for example `$name` or `/name`).

- `$ckad-drill-deployment` → full session (Part A + Part B + Nightmare)
- `... part-a` / `... exam` / `... nightmare` / `... <topic>` (rollout, rollback, probes, env, resources, volumes, selectors, strategy) / `... hard|nightmare` difficulty
- Never ask questions; pick defaults, report them at the end. One exception, the cluster confirmation:
- 🛑 Before anything changes a cluster (`setup.sh`, solution commands, `cleanup.sh`), show `kubectl config current-context` and wait for the user to confirm it is a disposable practice cluster. A reachable cluster may be production; no confirmation → run nothing against it.

## Generate (every run)

1. Pick scope. Enumerate the Deployment field surface (container targeting, strategy/maxSurge/maxUnavailable, history/rollback, requests/limits, probes, env/envFrom/secretKeyRef/configMapKeyRef, labels/selectors, serviceAccount, volumes/mounts, set image/rollout status). Pick several per task; vary versus past runs in `~/ckad/deployment/`.
2. Write bundle to `~/ckad/deployment/<YYYYMMDD-HHMM>-<slug>/`:
   - `part-a.md` (recall questions, one set of ~10, mix of command speed + field placement) + `part-a-answers.md` (hidden)
   - per task `<id>/`: `setup.sh` (seed context: namespace labelled `ckad-mock-exam/lab=<slug>`, refuse if exists, never delete, never touch kube-system), `task.md` (exam request), `verify.sh`, `solution.md`, plus `cleanup.sh` at bundle root
   - sizes: Part B 4-6 tasks (Hard, 6-10 min, 3-8 changes); Nightmare 1 task (12-16 min, starts broken, 1+ distractor object, 1+ irrelevant sentence).
3. `bash -n` all scripts. With a reachable cluster the user has confirmed as disposable: run setup, confirm verify FAILS on seed and PASSES after running the solution's commands; otherwise mark bundle unvalidated.
4. Run session: Part A one question at a time (wait), then show only `task.md` verbatim + run `setup.sh` + timer.
5. On "done": run `verify.sh`, score, reveal `solution.md`, debrief, offer cleanup.

## Contracts

- **task.md**: title, target minutes, namespace/context, scenario, success criteria observable on cluster, rules (what not to change). Never names the fix, field or command. No hints.
- **verify.sh**: `chk "<name>" "<cmd>"`, exit 0 PASS / 1 FAIL / 2 NOT RUN, prints `SCORE n/total`, `RESULT PASS|FAIL`. Reads live state (spec fields, rollout status, generation/revision, distractor unchanged), never Candidate's commands.
- Reuse same object names across namespaces so a wrong `-n` hits a real but wrong object.

## Hard stops

- 🛑 No answer/hint/method before an attempt. Part A: one question, wait.
- 🛑 Grade hands-on only from Verifier output; no cluster → NOT RUN, offer Part A.
- 🛑 Never reset/reseed during a live attempt. Never delete namespaces without the lab label.

## Scoring

Part A: 2/1/0 (fastest correct command = 2). Task 10 pts: Correctness 0-5 (floor 5×passed/total), Completion 0-1, Non-destructive 0-2, Technique 0-2 (N/A without transcript). Time reported, not deducted. Pass 66% per part.
