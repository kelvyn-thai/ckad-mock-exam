# Changelog

## Unreleased

- New guides: `docs/learning-roadmap.md` and `docs/exam-tips.md`, linked from the top of the README.
- The AI setup prompt works without questions, and uses an existing one-node practice cluster when there is one.
- The reference solution of task 12 no longer fails at random when `kubectl run --rm -i` prints its output twice.
- README: how to add Traefik to an existing cluster, and a warning about old answer files.

## 1.0.1 (2026-12-29)

Documentation only. The exam and its scripts are the same as in 1.0.0.

- `AGENTS.md` tells AI agents how to set up and check the project without revealing answers.
- README reorganised into seven sections, with a Quick Start that puts the AI setup first and the manual setup second.

## 1.0.0 (2026-12-29)

First release.

- One 20-task, 120-minute mock exam in `exams/ckad-final`, with automatic scoring and reset per task.
- `setup-cluster.sh` creates a kind cluster and an exam shell.
- Four AI skills in `skills/` for CKAD practice.

Known limitations:

- Task 19 does not accept one peer that selects both namespaces with a single `In` expression.
- Tested on macOS (Apple silicon) with Colima only.
