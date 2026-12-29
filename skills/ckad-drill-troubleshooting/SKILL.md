---
name: ckad-drill-troubleshooting
description: Generates a NEW scripted CKAD troubleshooting lab on a live cluster - a context setup script (seeds a broken multi-layer incident) plus the exam-style request text, verifier, hidden solution and cleanup. Use only when the user wants a seeded real-cluster lab with setup/verify scripts, or $ckad-drill-troubleshooting. For simulated, script-free troubleshooting exams use $ckad-nightmare-troubleshooting.
---

# CKAD Troubleshooting Lab Generator

Scripted real-cluster variant. For simulated, interactive, script-free troubleshooting practice (the default), use [ckad-nightmare-troubleshooting](../ckad/sub-skills/ckad-nightmare-troubleshooting/REFERENCE.md).

Each invocation = a fresh, different lab. Output is a bundle: **context script + exam request**, plus verifier/solution/cleanup. Reference lab: [references/example-nightmare-routing/](references/example-nightmare-routing/) (copy its shape, not its faults). Fault menu: [references/fault-patterns.md](references/fault-patterns.md).

## Invocation

`$name` below means however your agent invokes a skill (for example `$name` or `/name`).

- `$ckad-drill-troubleshooting` → nightmare, random scenario
- `$ckad-drill-troubleshooting hard|exam|nightmare` → difficulty
- `$ckad-drill-troubleshooting <topic>` (ingress, dns, netpol, rbac, probes, storage, jobs...) → bias faults to topic
- Never ask clarifying questions; pick defaults, state them in the wrap-up. One exception, the cluster confirmation:
- 🛑 Before anything changes a cluster (`setup.sh`, solution commands, `cleanup.sh`), show `kubectl config current-context` and wait for the user to confirm it is a disposable practice cluster. A reachable cluster may be production; no confirmation → run nothing against it.

## Generate (every run)

1. Pick difficulty, theme (fresh business story: shop, clinic-portal, ledger... new namespaces/names), 3-4 faults from distinct layers, 1 decoy. Differ from existing dirs in `~/ckad/troubleshooting/`.
2. Write to `~/ckad/troubleshooting/<YYYYMMDD-HHMM>-<slug>/`:
   - `setup.sh` — **context script** (see contract)
   - `task.md` — **exam request** (see contract)
   - `verify.sh` — grader
   - `solution.md` — hidden answer
   - `cleanup.sh`
3. `bash -n` every script. If a cluster is reachable (`kubectl get ns`) and the user has confirmed it as disposable, run `setup.sh`; verify it ends READY and `verify.sh` FAILS before the fix (exit 1). If no cluster, say lab is unvalidated.
4. Show the Candidate ONLY `task.md` verbatim + how to run `setup.sh`, and start a timer. Do not show solution, setup internals or fault list.
5. On "done": run `verify.sh`, report score + time vs target, then reveal `solution.md`, debrief per layer. Offer `cleanup.sh`.

## setup.sh contract

- `set -euo pipefail`; require `kubectl`, `jq`; print current context.
- Discover existing infra (IngressClass, controller Service, StorageClass, CNI NetworkPolicy support) read-only; fail with a clear message if missing. Never install controllers, never touch `kube-system`.
- Lab namespaces carry label `ckad-mock-exam/lab=<slug>`; refuse and exit if a namespace already exists (never delete).
- Seed with `kubectl create -f -` heredocs: healthy parts + injected faults + decoy workload + a `client` Pod (curl + busybox containers, own dnsConfig if DNS in scope) as customer vantage point.
- Sanity-check the HEALTHY pieces work (rollout status, direct pod curl) and that the incident symptom reproduces; abort if the symptom is already fixed.
- Practice-only secrets; small resource requests/limits; `linkerd.io/inject: disabled`.
- End with `<LAB> READY` + the timer hint.

## task.md contract (exam style)

Title, target time, narrative (handover/incident), explicit success criterion observable from the client Pod (a URL/command output), then **Rules**: what is handed over, what is NOT (decoy), what must not change (workload spec, client Pod, controller, kube-system), no replacement resources if repairing is intended. Context/namespace names given; faults, causes and methods never named. No hints.

## verify.sh contract

`chk "<name>" "<cmd>"` pattern, exit 0 PASS / 1 FAIL / 2 NOT RUN, prints `SCORE n/total` and `RESULT PASS|FAIL`. Checks = end-to-end symptom fixed through the intended path (e.g. DNS resolves to the controller IP, not a shortcut) + one check per fault + "decoy untouched" + "protected objects unchanged" (use `metadata.generation`). Read cluster state, never the Candidate's commands.

## Hard stops

- 🛑 No hint/method/solution before an attempt. Never reset during a live attempt.
- 🛑 Grade only from verifier output.
- 🛑 Never delete existing namespaces; cleanup only deletes the lab label.
