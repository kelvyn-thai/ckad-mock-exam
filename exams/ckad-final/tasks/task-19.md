# task-19 — acceptance criteria (namespace basalt, 7 min)

Difficulty Nightmare; needs `-`; setup waits for `available`.

19 checks in `scripts/verify-task-19.sh`:

- [ ] the guard policy exists
- [ ] policy targets the web app
- [ ] policy covers ingress
- [ ] policy covers egress too
- [ ] ingress allows exactly the two allowed client groups on TCP 80
- [ ] egress allows exactly DNS to the DNS Pods, over UDP and TCP
- [ ] Deployment basalt-web finished its rollout with all replicas available
- [ ] probe pod local-allowed is ready with its label
- [ ] probe pod local-denied is ready with its label
- [ ] probe pod src-allowed is ready with its label
- [ ] probe pod src-denied is ready with its label
- [ ] verifier probe: same-namespace allowed client reaches the app
- [ ] verifier probe: cross-namespace allowed client reaches the app
- [ ] verifier probe: same-namespace other client is blocked
- [ ] verifier probe: cross-namespace other client is blocked
- [ ] same-namespace allowed client reached the app
- [ ] cross-namespace allowed client reached the app
- [ ] same-namespace other client was blocked
- [ ] cross-namespace other client was blocked
