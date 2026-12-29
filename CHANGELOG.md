# Changelog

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
