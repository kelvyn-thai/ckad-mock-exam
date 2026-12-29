# task-09 — acceptance criteria (namespace zircon, 6 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

Summary of the checks in `scripts/verify-task-09.sh` (the script is authoritative):

- [ ] all three checks ask /tour/ping on the serving port
- [ ] start-up every 3s, at least 90s allowed
- [ ] readiness 4s / 2 failures, liveness 15s / 4 failures
- [ ] Deployment kept, rollout complete, no restarts
