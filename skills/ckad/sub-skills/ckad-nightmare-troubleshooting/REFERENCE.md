---
name: ckad-nightmare-troubleshooting
description: Generates and runs simulated CKAD troubleshooting challenges as layered production failures (DNS, Ingress to Service to EndpointSlice to Pod, probes, config, RBAC, scheduling) with separate learner and evaluator views and an interactive, evidence-driven exam mode. Produces no shell scripts and never touches a cluster. Use when the user wants CKAD troubleshooting practice, a debugging drill, a broken Ingress/Service/DNS/probe/NetworkPolicy scenario, nightmare troubleshooting, an interactive troubleshooting exam, or $ckad-nightmare-troubleshooting.
---

# CKAD Nightmare Troubleshooting

Part of CKAD exam prep — see [ckad](../../SKILL.md) for the overall purpose and sibling skills.

Trains diagnostic reasoning: read evidence, isolate the layer, fix the cause, prove the outcome. It is not a command-memorization or setup tool. Staging and progression belong to [ckad-drill-roadmap](../ckad-drill-roadmap/REFERENCE.md); non-troubleshooting drill authoring to [ckad-nightmare-drills](../ckad-nightmare-drills/REFERENCE.md). A seeded live-cluster lab that uses setup scripts is the separate [ckad-drill-troubleshooting](../../../ckad-drill-troubleshooting/SKILL.md).

## Invocation

`$name` below means however your agent invokes a skill (for example `$name` or `/name`).

- Canonical: `$ckad-nightmare-troubleshooting`; aliases: troubleshooting drill, debugging nightmare, broken ingress/dns drill.
- Optional arguments: level `1-5`, topic (`dns`, `ingress`, `probes`, `netpol`, `rbac`, `storage`...), `single` or `chain`, mode `simulated` (default) or `real-cluster`.
- Never ask clarifying questions; pick defaults and state them in one line.

## Workflow

1. **Design** (hidden): read [scenario-design.md](references/scenario-design.md) and [taxonomy.md](references/taxonomy.md). Build the ground-truth state first, then the symptoms.
2. **Present the Learner View** only, using [output-contract.md](references/output-contract.md).
3. **Run the session** per [interactive-session.md](references/interactive-session.md): learner proposes a command, you return output derived from the state.
4. **Interpret evidence** with [symptom-matrix.md](references/symptom-matrix.md) when building outputs and in the debrief.
5. **Close**: verify the acceptance criteria against the state, then give the post-exam review. Reveal the Evaluator View only after the attempt or on request.

Worked examples (evaluator content labelled): [examples.md](references/examples.md).

## Modes

- **Simulated (default):** you play the cluster. Label every returned output `SIMULATED`. Never imply a command ran anywhere.
- **Real-cluster:** only when the learner supplies an environment and says they will run commands. You do not run or apply anything; you read the output they paste. Do not assume the scenario exists there. Lab material, if any, is plain declarative Kubernetes YAML for the learner to apply themselves.

## Hard stops

- 🛑 Never write `.sh` files, `context.sh`, setup/provision/reset/cleanup scripts, or YAML that wraps shell orchestration. Never execute commands for the learner, modify their cluster, or auto-fix anything.
- 🛑 No root cause, fix, or answer key before an attempt ends or the learner asks. Hints only on request, one level at a time, and noted in the review.
- 🛑 Keep Learner View and Evaluator View separate; no spoilers in titles, names, labels, or filenames.
- 🛑 Simulated output must be consistent with the ground-truth state and earlier output. A fix changes state only if it is valid for that state.
- 🛑 Difficulty comes from layered, solvable diagnosis, never undocumented behavior or trick questions.
- 🛑 Core scenarios stay inside CKAD scope; deeper infrastructure (CNI internals, CoreDNS Corefile, TLS) is an optional advanced extension, flagged as such.

## Short usage examples

- `$ckad-nightmare-troubleshooting` — level 3 chain, simulated.
- `$ckad-nightmare-troubleshooting 4 ingress` — nightmare Ingress to Pod chain.
- `$ckad-nightmare-troubleshooting dns single` — one DNS fault, level 1-2.
- `$ckad-nightmare-troubleshooting real-cluster` — ask the learner for their context and read their pasted output.
