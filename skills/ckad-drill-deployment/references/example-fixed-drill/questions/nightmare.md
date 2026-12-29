# Nightmare tasks

## nightmare-01
Difficulty: Nightmare · Target: 16 min · Namespace: laurel

The payments platform in namespace `laurel` moves to its hardened configuration before a partner audit. The partner integration has used the v2 gateway since last quarter. The changes below concern Deployment `payments-api`.

- The API container runs image `nginx:1.27-alpine`.
- `payments-api` runs 4 replicas.
- During updates at most 25% of the Pods may be unavailable and at most 50% extra Pods may exist, both written as percentages.
- Secret `payments-api-db` exists with key `db-password`, holding the password that is currently configured for the API container.
- In the API container, `DB_PASSWORD` takes its value from that key, and the password no longer appears anywhere in `payments-api`.
- The API container defines no environment variable whose name starts with `GATEWAY_V1_`; its other variables keep their current values.
- The API container requests 50m CPU and 64Mi memory and is limited to 200m CPU and 128Mi memory.
- The API container is ready only while GET `/` on port 80 succeeds.
- The files of ConfigMap `payments-api-conf` are available to the API container under `/etc/payments`, read-only.
- Every `payments-api` Pod carries the additional label `version=v2`, and the Deployment keeps selecting its Pods as it does today.
- The audit container does not change.
- Deployment `payments-worker` and Service `payments-api` belong to other teams and do not change.
- Ensure the rollout completes with all 4 replicas available.

## nightmare-03
Difficulty: Nightmare · Target: 15 min · Namespace: walnut

No `backend` Pod in namespace `walnut` is running. The SSD node pool was retired last month.

- `backend` runs 2 replicas.
- Pods may run on any Linux node and on no other kind of node.
- Pods are allowed onto nodes tainted `dedicated=backend` with effect `NoSchedule`.
- Pods prefer, but do not require, nodes labelled `zone-tier=gold`, with weight 50.
- Container `api` is limited to 100m CPU and 128Mi memory and declares no requests of its own.
- Container `metrics` pushes to `backend-cache.walnut.svc.cluster.local:9100`.
- Container `metrics` runs as user ID 65534 and refuses to run as root.
- Container `metrics` cannot gain more privileges than its parent process and drops all Linux capabilities.
- Deployment `backend-cache` does not change. The cache team has maintenance planned for Friday.
- Ensure every `backend` Pod is running and the rollout completes.

## nightmare-04
Difficulty: Nightmare · Target: 14 min · Namespace: chestnut

Users of Deployment `core-api` in namespace `chestnut` still get the old web server version, although the Deployment shows the new image. The on-call rotation changes on Monday.

- The image `nginx:1.27-alpine` reaches users.
- The maintenance mode prepared in the Deployment never reaches users, not even briefly.
- Container `api` receives every key of ConfigMap `core-api-settings` as an environment variable whose name starts with the prefix `CORE_`.
- Keys added to `core-api-settings` later reach container `api` the same way, without another change to the Deployment.
- Container `api` receives `CORE_TIMEOUT` from key `timeout-seconds` of ConfigMap `core-api-limits`.
- No other key of `core-api-limits` reaches container `api`.
- All of this reaches users as exactly one new revision.
- Deployment `core-api-docs` is rebuilt nightly by the docs team and is not part of this change.
- Ensure the rollout completes with all `core-api` replicas available.
