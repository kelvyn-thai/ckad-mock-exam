# task-18 — acceptance criteria (namespace spinel, 6 min)

Difficulty Nightmare; needs `ingressclass`; setup waits for `available`.

Summary of the checks in `scripts/verify-task-18.sh` (the script is authoritative):

- [ ] TLS Secret with the pair valid for both hosts
- [ ] TLS section covers both hosts
- [ ] backends referenced by port name
- [ ] Exact /branch-status and Prefix /loans
- [ ] HTTPS routing for both hosts
- [ ] backend Deployments unchanged
