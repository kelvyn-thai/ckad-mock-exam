# task-05 — acceptance criteria (namespace citrine, 6 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

Summary of the checks in `scripts/verify-task-05.sh` (the script is authoritative):

- [ ] Deployment kept, 5 replicas, not paused, rollout complete
- [ ] the live ReplicaSet is the signed-off release
- [ ] progress deadline 45s
- [ ] sign-off ConfigMap unchanged
- [ ] all five Pods serve the signed-off table
