# Deployment Schema and `kubectl explain` Muscle

## Authority and version rule

The target cluster's OpenAPI schema is authoritative for a timed drill. Kubernetes evolves, and client/server versions can expose different fields or `kubectl explain` flags. Before grading or debriefing a drill:

1. Run `kubectl explain --help`; do not assume a flag exists.
2. Use `apps/v1` explicitly.
3. Treat this document as the CKAD coverage map, not a substitute for live discovery. Which task exercises which topic is tracked in [coverage](coverage.md).

The official current documentation shows `--recursive`, `--api-version`, output selection, and—in newer clients—`--max-depth`. Older clients may expose `--recursive` as one level deep and omit `--max-depth`; the skill must adapt instead of teaching nonexistent flags.

## `kubectl explain` grammar to drill

The candidate must recognize and use all supported forms without being prompted with the command:

```text
kubectl explain deployment
kubectl explain deployment --api-version=apps/v1
kubectl explain deployment --recursive
kubectl explain deployment.spec
kubectl explain deployment.spec.selector
kubectl explain deployment.spec.strategy.rollingUpdate
kubectl explain deployment.spec.template.metadata
kubectl explain deployment.spec.template.spec
kubectl explain deployment.spec.template.spec.containers
kubectl explain deployment.status
kubectl explain deployment.status.conditions
kubectl explain deployment --output=plaintext-openapiv2
```

If `kubectl explain --help` advertises `--max-depth`, drill it. If not, descend through explicit field paths. Test singular/plural resource spelling, `deploy`/`deployment` aliases where supported, field-path spelling, group/version selection, recursive output, and the difference between field names and JSONPath expressions.

## Exhaustive coverage rule

Do not define “Deployment knowledge” as a frozen shortlist. The live recursive tree includes the Deployment object, its `PodTemplateSpec`, the nested `PodSpec`, containers, and status. One Nightmare task combines several families; the bank as a whole, not a single question, covers the topics listed in [coverage](coverage.md). When a Candidate misses a family, send them to the tasks that coverage map lists for it before repeating tasks they already passed.

## Deployment object envelope

Drill exact placement and meaning of:

- `apiVersion: apps/v1`, `kind: Deployment`.
- `metadata.name`, `generateName`, `namespace`, `labels`, and `annotations`.
- Server-managed metadata that should normally be inspected but not copied into authored YAML: `uid`, `resourceVersion`, `generation`, `creationTimestamp`, `managedFields`.
- `spec` as desired state and `status` as controller-observed state.
- DNS naming grammar and the consequences of long Deployment names for generated ReplicaSet, Pod, and hostname names.

## Complete `DeploymentSpec` surface

Every field returned by live `kubectl explain deployment.spec` must enter rotation. The stable core includes:

| Field | Required muscle |
|---|---|
| `replicas` | Default, zero, manual scaling, manifest overwrite. |
| `selector` | Required, immutable after creation, matching template labels, non-overlap. |
| `template` | Required nested Pod template; changes trigger rollouts. |
| `strategy` | Default and explicit `RollingUpdate`; `Recreate`; legal nesting. |
| `minReadySeconds` | Ready versus Available and rollout timing. |
| `progressDeadlineSeconds` | Must exceed `minReadySeconds`; status failure only, no automatic rollback. |
| `revisionHistoryLimit` | Retained ReplicaSets, rollback availability, effect of zero. |
| `paused` | Paused template changes, resume behavior, progress deadline suspension. |

### Selector grammar

Drill both selector forms and their interaction with template labels:

- `matchLabels` equality requirements.
- `matchExpressions[]` with `key`, `operator`, and `values`; `In`/`NotIn` require values, while `Exists`/`DoesNotExist` do not use values.
- Selector/template mismatch rejection.
- Immutable selector updates through apply, edit, patch, or `set selector`.
- Controller conflicts from overlapping selectors.
- The difference between Deployment-object labels and Pod-template labels.

### Strategy grammar and arithmetic

Drill:

- `strategy.type: RollingUpdate | Recreate`.
- `rollingUpdate` only with `RollingUpdate`.
- `maxUnavailable` as integer or percentage; percentages round down.
- `maxSurge` as integer or percentage; percentages round up.
- `maxUnavailable` and `maxSurge` cannot both be zero.
- Temporary Pod totals, availability guarantees, in-flight rollover, and proportional scaling.

## Pod-template schema inherited by Deployment

`.spec.template` has Pod-template metadata plus a Pod spec; it does not contain its own `apiVersion` or `kind`. The generated Pods allow only `restartPolicy: Always`.

### Template metadata

Rotate:

- `template.metadata.labels` and selector compatibility.
- `template.metadata.annotations` and rollout-triggering changes.
- Why labeling the Deployment object does not label its Pods.
- Downward API use of labels/annotations when present in a scenario.

### PodSpec field families

The live recursive output is authoritative. At minimum, classify every returned field and rotate CKAD-relevant fields from these families:

- Containers: `containers`, `initContainers`, and any version-exposed container types.
- Identity: `serviceAccountName`, legacy alias behavior if exposed, `automountServiceAccountToken`.
- Scheduling: `nodeName`, `nodeSelector`, `affinity`, `tolerations`, `topologySpreadConstraints`, `schedulerName`, `priorityClassName`, `priority`, `preemptionPolicy`, `schedulingGates`.
- Pod lifecycle: `restartPolicy`, `terminationGracePeriodSeconds`, `activeDeadlineSeconds`, `readinessGates`.
- Networking and naming: `hostname`, `subdomain`, `setHostnameAsFQDN`, `hostAliases`, `hostNetwork`, `dnsPolicy`, `dnsConfig`, `enableServiceLinks`.
- Security/isolation: Pod `securityContext`, `hostPID`, `hostIPC`, `shareProcessNamespace`, `hostUsers` or version-exposed equivalents.
- Images and registry access: `imagePullSecrets`.
- Storage: `volumes`, container `volumeMounts`, `volumeDevices`, projected sources, ConfigMaps, Secrets, PVCs, emptyDir, downward API, and version-exposed volume sources.
- Runtime placement: `runtimeClassName`, `os`, overhead or version-exposed resource fields.

Do not silently declare an unfamiliar returned field out of scope. Record it, inspect its explanation, then decide whether to test schema recall, runtime behavior, or recognition-only based on the current CKAD environment.

### Container field families

For each named container, drill exact array/object nesting and container targeting:

- `name`, `image`, `imagePullPolicy`.
- `command`, `args`, `workingDir`.
- `ports[]`: `name`, `containerPort`, `protocol`, `hostPort`, `hostIP` when exposed.
- `env[]`: literal `value`, `valueFrom` sources and field/resource references.
- `envFrom[]`: ConfigMap/Secret references and prefixes.
- `resources.requests`, `resources.limits`, and version-exposed resize/restart behavior.
- `livenessProbe`, `readinessProbe`, `startupProbe`.
- `lifecycle`, container `securityContext`.
- `volumeMounts`, `volumeDevices`.
- `stdin`, `stdinOnce`, `tty`, termination-message fields when returned.

### Probe grammar

Rotate handler and timing fields:

- `exec`, `httpGet`, `tcpSocket`, and `grpc` when supported.
- `initialDelaySeconds`, `periodSeconds`, `timeoutSeconds`.
- `failureThreshold`, `successThreshold` and their probe-specific constraints.
- `terminationGracePeriodSeconds` when exposed at probe level.
- Named ports versus numeric ports, HTTP host/path/scheme/headers, and gRPC service.

## Naming, ownership, and generated labels

Candidates must infer rather than memorize one literal Pod name:

```text
Deployment name
  -> ReplicaSet name: <deployment-name>-<pod-template-hash>
  -> Pod generateName: <replicaset-name>-
  -> Pod name: <replicaset-name>-<generated-suffix>
```

Drill these facts:

- Deployment names are the basis for ReplicaSet and Pod names.
- `pod-template-hash` is generated by the Deployment controller and must not be edited.
- Owner references prove Deployment -> ReplicaSet -> Pod lineage.
- A template change creates a new ReplicaSet/revision; scaling alone does not.
- Do not manage a Deployment-owned ReplicaSet directly to solve desired-state problems.
- Canary behavior is composed from multiple Deployments and routing; it is not a hidden single-Deployment strategy field.

## Deployment status muscle

Read-only status is examinable and must be used for diagnosis. Rotate every field returned by `kubectl explain deployment.status`, including:

- `observedGeneration` versus `metadata.generation`.
- `replicas`, `updatedReplicas`, `readyReplicas`, `availableReplicas`, `unavailableReplicas`.
- Version/feature-exposed `terminatingReplicas`.
- `collisionCount`.
- `conditions[]`: `type`, `status`, `reason`, `message`, transition/update times.

Condition reasoning must cover `Available`, `Progressing`, and `ReplicaFailure`, including reasons such as new ReplicaSet creation/availability, failed creation, and progress-deadline failure. Status fields are proof and diagnosis inputs, not authored desired state.

## Drill forms

Rotate these forms without revealing which field family is being tested. In nightmare mode, none is a standalone question: embed several forms in one runnable incident and require mutation plus observable proof.

1. Write a valid Deployment skeleton from memory.
2. Repair several wrong names, types, or nesting levels in a supplied manifest.
3. Recover an unfamiliar path under time pressure with the narrowest useful `kubectl explain` query; do not reveal the path in the prompt.
4. Inspect a live Deployment and derive required values.
5. Distinguish object metadata, template metadata, Pod labels, and generated labels.
6. Predict whether a change creates a rollout/revision.
7. Diagnose status counters and conditions against ReplicaSets and Pods.
8. Recover from an invalid or stalled rollout without collateral changes.

Muscle round questions may ask placement or definitions; exam tasks earn schema credit only through placement, repair, mutation, prediction or diagnosis.

## Official sources

- [Deployments concept and behavior](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
- [Deployment `apps/v1` API reference](https://kubernetes.io/docs/reference/kubernetes-api/apps/deployment-v1/)
- [`kubectl explain` reference](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_explain/)
