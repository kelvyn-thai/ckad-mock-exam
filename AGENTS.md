# AGENTS.md

A CKAD practice exam: 20 tasks on a local kind cluster, scored by scripts. Setup steps for users are in [README.md](README.md).

## Do not reveal answers

When you help someone practice, do not open, quote or summarize `exams/*/solutions/`, `exams/*/tasks/`, `exams/*/COVERAGE.md` or the verify scripts. They contain the answers. To show a task, run `./show.sh <task>`. Read those files only when the user asks for a solution, or when you change the exam itself.

## Commands

- `./setup-cluster.sh`: create the cluster. Safe to run again.
- `./setup-cluster.sh --run CMD`: run one command in the exam shell, starting in `exams/`.
- `tests/check-repo.sh`: repository checks, no cluster needed. Run it after every change.
- `./setup-cluster.sh --run ckad-final/scripts/selftest.sh all`: test every task. It resets and cleans up tasks.

## Ask the user first

If the user's request already allows a step, do not ask again.

- Before you install software or stop a container or virtual machine.
- Before `./reset.sh`, `./cleanup.sh`, `./setup-cluster.sh --delete` or removing `.state/`. They delete the user's work.

## Changing the exam

Follow [CONTRIBUTING.md](CONTRIBUTING.md). Never add real exam questions or content from a commercial simulator.
