# task-02 — acceptance criteria (namespace mica, 6 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

Summary of the checks in `scripts/verify-task-02.sh` (the script is authoritative):

- [ ] batch Job is Indexed, 6 completions, 3 parallel
- [ ] all six indexes succeeded
- [ ] each shard printed its own station
- [ ] restart policy Never, budget 4, deadline 300s
- [ ] exit 42 fails the Job; disruptions ignored
- [ ] CronJob schedule, Lisbon time zone, active
- [ ] Replace, 10 minute start window, history 2/4
- [ ] backfill succeeded and runs what the CronJob runs
