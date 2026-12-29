# Nightmare solutions

Open a task's section only after its attempt is graded. Each Fastest block is the route the matching `solutions/solve-<id>.sh` runs; where the block opens an editor, the script sends the same change as one non-interactive request.

## nightmare-01

Inspect: `kubectl -n laurel get deploy,svc,cm` · `kubectl -n laurel set env deploy/payments-api --list` · `kubectl -n laurel get deploy payments-api -o yaml`

### Fastest (CKAD)

```bash
kubectl -n laurel set env deploy/payments-api -c api --list
kubectl -n laurel create secret generic payments-api-db --from-literal=db-password=Pa55-laurel
kubectl -n laurel rollout pause deploy/payments-api
kubectl -n laurel set image deploy/payments-api api=nginx:1.27-alpine
kubectl -n laurel scale deploy/payments-api --replicas=4
kubectl -n laurel set env deploy/payments-api -c api GATEWAY_V1_URL- GATEWAY_V1_TIMEOUT-
kubectl -n laurel set env deploy/payments-api -c api --from=secret/payments-api-db --keys=db-password
kubectl -n laurel set resources deploy/payments-api -c api --requests=cpu=50m,memory=64Mi --limits=cpu=200m,memory=128Mi
kubectl -n laurel edit deploy payments-api
# strategy: rollingUpdate maxUnavailable "25%", maxSurge "50%"
# api: readinessProbe httpGet path / port 80
# volume conf from configMap payments-api-conf; api mounts it at /etc/payments with readOnly true
# template labels: add version: v2 (selector stays app: payments-api)
kubectl -n laurel rollout resume deploy/payments-api
kubectl -n laurel rollout status deploy/payments-api
```

The key-import setter names the variable `DB_PASSWORD` and replaces the literal of that name (verify on a live cluster).

### Alternative — strategic patch for the editor part (non-interactive, same as the reference solve)

```bash
kubectl -n laurel patch deploy payments-api -p '{"spec":{"strategy":{"rollingUpdate":{"maxUnavailable":"25%","maxSurge":"50%"}},"template":{"metadata":{"labels":{"version":"v2"}},"spec":{"volumes":[{"name":"conf","configMap":{"name":"payments-api-conf"}}],"containers":[{"name":"api","readinessProbe":{"httpGet":{"path":"/","port":80}},"volumeMounts":[{"name":"conf","mountPath":"/etc/payments","readOnly":true}]}]}}}}'
```

Run it in place of the editor step, while the Deployment is still paused, then resume and wait for the rollout.

### Alternative — one edit for everything

```bash
kubectl -n laurel rollout pause deploy/payments-api
kubectl -n laurel edit deploy payments-api
# api: image, drop GATEWAY_V1_*, DB_PASSWORD valueFrom secretKeyRef payments-api-db/db-password, resources, readiness probe, mount
# replicas 4, strategy percentages, volume, template label version: v2
kubectl -n laurel rollout resume deploy/payments-api
```

### Trade-offs

- Pausing first folds every setter and the editor pass into one revision.
- Setters cover image, replicas, environment and resources exactly; strategy, probe, volume and Pod labels have no setter, so one editor pass or patch is unavoidable.
- One big edit is a single request but the nested resource and secret reference blocks are slow to type.

### Traps

- Labelling the object instead of the Pod template leaves the Pods without `version=v2`.
- Setters without `-c api` also change `audit`.
- `set env --all` or a broad label selector also changes `payments-worker`.
- Percentages must be quoted strings in JSON; a bare number is an integer.
- `echo` (or an encoded line) puts a trailing newline into the Secret; a literal does not.

### Verify

`./verify.sh nightmare-01`

## nightmare-03

Inspect: `kubectl -n walnut get pods` · `kubectl -n walnut describe pod -l app=backend` (FailedScheduling reasons) · `kubectl -n walnut get deploy backend -o yaml`

### Fastest (CKAD)

```bash
kubectl -n walnut describe pod -l app=backend
kubectl -n walnut scale deploy backend --replicas=2
kubectl -n walnut edit deploy backend
# nodeSelector: replace disktype: ssd with kubernetes.io/os: linux
# tolerations: key dedicated, operator Equal, value backend, effect NoSchedule
# affinity: nodeAffinity preferredDuringSchedulingIgnoredDuringExecution, weight 50, zone-tier In [gold]
# api: delete the requests block, resources limits cpu 100m memory 128Mi
# metrics: securityContext runAsUser 65534, runAsNonRoot true, allowPrivilegeEscalation false, capabilities drop ["ALL"]
kubectl -n walnut logs deploy/backend -c metrics
kubectl -n walnut set env deploy/backend -c metrics METRICS_TARGET=backend-cache.walnut.svc.cluster.local:9100
kubectl -n walnut rollout status deploy/backend
```

The `metrics` container only crashes once Pods are scheduled, so its log is read after the editor pass.

### Alternative — JSON patch plus set env (non-interactive, same as the reference solve)

```bash
kubectl -n walnut scale deploy backend --replicas=2
kubectl -n walnut patch deploy backend --type=json -p '[
 {"op":"replace","path":"/spec/template/spec/nodeSelector","value":{"kubernetes.io/os":"linux"}},
 {"op":"replace","path":"/spec/template/spec/tolerations","value":[{"key":"dedicated","operator":"Equal","value":"backend","effect":"NoSchedule"}]},
 {"op":"add","path":"/spec/template/spec/affinity","value":{"nodeAffinity":{"preferredDuringSchedulingIgnoredDuringExecution":[{"weight":50,"preference":{"matchExpressions":[{"key":"zone-tier","operator":"In","values":["gold"]}]}}]}}},
 {"op":"replace","path":"/spec/template/spec/containers/0/resources","value":{"limits":{"cpu":"100m","memory":"128Mi"}}},
 {"op":"add","path":"/spec/template/spec/containers/1/securityContext","value":{"runAsUser":65534,"runAsNonRoot":true,"allowPrivilegeEscalation":false,"capabilities":{"drop":["ALL"]}}}
]'
kubectl -n walnut set env deploy/backend -c metrics METRICS_TARGET=backend-cache.walnut.svc.cluster.local:9100
kubectl -n walnut rollout status deploy/backend
```

### Alternative — export, fix, apply

```bash
kubectl -n walnut get deploy backend -o yaml > ~/ckad/example-fixed-drill/nightmare-03/backend.yaml
vi ~/ckad/example-fixed-drill/nightmare-03/backend.yaml
kubectl -n walnut apply -f ~/ckad/example-fixed-drill/nightmare-03/backend.yaml
```

### Trade-offs

- One editor pass covers placement, resources and security in one revision; the setter handles the missing variable.
- The resources setter cannot do the limits-only change here: the new limit is below the seeded CPU request, so removing the request needs an editor pass or a JSON patch.
- Writing the container index into a JSON patch is fast but breaks silently if the container order differs.

### Traps

- `--requests=cpu=0` sets a zero request instead of removing it.
- A Pod gets requests defaulted from its limits, but the Deployment template keeps none (verify on a live cluster).
- Allow-privilege-escalation and capabilities exist only per container; setting the user at Pod level also changes `api`.
- The second container only fails once the Pods are scheduled, so read its log after the first fix.

### Verify

`./verify.sh nightmare-03`

## nightmare-04

Inspect: `kubectl -n chestnut get deploy core-api -o jsonpath='{.spec.paused}'` · `kubectl -n chestnut get rs,pods -o wide` · `kubectl -n chestnut get cm`

### Fastest (CKAD)

```bash
kubectl -n chestnut get deploy core-api -o jsonpath='{.spec.paused}'
kubectl -n chestnut get rs
kubectl -n chestnut get pods -o wide
kubectl -n chestnut edit deploy core-api
# api: delete env CORE_MODE
# api: envFrom configMapRef core-api-settings with prefix CORE_
# api: env CORE_TIMEOUT valueFrom configMapKeyRef core-api-limits, key timeout-seconds
kubectl -n chestnut rollout resume deploy/core-api
kubectl -n chestnut rollout status deploy/core-api
kubectl -n chestnut rollout history deploy/core-api
```

Edit while the Deployment is still paused; resume last.

### Alternative — strategic patch while paused (non-interactive, same as the reference solve)

```bash
kubectl -n chestnut patch deploy core-api -p '{"spec":{"template":{"spec":{"containers":[{"name":"api","env":[{"name":"CORE_MODE","$patch":"delete"},{"name":"CORE_TIMEOUT","valueFrom":{"configMapKeyRef":{"name":"core-api-limits","key":"timeout-seconds"}}}],"envFrom":[{"prefix":"CORE_","configMapRef":{"name":"core-api-settings"}}]}]}}}}'
kubectl -n chestnut rollout resume deploy/core-api
kubectl -n chestnut rollout status deploy/core-api
```

### Alternative — setter for the removal, edit for the rest

```bash
kubectl -n chestnut set env deploy/core-api -c api CORE_MODE-
kubectl -n chestnut edit deploy core-api
# api: envFrom with prefix CORE_, env CORE_TIMEOUT from the configMapKeyRef
kubectl -n chestnut rollout resume deploy/core-api
```

### Trade-offs

- Changing everything while paused folds it into one new revision and keeps maintenance mode out of every ReplicaSet.
- No setter writes `envFrom` or a single renamed key, so one editor pass or patch is unavoidable.
- The strategic patch deletes a list entry by name; a JSON patch needs the exact index.

### Traps

- Resuming first sends maintenance mode live and adds a second revision.
- `set env --from=configmap/core-api-limits --keys=timeout-seconds --prefix=CORE_` creates `CORE_TIMEOUT_SECONDS`, not `CORE_TIMEOUT`.
- `set env --from` writes one variable per key and never writes `envFrom`, so keys added later never arrive.

### Verify

`./verify.sh nightmare-04`
