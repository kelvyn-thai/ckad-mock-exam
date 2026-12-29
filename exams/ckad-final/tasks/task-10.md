# task-10 — acceptance criteria (namespace galena, 7 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

Summary of the checks in `scripts/verify-task-10.sh` (the script is authoritative):

- [ ] Deployment kept, rollout complete
- [ ] names, images, commands and table size unchanged
- [ ] reader limit at most 128Mi
- [ ] three containers steady without restarts
- [ ] port 80 serves readings, port 9090 the status
- [ ] termination, previous log and event evidence
