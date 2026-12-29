# task-12 — acceptance criteria (namespace ivory, 5 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

7 checks in `scripts/verify-task-12.sh`:

- [ ] greeting env reads the greeting key
- [ ] token env reads the token key
- [ ] the ConfigMap stayed immutable
- [ ] the ConfigMap content is unchanged
- [ ] the Secret content is unchanged
- [ ] the mounted file carries the greeting key
- [ ] saved response body joins the mounted greeting and the token
