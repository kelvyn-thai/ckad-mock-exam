# Contributing

## Original scenarios only

Write every scenario yourself, from the public CNCF CKAD curriculum topics.

Never submit real exam content, or content from a commercial exam simulator. This includes copies, translations, paraphrases, renamed versions and questions rebuilt from memory. Such pull requests are closed.

## Changing a task

A task has a row in `tasks.txt`, a section in `questions/exam.md` and in `solutions/answer-key.md`, a seed manifest, a verify script, a solve script and criteria in `tasks/`. Keep them consistent. Question text must not name commands, flags or field paths.

## Run the checks

No cluster needed:

```bash
tests/check-repo.sh
```

If Python has the `yaml` module, manifest parsing is checked too. Otherwise that step is skipped.

With a disposable practice cluster (it resets and cleans up tasks):

```bash
./setup-cluster.sh
./setup-cluster.sh --run ckad-final/scripts/selftest.sh all
```

The self-test proves that each task fails on its starting state and passes after its reference solution.
