# task-08 — acceptance criteria (namespace agate, 6 min)

Difficulty Nightmare; needs `-`; setup waits for `available`.

6 checks in `scripts/verify-task-08.sh`:

- [ ] the canary Deployment from the overlay is live
- [ ] canary runs one replica
- [ ] canary serves the canary release
- [ ] prod still serves the prod release
- [ ] service endpoints cover prod and canary pods
- [ ] saved render matches the canary overlay output
