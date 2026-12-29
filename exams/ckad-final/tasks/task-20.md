# task-20 — acceptance criteria (namespace obsidian, 5 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

Summary of the checks in `scripts/verify-task-20.sh` (the script is authoritative):

- [ ] headless lockhouse-peers, every member answers by name
- [ ] two members ready
- [ ] Service lockhouse serves ready members only
- [ ] auditor reads lockhouse-2 by stable name
- [ ] StatefulSet and roster unchanged
