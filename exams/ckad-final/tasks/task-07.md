# task-07 — acceptance criteria (namespace beryl, 6 min)

Difficulty Nightmare; needs `helm`; setup waits for `available`.

6 checks in `scripts/verify-task-07.sh`:

- [ ] three replicas run
- [ ] the upgraded image tag runs
- [ ] the pinned value survived the upgrade
- [ ] the release is deployed (not pending or failed)
- [ ] the release history shows the upgrade revision deployed
- [ ] saved release history shows an upgrade revision deployed
