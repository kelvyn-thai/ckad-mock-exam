# Pattern Library

Use these patterns to compose original Senior/Nightmare CKAD drills. Combine patterns when useful, but keep each task solvable in the target time.

For roadmap-based exam prep or full exam simulation, select these patterns as later-stage production incidents after the candidate has warmed up with SSH/context/namespace checks and command muscle-memory lanes from [roadmap.md](../../ckad-drill-roadmap/references/roadmap.md). Do not duplicate roadmap rules here; use this library for the incident shapes, hidden traps, scoring, and verification criteria.

## Composite CronJob

Candidate-facing scenario should sound like a scheduled operational workload, not a field checklist.

Strict depth rule: never generate a CronJob drill that only asks for schedule, image, command, and args. A serious CronJob drill must include multiple CronJob/Job lifecycle controls plus a forced one-time execution and verification path.

Concepts to hide internally:

- cron expression
- container command and args
- `jobTemplate.spec.activeDeadlineSeconds`
- `successfulJobsHistoryLimit`
- `failedJobsHistoryLimit`
- `startingDeadlineSeconds`
- `concurrencyPolicy`
- namespace, service account, ConfigMap, Secret, or resource requirements
- manual execution with `kubectl create job --from=cronjob/<name>`
- wait/log verification of the created Job

Minimum serious-practice composition:

```text
schedule + command/args
+ at least two lifecycle fields (successful history, failed history, deadline, starting deadline, concurrency)
+ at least one runtime dependency or security constraint (env/config/secret, service account, or resources)
+ manual Job creation from the CronJob
+ terminal wait/log verification before the task is considered complete
```

Common traps:

- confusing pod termination grace with Job active deadline
- waiting for the next schedule instead of creating a one-time Job from the CronJob
- placing deadline fields in the wrong part of the manifest
- mixing successful and failed history limits
- misusing command vs args

Scoring example:

```text
15% schedule
15% command/args
15% deadline
10% successful history
10% failed history
10% extra policy/env/resource requirement
15% manual Job from CronJob
10% runtime/log verification
```

## Composite Deployment Mutation

Use an existing Deployment and require inspection before mutation.

Strict depth rule: never generate a Deployment drill that only changes image or replica count. Include resource-property pressure that requires inspecting container names and preserving existing behavior.

Concepts to hide internally:

- inspect current resources
- derive CPU or memory from existing request/limit, another container, or a reference workload
- migrate plaintext env values into a Secret
- preserve environment variable names
- choose `envFrom.secretRef` when keys match, or `env.valueFrom.secretKeyRef` when they do not
- update image
- scale replicas
- keep or change rollout strategy
- verify rollout
- optionally rollback and verify final state

Good resource derivation examples:

```text
limit = 2 x existing request
request = 1/2 existing limit
```

Common traps:

- changing values without inspecting the source
- overwriting unrelated resource settings
- losing env variable names during Secret migration
- using `envFrom` when explicit key mapping is required
- recreating the Deployment when the scenario requires preserving rollout history
- updating image but failing rollout verification

## Service, Ingress, and Gateway Troubleshooting

For interactive troubleshooting exams with simulated output and learner/evaluator views, use [ckad-nightmare-troubleshooting](../../ckad-nightmare-troubleshooting/REFERENCE.md). This section stays as the pattern list for drills authored here.

Make the task an end-to-end connectivity incident. The final requirement should be an observable request through a hostname, route, or gateway, not merely a healthy Pod.

Strict depth rule: never generate a networking drill that stops at Service existence. The candidate must inspect the chain far enough to prove whether traffic reaches ready endpoints and the externally requested hostname/path.

Layer model:

```text
Pod readiness
Pod labels
Service selector
EndpointSlice / Endpoints
Service port and targetPort
Ingress backend / HTTPRoute backendRef
hostname and path
Gateway listener / parentRef
NetworkPolicy when in scope
curl expected host
```

Hidden defects may include:

- Service selector typo
- targetPort mismatch
- Pods not Ready because probe path is wrong
- Ingress host/path mismatch
- backend service name or port mismatch
- HTTPRoute not attached to Gateway
- Gateway listener hostname mismatch
- NetworkPolicy blocking the path

Common traps:

- stopping after a successful Pod or Service curl when the scenario requires hostname success
- fixing the wrong resource because multiple similar apps exist
- ignoring EndpointSlice
- changing Deployment labels instead of the safer Service selector, or vice versa, without checking owner impact

## Blue-Green and Canary

Make these strategy tasks concrete through routing and verification.

Blue-green concepts:

- existing blue Deployment is serving traffic
- create or update green Deployment
- Service selector switches traffic only when green is healthy
- rollback path is a selector switch back to blue
- preserve labels so endpoints are unambiguous

Canary concepts:

- stable and canary Deployments
- two Services or one Service plus label strategy
- Ingress/Gateway weighting if available in cluster
- limited replica split when weighting is not supported
- verify both versions and final routed behavior

Common traps:

- changing the stable Deployment in place when the scenario asks for blue-green
- switching Service selector before the new version is Ready
- leaving both versions selected unintentionally
- failing to verify which version receives traffic

## Scoring Guidance

Score behavior, not one exact command path. Accept imperative commands, patch files, edited manifests, or generated YAML when the final Kubernetes state and verification match the scenario.

Typical score buckets:

```text
20-30% correct discovery and target selection
20-30% correct resource mutation
15-25% preservation of existing behavior and unrelated config
15-25% rollout/runtime verification
10-20% cleanup, rollback, or strategy-specific requirement
```

Give partial credit when an earlier layer is correct even if final end-to-end verification fails.
