---
name: ckad-drill-serviceaccount
description: Generates a NEW scripted CKAD ServiceAccount nightmare lab on a live cluster - a context setup script that seeds a broken workload identity chain (ServiceAccount, token mount, Role, RoleBinding, decoys) plus the exam-style request text, verifier, hidden solution and cleanup. Use when the user wants CKAD ServiceAccount practice, service account drill, SA nightmare, RBAC forbidden, auth can-i, token automount, workload identity, or $ckad-drill-serviceaccount. Also triggers on "RBAC forbidden lab".
---

# CKAD ServiceAccount Nightmare Lab Generator

Each invocation = a fresh, different lab where a workload cannot reach the Kubernetes API with its own identity. Output is a bundle: **context script + exam request**, plus verifier/solution/cleanup. Reference lab: [references/example-nightmare-ledger/](references/example-nightmare-ledger/) (copy its shape, not its faults or names). Fault menu: [references/fault-patterns.md](references/fault-patterns.md).

## Invocation

`$name` below means however your agent invokes a skill (for example `$name` or `/name`).

- `$ckad-drill-serviceaccount` → nightmare, random scenario
- `$ckad-drill-serviceaccount exam|hard|nightmare` → difficulty
- `$ckad-drill-serviceaccount <topic>` (automount, token, role, binding, cross-namespace, clusterrole, can-i, least-privilege) → bias faults to topic
- Aliases: "service account drill", "SA nightmare", "RBAC forbidden lab".
- Never ask clarifying questions; pick defaults, state them in the wrap-up. One exception, the cluster confirmation:
- 🛑 Before anything changes a cluster (`setup.sh`, solution commands, `cleanup.sh`), show `kubectl config current-context` and wait for the user to confirm it is a disposable practice cluster. A reachable cluster may be production; no confirmation → run nothing against it.

## Generate (every run)

1. Pick difficulty, theme (fresh business story: ledger, clinic-portal, warehouse... new namespaces/names), faults from distinct layers of the identity chain (workload → ServiceAccount → token → Role → RoleBinding), 1 look-alike namespace and 1 over-privileged shortcut decoy. Differ from existing dirs in `~/ckad/serviceaccount/`.
2. Write to `~/ckad/serviceaccount/<YYYYMMDD-HHMM>-<slug>/`:
   - `setup.sh` — **context script** (see contract)
   - `task.md` — **exam request** (see contract)
   - `verify.sh` — grader
   - `solution.md` — hidden answer
   - `cleanup.sh`
3. `bash -n` every script. If a cluster is reachable (`kubectl get ns`) and the user has confirmed it as disposable, run `setup.sh`; verify it ends READY and `verify.sh` FAILS before the fix (exit 1), then PASSES after applying `solution.md`'s commands. If no cluster, say lab is unvalidated.
4. Show the Candidate ONLY `task.md` verbatim + how to run `setup.sh`, and start a timer. Do not show solution, setup internals or fault list.
5. On "done": run `verify.sh`, report score + time vs target, then reveal `solution.md`, debrief per layer (which `kubectl auth can-i --as=system:serviceaccount:<ns>:<sa>` / `describe rs` / logs evidence pointed at each fault). Offer `cleanup.sh`.

## setup.sh contract

- `set -euo pipefail`; require `kubectl`, `jq`; print current context; confirm the caller can impersonate (`kubectl auth can-i impersonate serviceaccounts`), else exit with a clear message.
- Lab namespaces carry label `ckad-mock-exam/lab=<slug>`; refuse and exit if a namespace already exists (never delete). Never touch `kube-system` or existing ClusterRoles/ClusterRoleBindings.
- Workload calls the API with its mounted token (curl + `kubernetes.default.svc` + `ca.crt`) and logs `SYNC OK` / `SYNC FAIL <reason>`; readiness = last call succeeded. No extra images or controllers.
- Seed with `kubectl create -f -` heredocs: broken handed-over namespace + healthy look-alike namespace with identical object names (so a wrong `-n` hits a real but wrong object) + shortcut decoy (e.g. an SA bound to `edit`).
- Sanity-check the look-alike works (`SYNC OK` in logs) and the incident reproduces (no ready pods / `can-i` = no); abort if already fixed.
- Small requests/limits; `linkerd.io/inject: disabled`. End with `<LAB> READY` + the timer hint.

## task.md contract (exam style)

Title, target time, narrative (handover/incident), explicit success criterion observable on cluster (pod Ready + log line), one irrelevant sentence, then **Rules**: workload must run as the named ServiceAccount; least privilege (no ClusterRoleBinding, no wildcard, no reuse of the decoy SA); do not change image/command/probes; repair existing Role/RoleBinding, recreate only if a field is immutable. Namespaces and object names given; faults, causes and fields never named. No hints.

## verify.sh contract

`chk "<name>" "<cmd>"` pattern, exit 0 PASS / 1 FAIL / 2 NOT RUN, prints `SCORE n/total` and `RESULT PASS|FAIL`. Checks: workload Ready + `SYNC OK` log; one check per fault; `auth can-i --as=` positive for the needed verb and negative for a neighbouring verb/resource/namespace (least privilege); look-alike SA no longer granted; no ClusterRoleBinding to the SA; decoys and container spec unchanged. Read cluster state, never the Candidate's commands.

## Hard stops

- 🛑 No hint/method/solution before an attempt. Never reset during a live attempt.
- 🛑 Grade only from verifier output; no cluster → NOT RUN.
- 🛑 Never delete existing namespaces; cleanup only deletes the lab label.
- 🛑 Never grant cluster-wide permissions in setup beyond the lab's own namespaces.
