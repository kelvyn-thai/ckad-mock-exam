# ckad-drill-deployment

Hard-to-Nightmare practice for the CKAD exam, centred on Kubernetes Deployments. A fixed, reviewable bank: a Part A Muscle round of recall questions, then Part B Exam tasks and Nightmare tasks that run on a seeded practice cluster. Each hands-on task is judged by a Verifier script that reads the resulting cluster state and your files, never the commands you typed.

This folder is the worked example of [the ckad-drill-deployment skill](../../SKILL.md). Run it by hand with the scripts below.

## Prerequisites

- `kubectl` client 1.25 or newer, and bash 3.2 or newer (the macOS default works). `zsh` is optional; `context.sh` works in both.
- Part A needs no cluster.
- Part B and Nightmare need a practice cluster you may break: minikube, kind, k3d or Docker Desktop Kubernetes, version 1.27 or newer, with Linux nodes and a current kube context.
- The cluster must pull public images from Docker Hub (`nginx`, `busybox`, `httpd`, pinned tags).
- One task needs a default StorageClass. Setup for that task fails with a clear message if there is none.
- Capacity: one task at a time fits 2 CPU and 4 GiB. `./setup.sh all` needs about 4 CPU and 8 GiB.
- Maintainers only: `jq` (optional) for one offline check.

The skill creates only namespaced objects and never touches cluster-scoped ones.

## Quick start

The scripts act on the **current** kube context. Check it first with `kubectl config current-context`, and never run them against a cluster you care about.

```bash
cd references/example-fixed-drill      # inside the ckad-drill-deployment skill
./setup.sh task-01                     # one task; omit the id to set up all
source ./context.sh task-01            # exports CTX, NS, WORK for that task
# read the task in questions/part-b-exam.md, work in the cluster and in $WORK
./verify.sh task-01                    # judge your result
./cleanup.sh                           # remove everything this skill created
```

The questions for Part A are in `questions/part-a-muscle.md`; answer them from memory, one at a time.

## Usage

| Command | What it does | Exit codes |
|---|---|---|
| `./setup.sh [all or <id>...]` | Creates the Drill environment (default `all`). A task already set up is skipped, so your work in progress is kept. | 0 ok, 1 refusal or invalid id, 2 NOT RUN |
| `./reset.sh all or <id>...` | Deletes the task namespace and seeds it again (argument required). | 0 ok, 1 refusal, 2 NOT RUN |
| `./verify.sh all or <id>...` | Runs the Verifier for each id, prints `PASS` and `FAIL` lines, `SCORE` and `RESULT`, then `RESULT <id>` per id and a final `TOTAL`. | 0 all pass, 1 any fail, 2 NOT RUN |
| `./cleanup.sh [all or <id>...]` | Deletes namespaces this skill owns and its marked workdirs (default `all`). | 0 ok, 1 refusal, 2 NOT RUN |
| `source ./context.sh [<id>]` | Exports `CTX` (kube context), `NS` (task namespace), `WORK` (task workdir) and prints how each was chosen. Never changes kubeconfig. | returns 1 on an unknown id |

- Exit code 2 and a line starting `NOT RUN` mean the check could not run: no `kubectl`, no kube context, cluster unreachable, or the task is not set up.
- `DRILL_CONTEXT` picks another kube context; `DRILL_WAIT` (default 150) is the number of seconds setup and Verifiers wait for rollouts.
- A wrong `-n` hits a real but wrong object on purpose: pass the namespace on every command, as in the exam.

## Candidate rules

- Attempt first. Do not open `solutions/`, `manifests/`, `scripts/verify-*.sh`, `scripts/seed-*.sh` or `coverage.md` until the task is done; the answer key lives in this repository, so honour is the only guard.
- Task text is the whole brief. Some tasks carry information that does not matter; deciding what to ignore is part of the task.
- Only the final cluster state and the files named in the task are judged. Any method that reaches the state counts.
- Work in the task namespace and workdir (`~/ckad/example-fixed-drill/<id>/`). Do not delete or recreate objects the task does not ask you to.
- Reset a task only between attempts.

## Scoring

- Muscle round: Correct 2, Partially correct 1, Incorrect 0 per question.
- Each task is 10 points: Correctness 0-5 from the Verifier, Completion 0-1, Non-destructive 0-2, Technique 0-2. Technique needs your command history; without it the task is scored out of 8.
- Time over target is reported, not deducted. Pass mark 66% per part.

Full rules: [drill-conventions.md](drill-conventions.md).

## Directory tree

`<id>` stands for the 17 registry ids (`task-01` to `task-14`, `nightmare-01`, `nightmare-03`, `nightmare-04`).

```
example-fixed-drill/
├── README.md  drill-conventions.md  coverage.md
├── deployment-schema-muscle.md  deployment-command-muscle.md
├── tasks.txt  context.sh  setup.sh  reset.sh  verify.sh  cleanup.sh
├── questions/{part-a-muscle,part-b-exam,nightmare}.md
├── solutions/{part-a-muscle,part-b-exam,nightmare}.md  solve-<id>.sh (17)
├── manifests/<id>.yaml (15 seeds)  task-10--backend.yaml (starter file)
└── scripts/common.sh  lint-questions.sh  check-offline.sh  selftest.sh
            verify-<id>.sh (17)  seed-<id>.sh (2)
```

## Architecture

Static bank plus a Drill kit. The bank is the question and solution files, the seeds, the Verifiers and the reference solves. The Drill kit is ten resource-agnostic files (dispatchers, `scripts/common.sh`, lint, offline gate, self-test, conventions) that every drill skill carries as byte-identical copies, so each skill installs and publishes on its own while all behave the same.

```
setup.sh ─► per id: namespace (labels owner, task) ─► workdir + starters ─► seed create ─► hook ─► wait ─► seed fingerprints
verify.sh ─► scripts/verify-<id>.sh ─► reads cluster state and workdir files only ─► PASS/FAIL lines, SCORE, RESULT
reset.sh ─► delete namespace (wait) ─► setup path          cleanup.sh ─► every namespace owned by this skill + marked workdirs
```

- One namespace per hands-on task, owned by label `ckad-drill/owner=example-fixed-drill`. Setup refuses a namespace it does not own; reset is deterministic because the namespace is new each time.
- Seeds are created with `create`, not `apply`, so seeded literals leave no trace once you replace them.
- Verifiers accept every state shape that meets the requirement (integer or percentage, Pod-level or container-level fields, equivalent selectors) and never mutate.
- Hint-free rule: question text names no command, flag, field path or method. `scripts/lint-questions.sh` enforces it with two profiles.

## Concepts covered

Creation, images, scaling and ownership, RollingUpdate, rollout lifecycle, env and references to Secrets and ConfigMaps, resources, `command` and `args`, volumes, probes, template metadata, selectors, scheduling, security context, DeploymentSpec extras and JSONPath retrieval. The topic-to-task map, including the seeded broken starts and the Part A sets, is in [coverage.md](coverage.md). Read it after a session, not before: it names what each task tests.

## Counts

| Part | Count |
|---|---|
| Part A Muscle round | 45 questions (9 sets of 5) |
| Part B Exam tasks | 14 (10 Hard, 4 Nightmare) |
| Nightmare tasks | 3 |
| Verifiers and reference solves | 17 each, one per hands-on task |
| Seeds and starters | 15 seed manifests, 1 starter file, 2 seed hooks |

## Adding a sibling drill skill

Copy the ten kit files from this skill into `skills/ckad-drill-<topic>/`, write the resource-specific files, and run `scripts/check-offline.sh` until it passes. Steps and the kit file list: [drill-conventions.md](drill-conventions.md).

## Maintainer checks

- `scripts/check-offline.sh` needs no cluster. It runs shell syntax and portability checks, the Hint-free lint, registry-to-file consistency, manifest parsing, comment-free seeds, Verifier rules, relative links, kit drift and executable bits.
- `scripts/selftest.sh [--keep] [all or <id>...]` needs a practice cluster. For each id it resets twice, expects the Verifier to fail on the seed, runs the reference solve, expects the Verifier to pass, and expects a further setup to skip.
- `scripts/lint-questions.sh` checks `questions/*.md` alone.

## Known gaps

- Not validated on a live cluster: only the offline checks have been run. Run `scripts/selftest.sh` on a practice cluster first.
- HPA, Service and Ingress tasks are out of scope; they are planned as sibling skills `ckad-drill-hpa`, `ckad-drill-service` and `ckad-drill-ingress`.
- Image pulls from Docker Hub are assumed; a cluster without public registry access cannot seed the tasks.
- One task needs a default StorageClass.
- The Technique score needs a transcript of your commands; without it, tasks are scored out of 8.
