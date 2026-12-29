# CKAD Drill Roadmap

Use this reference when the user asks for a CKAD roadmap, study plan, Senior/Lead training, no-docs practice, command muscle-memory drills, constrained-workstation practice, or full timed mock exams.

The roadmap trains one operating habit:

```text
enter environment
  -> confirm context and namespace
  -> inspect live state
  -> recall command/YAML shape
  -> make the smallest safe change
  -> verify the observable production outcome
  -> debrief recall gaps separately from concept gaps
```

Do not turn the roadmap into beginner lessons. Candidate-facing drill prompts still remain production-style narratives and hide solution steps unless the user explicitly asks for debrief or answer keys.

## Staged Progression

### Stage 0: Diagnostic Baseline

Run this stage first whenever the user is resuming after a break, or has no established weak-area profile yet.

- Ask for or infer weak areas from practice: which domains, which drills ran out of time, which tasks the candidate skipped.
- If no prior data exists, run one short mixed-domain probe (4-6 quick tasks spanning different curriculum domains) purely to locate weak layers; do not score it as a real mock.
- Record the outcome as a weak-area profile: domain, failure type (syntax recall, concept, namespace/context, inspection, verification, time pressure), and confidence.
- Use the weak-area profile to bias which Stage 2 lanes and Stage 3 compositions get extra repetition. Do not discard it once Stage 1 begins; keep updating it after every drill.

### Stage 1: Environment and Namespace Reflexes

Train the candidate to start every task by entering the right environment and proving scope before mutating resources.

Practice elements:

- SSH or terminal entry when the scenario starts outside the cluster shell.
- Confirm current context and namespace.
- Use explicit `-n <namespace>` when the task names a namespace.
- Prefer fast namespace verification before and after mutation.
- Treat a correct object in the wrong namespace as incomplete.

Hidden grading rule:

```text
wrong namespace = not done
right command + wrong namespace = still not done
verified object without namespace check = risky partial credit only
```

### Stage 2: Command Muscle-Memory Lanes

Run short repeated drills where the candidate must recall syntax without docs first. These are not candidate-facing exam questions; they are warm-up lanes before composite incidents.

High-priority lanes:

- Deployment image updates, scaling, rollout status, rollout undo.
- Resource requests and limits with `kubectl set resources` and patch-file variants.
- Strategic merge patches for Pod templates, containers, env, volumes, and resource blocks.
- Labels, selectors, Service selectors, EndpointSlice/Endpoints inspection.
- Container names, command/args, env values, `envFrom`, `secretKeyRef`, and `configMapKeyRef`.
- Secret and ConfigMap creation from literals and files.
- ServiceAccounts, Roles, RoleBindings, namespace scoping, and `kubectl auth can-i`.
- Job and CronJob execution, especially creating a one-time Job from a CronJob.
- Verification commands: wait, logs, describe, get `-o yaml`, exec, curl from a debug Pod when available.

Mandatory serious-practice rule:

```text
single-field resource creation is warm-up only
exam practice must train the surrounding resource property surface
every resource-centered lane must include forgotten fields, constraints, and verification
```

Examples:

- CronJob lane: schedule plus command/args is not enough. Also practice successful/failed history limits, active deadline placement, starting deadline, concurrency policy, manual Job creation, and terminal wait/log verification.
- Deployment lane: image/replica changes are not enough. Also practice container targeting, resources, env/config/secret references, probes, rollout strategy/history, rollback, and rollout verification.
- Service/networking lane: Service creation is not enough. Also practice selectors, named ports, `targetPort`, EndpointSlice/Endpoints, readiness, Ingress/HTTPRoute/Gateway attachment, and end-to-end request verification.
- Security/config lane: Secret/ConfigMap creation is not enough. Also practice key projection, env name preservation, service accounts, RBAC scope, and `auth can-i` or runtime checks.

Debrief each miss as one of:

```text
syntax recall gap
Kubernetes concept gap
namespace/context gap
inspection gap
verification gap
time-management gap
```

### Stage 3: Composite Production Incidents

Move from command lanes into production-style incidents. A Senior drill usually combines 3-5 concepts. A Nightmare drill usually combines 4-7 concepts plus distractors, derived values, or end-to-end verification. Use [ckad-nightmare-drills](../../ckad-nightmare-drills/REFERENCE.md) to author the scenarios themselves, and [ckad-difficulty-calibration](../../ckad-difficulty-calibration/REFERENCE.md) to confirm the Nightmare tier is calibrated hard enough before assembling a set.

Common compositions:

- Existing Deployment mutation plus Secret migration plus derived CPU/memory plus rollout verification.
- Service selector failure plus Ingress or Gateway hostname failure.
- CronJob policy plus manual Job execution plus logs/wait verification.
- RBAC failure plus ServiceAccount binding plus `auth can-i` verification.
- Blue-green or canary routing plus rollback-safe verification.

### Stage 4: Full Timed Exam Simulation

Use full simulations only after command lanes and composite incidents are stable. In this project, simulations should feel like a set of production tickets written by a senior platform team, not a Kubernetes workbook.

This project's own full-mock composition (a training choice, not a description of any exam):

```text
20 total scenarios
5 Mid        level 5/10    200-280 words, 2-3 concepts
10 Hard      level 7/10    280-400 words, 3-5 concepts
5 Nightmare  level 9-10    400-500 words, 5-7 concepts
```

Each scenario should be a long, realistic paragraph or incident note. It may contain team names, operational context, partial resource names, business pressure, acceptance criteria, and final observable outcome. It must not become a checklist.

## Progress Gates Between Stages

Do not advance a candidate to the next stage on a fixed schedule; advance on demonstrated performance.

```text
Stage 1 -> Stage 2   consistent correct namespace/context handling across 5 consecutive tasks
Stage 2 -> Stage 3   each high-priority lane recalled without docs at least twice in a row
Stage 3 -> Stage 4   3 consecutive composite incidents solved within time target, verification included
Stage 4 -> exam-ready   2 consecutive full mock simulations at or above the candidate's passing threshold
```

If a gate is not met, stay in the current stage and increase repetition on the specific failing lane or composition rather than moving forward. Regression is normal: drop a candidate back a stage if the same gap resurfaces in a later stage's debrief.

## CKAD Curriculum Coverage

Rotate Stage 3 and Stage 4 scenarios across the official CKAD exam domains so practice time roughly tracks exam weight, not just pattern-library convenience:

```text
Application Design and Build            ~20%
Application Deployment                  ~20%
Application Observability and Maintenance  ~15%
Application Environment, Configuration, and Security  ~25%
Services and Networking                 ~20%
```

Before assembling a Stage 3 set or a full Stage 4 mock, check coverage against this weighting. If recent sessions over-practiced one domain (for example, repeated Service/Ingress troubleshooting) at the expense of another (for example, RBAC/ServiceAccount or ConfigMap/Secret work), rebalance the next set toward the under-practiced domain before adding more repetition to the over-practiced one.

## Weak-Area Focus Mode

When the candidate has a weak-area profile (see Stage 0), weight scenario selection toward it instead of a generic full-coverage mock.

- Spend proportionally more Stage 2 and Stage 3 time on the weak domains and failure types until fresher drill evidence replaces the profile.
- Still include occasional scenarios from strong domains, spaced out rather than dropped entirely, so recall does not decay.
- In the debrief, track whether previously-missed lanes are now solved cleanly; only mark a weak area resolved after it is solved correctly under time pressure at least twice, not once.
- If the weakness is time pressure rather than a concept gap, bias practice toward full timed Stage 4 simulations over additional untimed command lanes.
- Never build the profile from real exam content; see the confidentiality rule in [ckad](../../../SKILL.md).

## No-Docs and Low-Docs Modes

Use these modes to practise recall under time pressure. They are this project's own training constraints.

### No-Docs Mode

Rules:

- No Kubernetes docs.
- No repeated `kubectl --help` exploration.
- Candidate may inspect the cluster state.
- Candidate may use command history, aliases, and files created during the attempt if that matches the chosen practice environment.
- Debrief happens after the timer, not during the attempt.

Use no-docs mode for command lanes and later-stage timed mocks.

### Low-Docs Mode

Rules:

- Candidate attempts from memory first.
- Allow one bounded lookup after a fixed time limit or after an initial failed attempt.
- Track the lookup as a debrief signal, not a failure by itself.
- Prefer a short post-attempt correction over interrupting the flow.

Use low-docs mode when a syntax family is new enough that pure no-docs would only reinforce wrong memory.

## Constrained Workstation Practice

These are this project's own training choices for adding friction. None of them requires one exact machine setup.

Practice goals:

- Ubuntu-like shell habits.
- One primary workflow where terminal and browser compete for attention.
- Constrained resources to expose lag and slow context switching.
- Slow or awkward browser lookup; do not rely on fast search, smooth scrolling, or easy copy/paste.
- Practice typing syntax rather than copying from notes.
- Use a timer that includes reading, inspection, editing, rollout, and verification.

Acceptable setup guidance should describe constraints rather than mandate a specific OS, VM, cluster runner, or hardware profile.

## Debrief Shape

After each timed run, reveal hidden notes only when the user asks for review or answer keys.

Useful debrief output:

- Intended resource or failure layer.
- Minimal expected solution path.
- Accepted solution variants.
- Verification criteria.
- Missed namespace/context checks.
- Commands the candidate had to look up or guessed.
- Whether the miss was syntax, concept, inspection, verification, or time pressure.

Keep the debrief separate from the candidate-facing prompt. The drill prompt trains interpretation; the debrief trains correction.
