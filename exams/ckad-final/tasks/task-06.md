# task-06 — acceptance criteria (namespace jade, 5 min)

Difficulty Nightmare; needs `-`; setup waits for `available`.

Summary of the checks in `scripts/verify-task-06.sh` (the script is authoritative):

- [ ] green has 3 ready replicas with the right labels, image and health check
- [ ] preview reaches only green; response saved
- [ ] live Service moved to green, not replaced, port 80
- [ ] blue unchanged
- [ ] watcher original and saw no failed request
- [ ] rollback command written
