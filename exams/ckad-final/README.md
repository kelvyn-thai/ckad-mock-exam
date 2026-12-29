# CKAD Final — Nightmare

The consolidated final sitting: 20 Nightmare tasks, 120 minutes, 100 points
(5 per task, pass mark 66), weighted by the official LF domains
(Design and Build 20, Deployment 20, Observability and Maintenance 15,
Environment/Configuration/Security 25, Services and Networking 20).

## Quick start (examiner)

Run these from this exam folder.

```bash
./setup.sh                 # seed all 20 tasks (or ./setup.sh task-04 task-13)
./show.sh                  # candidate-facing exam (./show.sh task-13 for one task)
# ... candidate works for 120 minutes ...
./verify.sh all            # grade: PASS/FAIL per check, RESULT + POINTS per task, POINTS total
./reset.sh task-13         # throw away work on one task and reseed it
./cleanup.sh               # remove every Final namespace, workdir and cluster object it created
```

Candidate files live in `~/ckad/ckad-final/<id>/` on the host where setup ran.
`source ./context.sh <id>` exports `CTX`, `NS`, `WORK` for one task.
Scoring: a task earns 5 × (passed checks / total checks), rounded down;
the exam passes at 66/100, and `./verify.sh all` prints whether that mark was reached.

## Prerequisites

| Need | Tasks | Notes |
|---|---|---|
| `kubectl`, and `DRILL_CONTEXT=<ctx>` for any cluster other than `kind-ckad-mock-exam` | all | Cluster 1.29+. setup, reset, cleanup and selftest refuse other contexts without it |
| Public image pulls (Docker Hub) | all | Images listed in `scripts/check-offline.sh` |
| Native sidecar support (1.29+) | task-01 | Checked by setup |
| Docker with BuildKit on the exam host (`DOCKER='sudo docker'` if root is needed) | task-04 | Pulls `golang:1.23-alpine`; no registry. Uses the local tag `fernhouse/labels:2.4.0` |
| `curl` and `tar` on the exam host | task-04, task-18 | |
| A default StorageClass | task-03 | Dynamic provisioning |
| `python3` on PATH | task-07, task-15, task-19 | Used by the Verifiers |
| `openssl` on PATH | task-18 | Setup generates two self-signed pairs |
| `helm` on PATH | task-07 | Checked by setup |
| metrics-server (`metrics.k8s.io` API) | task-11, task-14 (HPA metric) | Checked by setup for task-11 |
| A default IngressClass whose controller serves HTTPS | task-18 | Setup refuses the task without a class; the Verifier port-forwards the controller Service (`DRILL_INGRESS_SERVICE=<namespace>/<service>` if not found) |
| An enforcing CNI for traffic denial | task-19 | Without enforcement only the policy objects can pass (see COVERAGE.md) |

## Layout

```
ckad-final/
├── README.md  COVERAGE.md
├── tasks.txt  show.sh
├── setup.sh  reset.sh  verify.sh  cleanup.sh  context.sh      # Drill kit dispatchers
├── questions/exam.md                   # candidate-facing, hint-free
├── solutions/answer-key.md             # examiner only
├── solutions/solve-task-NN.sh          # 20 reference solves
├── manifests/task-NN.yaml              # seeds;  task-NN--<file> = starter copied to the workdir
├── tasks/                              # per-task acceptance criteria (examiner only)
└── scripts/
    ├── common.sh                        # kit library (+ metrics/helm prereqs, teardown hooks)
    ├── verify-task-NN.sh                # 20 Verifiers (read-only)
    ├── seed-task-NN.sh  teardown-task-NN.sh   # hooks for host/cluster-scoped state
    ├── check-offline.sh                 # offline gate, no cluster needed
    └── selftest.sh                      # live: reset → verify fails → solve → verify passes
```

## Maintainer checks

- `scripts/check-offline.sh` — syntax, executable bits, registry ↔ questions ↔
  Verifiers ↔ solves ↔ answer key, hint-free lint, manifest parsing, image
  allow-list, minutes sum ≤ 120.
- `scripts/selftest.sh [all|<id>...]` — needs a practice cluster; proves each
  task fails on its seed and passes after its reference solve.

## Known limits

- A CNI that does not enforce NetworkPolicy cannot pass task-19's two denial
  checks; the verifier is never weakened for it.
- The exam was written for Kubernetes v1.37 topics; no task depends on
  v1.37-only behaviour.
- task-16 installs CRD `crystals.final.example.com` (Final-owned, removed by
  teardown); task-03 claims storage from the
  default StorageClass.
- task-04 teardown removes the local image tag `fernhouse/labels:2.4.0` only when it carries the exam's label or was built after setup.
- Solutions ship beside the questions; keep the candidate out of `solutions/`
  (for example `chmod 700 solutions`).
