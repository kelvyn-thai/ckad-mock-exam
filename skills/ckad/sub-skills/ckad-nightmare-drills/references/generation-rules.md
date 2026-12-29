# Generation Rules

## Core Principle

Generate original CKAD practice as realistic operational scenarios. The candidate should need to read, understand, inspect, infer, modify, and verify. The question itself should not teach the solution.

This is mandatory: every candidate-facing question must strictly resemble a production environment issue, operational change, outage, release, migration, compliance request, or ownership handover. It must not resemble a simple Kubernetes lesson or course exercise.

For exam preparation, roadmap training, no-docs drills, command muscle-memory work, workstation simulation, or full timed mocks, also read [roadmap.md](../../ckad-drill-roadmap/references/roadmap.md). Roadmap mode changes the training sequence and exam constraints, but it does not relax the narrative-only candidate-facing rule.

Do not write:

```text
1. Find the Deployment.
2. Create a Secret.
3. Patch envFrom.
4. Run rollout status.
```

Also do not write course-style prompts:

```text
Create a Deployment named api with 3 replicas.
Create a Service for the Deployment.
Update the resource limits.
```

Those concepts are allowed only after being wrapped in a realistic operational reason and final observable outcome.

## Mandatory Resource Property Sweep

For serious CKAD practice, simple "create resource with image/command" tasks are not acceptable. Every drill that centers on a Kubernetes resource must force practice across the resource's commonly-forgotten operational fields, constraints, and verification path.

Before writing a candidate-facing scenario, internally enumerate the resource-property surface that can reasonably appear on that resource in CKAD scope, then select several of those properties for the drill. Do not expose this enumeration to the candidate unless they ask for a debrief.

Examples of required depth:

- CronJob drills must go beyond schedule, image, command, and args. Include several of: `successfulJobsHistoryLimit`, `failedJobsHistoryLimit`, `concurrencyPolicy`, `startingDeadlineSeconds`, `jobTemplate.spec.activeDeadlineSeconds`, resource requests/limits, env/config/secret wiring, service account, manual Job creation from the CronJob, and wait/log verification.
- Deployment drills must go beyond image and replica count. Include several of: container name targeting, rollout strategy/history, requests/limits, probes, env/envFrom/secretKeyRef/configMapKeyRef, labels/selectors, service account, volume mounts, rollback behavior, and rollout verification.
- Service and networking drills must go beyond "create a Service". Include several of: selectors, named ports, `port` vs `targetPort`, EndpointSlice/Endpoints inspection, readiness interaction, Ingress/HTTPRoute/Gateway attachment, hostname/path matching, NetworkPolicy when in scope, and an end-to-end request check.
- Configuration and security drills must go beyond "create a Secret/ConfigMap". Include several of: key naming, projection method, env variable preservation, volume item paths, defaultMode when relevant, service account binding, RBAC scope, and `kubectl auth can-i` or workload runtime verification.

If a generated practice item could be solved from the prompt alone without inspecting live state, touching only one obvious field, and performing no runtime verification, discard it and regenerate at a higher composite level.

Prefer:

```text
The checkout service in namespace commerce is being prepared for tonight's release. Security has asked that the database settings currently embedded in the workload no longer appear directly in the workload specification, but the application must continue to see the same environment variable names. Operations also wants the new image deployed with four available replicas, and the containers must not be allowed to consume more than twice their requested CPU or memory. Apply the change without recreating the Deployment, and consider the work complete only when the new revision is healthy.
```

## Candidate-Facing Contract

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

## Originality and Exam Safety

**Never reproduce, reconstruct or paraphrase confidential exam questions.** If the user offers a remembered exam question, do not use it; write an original scenario from the public curriculum topic instead.

## Narrative Style

Write as one of:

- production incident report
- change request
- handover note from another team
- release readiness ticket
- on-call restoration task
- platform migration request

The narrative may be casual or terse, but it must not become a solution outline. Use paragraphs by default. Bullet lists are acceptable only when they represent realistic acceptance criteria and do not reveal implementation order.

## Difficulty

Senior drills should combine 3-5 concepts and usually fit 6-12 minutes.

Nightmare drills should combine 4-7 concepts, include at least one hidden defect or derived value, and usually fit 10-18 minutes.

At least 60-75% of drills should start from existing resources. Prefer broken or incomplete resources over blank-slate creation.

For full timed Senior/Lead simulations, prefer the roadmap composition:

```text
5 Mid scenarios
10 Hard scenarios
5 Nightmare scenarios
```

This project's own choice for long-form practice is a scenario of 200-500 words. Longer prompts should add operational context, ambiguity, and acceptance criteria, not solution hints.

## Hidden Drill Plan

For each generated scenario, internally prepare:

```text
title
difficulty
candidate scenario
concepts tested
initial cluster state
hidden defects or traps
expected solution path
accepted solution variants
verification criteria
scoring rubric
partial credit notes
time target
```

Only reveal the candidate scenario by default.

## Ambiguity Rules

Good ambiguity forces inspection:

- several similar Pods exist, but labels, images, owners, or Services identify the intended one
- Service and backend exist, but EndpointSlice exposes selector failure
- hostname fails while backend curl works, pointing to Ingress or Gateway routing

Bad ambiguity is guessing. Do not make the intended target impossible to identify from available evidence.

## Verification Wording

Describe the final observable outcome, not the command.

Bad:

```text
Run kubectl rollout status and kubectl logs.
```

Good:

```text
The change is complete only when all requested replicas are available and requests to shop.internal.example return successfully.
```

## Command Muscle Memory Bias

These drills are meant to train execution speed under pressure. Prefer scenarios that reward fluent use of:

```text
kubectl get -o yaml
kubectl describe
kubectl create secret generic --from-literal
kubectl create job --from=cronjob
kubectl set image
kubectl set resources
kubectl scale
kubectl patch
kubectl rollout status
kubectl rollout undo
kubectl wait
kubectl logs
kubectl exec
kubectl auth can-i
```

Do not expose this command list in candidate-facing drills unless the user asks for a practice sheet or debrief.
