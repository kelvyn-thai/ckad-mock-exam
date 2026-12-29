# task-04 — acceptance criteria (namespace peridot, 6 min)

Difficulty Nightmare; needs `docker`; setup waits for `created`.

Summary of the checks in `scripts/verify-task-04.sh` (the script is authoritative):

- [ ] image exists and is under 30 MB
- [ ] runs as user 10001, carries both labels
- [ ] container answers with the built-in version
- [ ] image holds no source, secret, data, notes or toolchain
- [ ] staged build taking build argument VERSION
- [ ] build context excludes secret, samples and notes but keeps source
- [ ] exported archive names the image
