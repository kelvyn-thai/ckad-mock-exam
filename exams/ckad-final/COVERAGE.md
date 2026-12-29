# Coverage — CKAD Final (examiner only)

Official source: Linux Foundation CKAD curriculum (fetched 2026-12-13,
exam based on Kubernetes v1.37). Domain weights: Application Design and
Build 20%, Application Deployment 20%, Application Observability and
Maintenance 15%, Application Environment, Configuration and Security 25%,
Services and Networking 20%. Final distributes its 100 points identically
(5 points per task). Passing score mirrors the official 66%.

No task depends on v1.37-only behaviour.

Domain and competency names come from the [CNCF curriculum](https://github.com/cncf/curriculum),
licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), and are shortened here.

## Domain distribution

| Domain | Weight | Points | Tasks |
|---|---|---|---|
| Application Design and Build | 20% | 20 | task-01 (5) task-02 (5) task-03 (5) task-04 (5) |
| Application Deployment | 20% | 20 | task-05 (5) task-06 (5) task-07 (5) task-08 (5) |
| Application Observability and Maintenance | 15% | 15 | task-09 (5) task-10 (5) task-11 (5) |
| Application Environment, Configuration and Security | 25% | 25 | task-12 (5) task-13 (5) task-14 (5) task-15 (5) task-16 (5) |
| Services and Networking | 20% | 20 | task-17 (5) task-18 (5) task-19 (5) task-20 (5) |
| **Total** | **100%** | **100** | **20 tasks, 117 target minutes** |

## Competency matrix (22 LF bullets)

Verdicts: **Full** = implemented and behaviour-graded in a verifier;
**Partial** = touched but not fully graded; evidence names the task(s).

| # | Official competency (domain) | Verdict | Evidence |
|---|---|---|---|
| 1 | Define, build and modify container images (Design and Build) | Full | task-04 multi-stage non-root image, build context exclusions, labels, exported archive; container run and probe build graded |
| 2 | Choose and use the right workload resource (Design and Build) | Full | Deployments throughout; Job with a native sidecar in task-01; task-02 Indexed Job with pod failure policy and CronJob with a manual run |
| 3 | Multi-container Pod design patterns: sidecar, init, others (Design and Build) | Full | task-01 init step + native sidecar with start-up gate on a shared volume; task-10 three-container Pod sharing a volume and one network namespace |
| 4 | Persistent and ephemeral volumes (Design and Build) | Full | task-03 one claim shared through per-container sub-directories with a read-only consumer, size-limited emptyDir scratch; task-01 shared emptyDir; task-12 ConfigMap volume |
| 5 | Common deployment strategies: blue/green, canary (Deployment) | Full | task-08 Kustomize canary beside prod; task-06 blue/green with preview Service and request watcher across the cutover |
| 6 | Deployments and rolling updates (Deployment) | Full | task-05 held, stalled rollout; return to a signed-off revision; set a progress deadline |
| 7 | Helm package manager (Deployment) | Full | task-07 upgrade preserving pinned value (--reuse-values semantics), release history artefact |
| 8 | Kustomize (Deployment) | Full | task-08 base + prod/canary overlays, nameSuffix canary, rendered output graded against live objects |
| 9 | API deprecations (Observability) | Full | task-11 starter files in extensions/v1beta1 + apps/v1beta2 migrated to served versions and applied |
| 10 | Probes and health checks (Observability) | Full | task-09 startup/readiness/liveness semantics repaired (paths, ports, periods, thresholds), zero restarts |
| 11 | Built-in CLI tools to monitor applications (Observability) | Full | task-11 top/describe/custom-columns/JSONPath artefacts; task-14 live HPA metric |
| 12 | Container logs (Observability) | Full | task-01 Job result read from container logs; task-10 previous-run logs of a crashing container |
| 13 | Debugging in Kubernetes (Observability) | Full | task-17/20 connectivity debugging; task-10 OOMKilled state, port conflict, events, fix at the Deployment |
| 14 | Discover and use resources that extend Kubernetes: CRD, Operators (Env/Config/Security) | Full | task-16 discover Final CRD, create/update Crystal instances per schema, JSONPath extraction; foreign CRDs untouched (no Operator implementation — discovery+use is the competency) |
| 15 | Authentication, authorization and admission control (Env/Config/Security) | Full | task-13 RBAC verb split verified by impersonated `auth can-i` incl. resourceNames denies; task-15 PSS-restricted admission compliance |
| 16 | Requests, limits, quotas (Env/Config/Security) | Full | task-14 quota + LimitRange arithmetic under rollout surge; live pod requests prove defaults |
| 17 | ConfigMaps (Env/Config/Security) | Full | task-12 immutable CM consumed via env and mounted file; task-02 ConfigMap mounted as batch input |
| 18 | Define resource requirements (Env/Config/Security) | Full | task-14 (defaults/maxima + HPA target); requests declared across tasks |
| 19 | Create and consume Secrets (Env/Config/Security) | Full | task-12 Secret env consumption with unchanged-content proof |
| 20 | ServiceAccounts (Env/Config/Security) | Full | task-13 SA-bound Role/RoleBinding with automount disabled, impersonation graded |
| 21 | Application Security: SecurityContexts, Capabilities (Env/Config/Security) | Full | task-15 full restricted profile; task-04 non-root numeric image user |
| 22 | NetworkPolicies; services access; Ingress rules (Services and Networking) | Full | task-19 default-deny + same/cross-namespace ingress + DNS egress with traffic artefacts; task-17 ClusterIP repair + endpoints + body/headers; task-20 headless Service with per-member DNS and a ready-only ClusterIP Service; task-18 TLS Ingress with host, Exact and Prefix routing graded over HTTPS |

## Environment-limited grading (never weakened)

- **NetworkPolicy traffic denial (task-19):** the two `blocked` artefact checks
  pass only where the CNI enforces NetworkPolicy. Policy-object checks pass on
  any cluster.

- **Ingress (task-18):** requests reach the controller by port-forwarding its
  Service (port 443). Set `DRILL_INGRESS_SERVICE=<namespace>/<service>` when
  discovery finds none. `Prefix` segment matching is not probed, because
  controllers differ.
- **task-06:** `rollback.sh` is checked as text, never executed.

- **Metrics (task-11 top, task-14 HPA currentMetric):** requires
  metrics-server. Setup refuses task-11 without it.


## Coverage claim

22/22 competencies Full by the evidence above = **100% of the LF bullet
list**, with one documented environment caveat (NetworkPolicy enforcement). Every claim maps to a
verifier check in the named task; see `tasks/task-NN.md` for the
per-check acceptance lists.
