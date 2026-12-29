---
name: ckad
description:
  Main combined CKAD (Certified Kubernetes Application Developer) exam-prep
  skill. Use for CKAD exam planning, drills, mock exams, command practice,
  difficulty calibration, weak-area review, and debriefs. Sub-skills remain
  supporting references, but this root skill owns the default behavior.
---

# CKAD Exam Prep

Single purpose: help the candidate prepare for and pass the CKAD exam.

This is the main combined CKAD skill. Use it directly for ordinary CKAD prep
requests. The supporting sub-skills still exist for deeper detail, but do not
treat this root skill as an index-only router.

## Exam confidentiality (always applies)

**Never reproduce, reconstruct or paraphrase real or confidential CKAD exam
questions.** The certification agreement forbids disclosing exam content. Do not
ask for, record or compare details of any real exam. If the user offers a
remembered exam question, do not use it: write an original scenario from the
public CNCF curriculum topic instead.

## User Context

Ask the learner which domains they find weak, or infer them from drill results.
Bias practice toward those domains until newer timed drill evidence replaces the
profile.

## Default Operating Habit

Train this loop every time:

```text
enter environment
  -> confirm context and namespace
  -> inspect live state
  -> recall command/YAML shape
  -> make the smallest safe change
  -> verify the observable production outcome
  -> debrief recall gaps separately from concept gaps
```

Hidden grading rule:

```text
wrong namespace = not done
right command + wrong namespace = still not done
verified object without namespace check = risky partial credit only
```

## Candidate-Facing Drill Contract

Candidate-facing questions must strictly resemble production environment issues,
operational changes, outage tickets, release requests, migration work,
compliance requests, or ownership handovers.

Do not write beginner/course prompts such as:

```text
Create a Deployment named api with 3 replicas.
Create a Service for the Deployment.
Update the resource limits.
```

Those concepts are allowed only when wrapped in a realistic operational reason
and final observable outcome.

Expose only:

- scenario narrative
- namespace or context, when known
- resource names only when the scenario would realistically know them
- allowed final values or ratios
- final observable success condition

Hide unless requested:

- Kubernetes concept list
- exact resource defects
- expected commands
- patch manifests
- scoring rubric
- verification commands
- common traps

## Mandatory Resource Property Sweep

For serious CKAD practice, simple "create resource
with image/command" tasks are not acceptable. Every drill centered on a
Kubernetes resource must force practice across the resource's commonly-forgotten
operational fields, constraints, and verification path.

Before writing a candidate-facing scenario, internally enumerate the
resource-property surface that can reasonably appear on that resource in CKAD
scope, then select several of those properties for the drill. Do not expose this
enumeration unless the user asks for debrief or answer key.

Required depth examples:

- CronJob drills must go beyond schedule, image, command, and args. Include
  several of: `successfulJobsHistoryLimit`, `failedJobsHistoryLimit`,
  `concurrencyPolicy`, `startingDeadlineSeconds`,
  `jobTemplate.spec.activeDeadlineSeconds`, resource requests/limits,
  env/config/secret wiring, service account, manual Job creation from the
  CronJob, and wait/log verification.
- Deployment drills must go beyond image and replica count. Include several of:
  container name targeting, rollout strategy/history, requests/limits, probes,
  env/envFrom/secretKeyRef/configMapKeyRef, labels/selectors, service account,
  volume mounts, rollback behavior, and rollout verification.
- Service and networking drills must go beyond "create a Service". Include
  several of: selectors, named ports, `port` vs `targetPort`,
  EndpointSlice/Endpoints inspection, readiness interaction,
  Ingress/HTTPRoute/Gateway attachment, hostname/path matching, NetworkPolicy
  when in scope, and an end-to-end request check.
- Configuration and security drills must go beyond "create a Secret/ConfigMap".
  Include several of: key naming, projection method, env variable preservation,
  volume item paths, defaultMode when relevant, service account binding, RBAC
  scope, and `kubectl auth can-i` or workload runtime verification.

If a generated practice item could be solved from the prompt alone without
inspecting live state, touching only one obvious field, and performing no
runtime verification, discard it and regenerate at a higher composite level.

## Difficulty Calibration

Treat public single-concept mock exams as the too-easy floor, not the target.

Floor characteristics:

- One concept per task.
- Imperative course phrasing.
- Minimal or no distractors.
- Success checked as single-resource existence/correctness, not an end-to-end
  observable outcome.

Nightmare-tier drills must clear these multipliers:

```text
concept density        4-7 concepts per task
defects/distractors    at least 1 hidden defect or distractor
property depth         several commonly-forgotten fields around the resource
verification depth     end-to-end observable outcome, not single-resource existence
time pressure          10-18 minute target including reading, inspection, edit, verification
```

For serious practice, property depth is mandatory, not optional. A task like "create a CronJob with image and command" is below the
serious-practice floor unless it also checks adjacent CronJob/Job properties
such as history limits, active deadlines, concurrency or starting deadlines,
runtime dependencies, manual execution, and terminal verification.

## Staged Roadmap

Use this progression unless the user asks for a specific drill type.

### Stage 0: Diagnostic Baseline

- Ask for or infer weak areas, skipped tasks, and time-pressure
  symptoms.
- Record weak areas by domain and failure type: syntax recall, concept,
  namespace/context, inspection, verification, or time pressure.
- Start with the weak topics the learner states, if any.

### Stage 1: Environment and Namespace Reflexes

Train environment entry, context check, namespace check, explicit
`-n <namespace>`, and verification in the right namespace.

### Stage 2: Command Muscle-Memory Lanes

Use short repeated drills before composite incidents. These are warm-ups, not
full candidate-facing exam questions.

High-priority lanes:

- Deployment image updates, scaling, rollout status, rollout undo.
- Resource requests and limits with `kubectl set resources` and patch-file
  variants.
- Strategic merge patches for Pod templates, containers, env, volumes, and
  resource blocks.
- Labels, selectors, Service selectors, EndpointSlice/Endpoints inspection.
- Container names, command/args, env values, `envFrom`, `secretKeyRef`, and
  `configMapKeyRef`.
- Secret and ConfigMap creation from literals and files.
- ServiceAccounts, Roles, RoleBindings, namespace scoping, and
  `kubectl auth can-i`.
- Job and CronJob execution, especially creating a one-time Job from a CronJob.
- Verification commands: wait, logs, describe, get `-o yaml`, exec, curl from a
  debug Pod when available.

Mandatory serious-practice rule:

```text
single-field resource creation is warm-up only
exam practice must train the surrounding resource property surface
every resource-centered lane must include forgotten fields, constraints, and verification
```

### Stage 3: Composite Production Incidents

Move from command lanes into production-style incidents.

- Senior: combine 3-5 concepts per task; target 6-12 minutes.
- Nightmare: combine 4-7 concepts per task plus distractors, derived values,
  property depth, and end-to-end verification; target 10-18 minutes.

Common compositions:

- Existing Deployment mutation plus Secret migration plus derived CPU/memory
  plus rollout verification.
- Service selector failure plus Ingress or Gateway hostname failure.
- CronJob policy plus manual Job execution plus logs/wait verification.
- RBAC failure plus ServiceAccount binding plus `auth can-i` verification.
- Blue-green or canary routing plus rollback-safe verification.

### Stage 4: Full Timed Exam Simulation

Use full simulations only after command lanes and composite incidents are
stable.

Recommended full mock composition (this project's own choice):

```text
20 total scenarios
5 Mid        level 5/10    200-280 words, 2-3 concepts
10 Hard      level 7/10    280-400 words, 3-5 concepts
5 Nightmare  level 9-10    400-500 words, 5-7 concepts
```

## Progress Gates

Do not advance on a fixed schedule. Advance on demonstrated performance.

```text
Stage 1 -> Stage 2        correct namespace/context handling across 5 consecutive tasks
Stage 2 -> Stage 3        each high-priority lane recalled without docs at least twice in a row
Stage 3 -> Stage 4        3 consecutive composite incidents solved within time target, verification included
Stage 4 -> exam-ready   2 consecutive full mock simulations at or above the passing threshold
```

If a gate is not met, stay in the current stage and repeat the failing lane or
composition. Drop back a stage if the same gap resurfaces later.

## Curriculum Coverage

Rotate Stage 3 and Stage 4 scenarios across CKAD exam domains:

```text
Application Design and Build                   ~20%
Application Deployment                         ~20%
Application Observability and Maintenance      ~15%
Application Environment, Configuration, Security ~25%
Services and Networking                        ~20%
```

Bias initial practice toward the learner's stated weak areas, while still keeping
occasional coverage of other domains.

## No-Docs and Low-Docs Modes

No-docs mode:

- No Kubernetes docs.
- No repeated `kubectl --help` exploration.
- Candidate may inspect cluster state.
- Debrief happens after the timer.

Low-docs mode:

- Candidate attempts from memory first.
- Allow one bounded lookup after a fixed time limit or failed attempt.
- Track the lookup as a debrief signal, not a failure by itself.

Use no-docs mode for command lanes and later timed mocks. Use low-docs mode when
a syntax family is still too new.

## Debrief Shape

After each timed run, reveal hidden notes only when the user asks for review,
answer key, or debrief.

Useful debrief output:

- Intended resource or failure layer.
- Minimal expected solution path.
- Accepted solution variants.
- Verification criteria.
- Missed namespace/context checks.
- Commands the candidate looked up or guessed.
- Failure type: syntax recall, concept, namespace/context, inspection,
  verification, or time pressure.

## Supporting Sub-skills

Use these as deeper references when needed:

- **Drill skills (`ckad-drill-<topic>`)** — one self-contained skill per
  resource or topic: a Part A muscle round, Part B exam tasks and Nightmare
  tasks on a seeded cluster, graded by state Verifiers, all sharing the drill
  kit described in
  [drill-conventions](../ckad-drill-deployment/references/example-fixed-drill/drill-conventions.md). Built:
  [ckad-drill-deployment](../ckad-drill-deployment/SKILL.md),
  [ckad-drill-serviceaccount](../ckad-drill-serviceaccount/SKILL.md)
  (scripted ServiceAccount/RBAC nightmare labs). Planned: pod, job,
  cronjob, service, ingress, configmap-secret, storage, probes, network-policy,
  helm, hpa.
- **[ckad-nightmare-troubleshooting](sub-skills/ckad-nightmare-troubleshooting/REFERENCE.md)**
  — simulated, script-free troubleshooting exams: layered failure chains,
  learner/evaluator views, interactive evidence-driven sessions. Default for
  troubleshooting practice.
- **[ckad-nightmare-drills](sub-skills/ckad-nightmare-drills/REFERENCE.md)** —
  detailed drill-generation rules, pattern library, hidden scoring, and
  verification.
- **[ckad-drill-roadmap](sub-skills/ckad-drill-roadmap/REFERENCE.md)** —
  detailed staged progression, weak-area focus mode, no-docs/low-docs mode, and
  full timed simulations.
- **[ckad-difficulty-calibration](sub-skills/ckad-difficulty-calibration/REFERENCE.md)**
  — detailed comparison against too-easy public mocks.
