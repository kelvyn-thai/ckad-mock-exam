# task-03 — acceptance criteria (namespace jasper, 5 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

Summary of the checks in `scripts/verify-task-03.sh` (the script is authoritative):

- [ ] original claim kept and bound
- [ ] Deployment kept, rollout complete
- [ ] data already on the claim intact
- [ ] each writer lands in its own directory
- [ ] noticeboard reads both feeds and cannot change them
- [ ] scratch is a 32Mi temporary volume
- [ ] container commands and the archivist container unchanged
