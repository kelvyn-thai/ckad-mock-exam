# task-14 — acceptance criteria (namespace flint, 6 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

22 checks in `scripts/verify-task-14.sh`:

- [ ] the compute quota exists
- [ ] quota caps cpu requests at 1200m
- [ ] quota caps memory requests at 1Gi
- [ ] quota caps pods at 6
- [ ] the limit range exists
- [ ] default cpu limit is 200m
- [ ] default memory limit is 128Mi
- [ ] default cpu request is 100m
- [ ] default memory request is 64Mi
- [ ] maximum cpu limit is 500m
- [ ] maximum memory limit is 256Mi
- [ ] the api Deployment exists
- [ ] replicas sit in the autoscaler range (created at 3)
- [ ] rollout surges by one pod
- [ ] rollout keeps every pod available
- [ ] pods carry the limit-range default requests
- [ ] the autoscaler exists
- [ ] autoscaler scales between 2 and 4
- [ ] autoscaler minimum is 2
- [ ] autoscaler targets the api deployment
- [ ] autoscaler targets 60 percent cpu utilization
- [ ] autoscaler reports a live cpu metric
