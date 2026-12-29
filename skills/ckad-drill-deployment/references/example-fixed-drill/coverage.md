# Coverage Map

Agent reference for grading and for "repeat failed concepts". It names what each task tests, so never show it to the Candidate before an attempt (Hint-free rule). Task ids, namespaces, difficulty and targets live in [tasks.txt](tasks.txt); the family conventions are in [drill-conventions](drill-conventions.md).

How to use it after a graded task or set:

1. Find the missed topic in the tables below.
2. Offer the other tasks listed for it, and the matching Part A set (last table), before repeating a task the Candidate already passed.
3. For command grammar and field placement, open [deployment-command-muscle](deployment-command-muscle.md) and [deployment-schema-muscle](deployment-schema-muscle.md).

## Required Deployment topics to task ids

"(solutions)" means the topic appears as an alternative route in the task's solution file, not as a requirement in its text.

| Group | Topic | Task ids |
|---|---|---|
| Creation | create Deployment imperatively | task-01 |
| | generate manifest with client dry-run | task-01 |
| | modify generated / existing YAML | task-01, task-10 |
| | multiple replicas | task-01, task-10 |
| | custom labels | task-01, task-14 |
| | namespace handling | task-01 (manifest namespace), task-10 (namespace typo), all tasks |
| Images | update image | task-02, task-04, nightmare-01, nightmare-04 |
| | multiple containers | task-01, task-02, task-07, task-09, nightmare-01, nightmare-03 |
| | retrieve container name first | task-02, nightmare-01 |
| | imagePullPolicy | task-02 |
| Scaling | scale Deployment | task-03, nightmare-01, nightmare-03 |
| | edit replicas | nightmare-01, nightmare-03 (solutions) |
| | patch replicas | task-03 (solutions) |
| | Deployment vs ReplicaSet ownership | task-03 |
| RollingUpdate | integer values | task-04 |
| | percentage values | nightmare-01 |
| | maxUnavailable 0 | task-04 |
| | maxSurge 1 | task-04 |
| | rollout observation | task-04 |
| | rollout rollback | task-05 |
| Rollout lifecycle | rollout status | all; explicit task-04 |
| | rollout history | task-03, task-04, task-05 |
| | revision inspection | task-05 |
| | `--to-revision` | task-05 |
| | pause / multiple updates / resume | task-06, nightmare-04 |
| | broken rollout diagnosis | task-11, nightmare-04 |
| Env | direct values, multiple vars | task-06, task-07 |
| | list existing vars | task-07 |
| | delete vars | task-07, nightmare-01 |
| | `kubectl set env` | task-07, task-08, nightmare-01 (solutions) |
| | Secret values | task-08, nightmare-01 |
| | ConfigMap values | task-07, nightmare-04 |
| | `--from=secret/...` | task-08, nightmare-01 |
| | `--from=configmap/...` | task-07 |
| | selecting specific keys | task-07, task-08, nightmare-01 |
| | literal value → Secret-backed value | task-08, nightmare-01 |
| | individual `secretKeyRef` | task-08, nightmare-01 |
| | renamed Secret key → different env name | task-08, nightmare-01 |
| | `configMapKeyRef` | task-07, nightmare-04 |
| | `envFrom` | task-08, nightmare-04 |
| | env vs envFrom | task-08, nightmare-04 |
| Resources | CPU, memory | task-06, task-13, nightmare-01, nightmare-03 |
| | `kubectl set resources` | task-06, task-13, nightmare-01 (solutions) |
| | editing nested resources | nightmare-01, nightmare-03 |
| | requests only | task-13 |
| | limits only | nightmare-03 |
| | both | task-06, nightmare-01 |
| command/args | override ENTRYPOINT | task-09 (prefetch) |
| | override CMD | task-09 (web) |
| | only command | task-09 (prefetch, resizer) |
| | only args | task-09 (web) |
| | `sh -c`, multi-command shell | task-09 (resizer), nightmare-03 (reading seed) |
| | sleep | task-01, task-09 |
| | args to existing entrypoint | task-09 (web) |
| Volumes | ConfigMap volume | task-12, nightmare-01 |
| | Secret volume | task-12 |
| | emptyDir | task-09, task-12 |
| | PVC | task-13 |
| | volumeMounts / volumes / mountPath | task-09, task-12, task-13, nightmare-01 |
| | readOnly | task-12, nightmare-01 |
| Probes | readiness | task-11, nightmare-01 |
| | liveness | task-11 |
| | startup | task-11 |
| | HTTP / exec / TCP | task-11 (all three), nightmare-01 (HTTP) |
| | initialDelaySeconds / periodSeconds / failureThreshold | task-11 |
| Template metadata | template labels | task-01, task-14, nightmare-01 |
| | template annotations | task-03, task-14 |
| | metadata change triggers rollout | task-03, nightmare-01 |
| Selectors | matchLabels vs template labels | task-01, task-10, task-14 |
| | immutable selector | task-14 |
| Scheduling | nodeSelector, tolerations, affinity | nightmare-03 |
| | restartPolicy awareness | task-10 |
| Security context | runAsUser, runAsNonRoot, allowPrivilegeEscalation, capabilities | task-13, nightmare-03 |
| DeploymentSpec extras | revisionHistoryLimit, minReadySeconds, progressDeadlineSeconds | task-11 (seeded deadline) |
| Retrieval | JSONPath / custom columns to file | task-02, task-03, task-07 |

## Seeded broken starts to task ids

| Broken start | Task ids |
|---|---|
| wrong image | nightmare-01 (old version) |
| wrong replica count | nightmare-01, nightmare-03 |
| incorrect resource limit | nightmare-01 |
| missing env variable | nightmare-03 |
| literal password instead of Secret reference | task-08, nightmare-01 |
| wrong rollout strategy | task-04 |
| missing readiness probe | nightmare-01 |
| obsolete env variables | task-07, nightmare-01 |
| broken ConfigMap mount | task-12 |
| plus: failing readiness path (task-11), crashing container (task-09), rejected manifest (task-10), paused Deployment with pending change (nightmare-04), unschedulable Pods (nightmare-03) | as listed |

## Part A sets

Themes appear here and in `../solutions/part-a-muscle.md`, never in `../questions/part-a-muscle.md`. Each set holds five questions.

| Set | Theme | Question ids |
|---|---|---|
| A1 | Create and generate | A1.1 to A1.5 |
| A2 | Scale and ownership | A2.1 to A2.5 |
| A3 | Images and pull policy | A3.1 to A3.5 |
| A4 | Rollout lifecycle | A4.1 to A4.5 |
| A5 | Strategy | A5.1 to A5.5 |
| A6 | Env and config | A6.1 to A6.5 |
| A7 | Resources, command and args | A7.1 to A7.5 |
| A8 | Metadata, selectors, probes, restart policy, security | A8.1 to A8.5 |
| A9 | Annotations and history | A9.1 to A9.5 |
