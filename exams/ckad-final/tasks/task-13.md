# task-13 — acceptance criteria (namespace slate, 7 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

15 checks in `scripts/verify-task-13.sh`:

- [ ] every rule granted to the reader stays inside the ConfigMap allow-list
- [ ] the reader ServiceAccount exists
- [ ] the reader Role exists
- [ ] the reader RoleBinding exists
- [ ] binding grants the reader Role
- [ ] binding subjects the reader account
- [ ] one rule allows get on the single named ConfigMap
- [ ] reader can get the named ConfigMap
- [ ] reader can list ConfigMaps
- [ ] reader can watch ConfigMaps
- [ ] reader cannot get the other ConfigMap
- [ ] reader cannot create ConfigMaps
- [ ] reader cannot update the named ConfigMap
- [ ] reader cannot delete the named ConfigMap
- [ ] reader cannot read Secrets
