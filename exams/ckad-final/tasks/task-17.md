# task-17 — acceptance criteria (namespace ruby, 6 min)

Difficulty Nightmare; needs `-`; setup waits for `created`.

7 checks in `scripts/verify-task-17.sh`:

- [ ] service selector targets the web pods
- [ ] service selector keeps the tier
- [ ] service reaches the container serving port
- [ ] cluster port stays 80
- [ ] ready endpoints are exactly the web pods
- [ ] saved response body is the release marker
- [ ] saved headers show a successful response
