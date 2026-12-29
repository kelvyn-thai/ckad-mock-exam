# Troubleshooting taxonomy

Pick faults from here when designing the ground-truth state. Core = CKAD scope. Advanced = optional extensions; use only when the learner asks or at level 5, and say so.

## A. Workloads (core)

| Fault | Primary evidence |
|---|---|
| CrashLoopBackOff: wrong command/args, missing env or Secret key, bad config path | `describe` last state + exit code, `logs --previous` |
| ImagePullBackOff / ErrImagePull: bad tag, registry, missing pull secret | `describe` events |
| Pending: requests too large, nodeSelector/taint, unbound PVC, quota | `describe` events (`FailedScheduling`), `get events` |
| Probes: wrong path/port, liveness kill loop, startup too short | events `Unhealthy`, restart count, `Ready` column |
| Resources: OOMKilled, CPU throttling, LimitRange default surprises | `describe` reason `OOMKilled`, `get limitrange` |
| Rollouts: bad image or probe stalls update, wrong strategy, ReplicaSet drift | `rollout status/history`, `get rs` |
| ConfigMap/Secret: key renamed, wrong projection, env not refreshed until restart | `describe` env, `exec` printenv |

## B. Networking and discovery (core)

| Fault | Primary evidence |
|---|---|
| DNS name wrong/short name across namespaces | `curl` exit 6, `nslookup`, `/etc/resolv.conf` search list |
| Service selector or label mismatch | empty `EndpointSlice`, `get pods --show-labels` |
| targetPort / named port mismatch | endpoints exist, `Connection refused` / 502 |
| Pods not Ready so endpoints removed | `Ready` 0/n, EndpointSlice `ready: false` |
| NodePort/ClusterIP misuse (reaching ClusterIP from outside) | timeout from external vantage point |
| Ingress host/path/pathType mismatch | 404 from controller default backend |
| Ingress backend name/port wrong | `describe ingress` backend `<error>`/`<none>`, 503 |
| Rewrite/backend routing errors | app-level 404 vs controller 404 (body differs) |
| NetworkPolicy missing allow (ingress or DNS egress) | timeout with healthy endpoints, `get netpol`, selectors |
| HTTP vs HTTPS behavior | `curl -v` scheme, port, redirect |

Advanced: CoreDNS ConfigMap errors, TLS secret/handshake failures, controller-class mismatch, CNI policy enforcement differences.

## C. Configuration, scheduling, storage (core unless noted)

ServiceAccount missing or wrong token use; RBAC `forbidden` (`auth can-i`, Role vs ClusterRole, wrong namespace in binding); Job `backoffLimit`/`activeDeadlineSeconds`, CronJob schedule/`concurrencyPolicy`/suspend; securityContext (`runAsNonRoot`, read-only root filesystem, volume permissions); ResourceQuota and LimitRange rejections; PV/PVC (`Pending`, storageClass, accessMode, mountPath) — advanced: StatefulSet volumeClaimTemplates, topology.

## D. Diagnostic symptoms to distinguish

`Could not resolve host`, `Connection refused`, `Connection timed out`, HTTP 404, 502, 503, 504, TLS handshake failure, application-level errors (valid HTTP, wrong content), DNS ok but TCP failing, TCP ok but HTTP routing failing. Mapping in [symptom-matrix.md](symptom-matrix.md).
