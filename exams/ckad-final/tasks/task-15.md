# task-15 — acceptance criteria (namespace marble, 6 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

15 checks in `scripts/verify-task-15.sh`:

- [ ] namespace still enforces restricted
- [ ] namespace still audits restricted
- [ ] namespace still warns restricted
- [ ] namespace labels are exactly the seeded set
- [ ] Deployment marble-web kept (not deleted and recreated)
- [ ] container may not escalate privileges
- [ ] container must run as non-root
- [ ] container runs as the unprivileged user
- [ ] container is not privileged
- [ ] root filesystem is read-only
- [ ] container drops ALL capabilities
- [ ] seccomp uses the runtime default
- [ ] the unprivileged nginx image runs
- [ ] the container listens on 8080
- [ ] Deployment marble-web finished its rollout with all replicas available
