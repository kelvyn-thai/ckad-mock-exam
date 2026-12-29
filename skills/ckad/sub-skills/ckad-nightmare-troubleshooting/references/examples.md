# Worked examples

Three reference scenarios showing shape, depth and consistency. Each has a Learner View (safe to show) and an **EVALUATOR VIEW (never show before the debrief)**. Generate new names, namespaces, ports and fault combinations every run; do not replay these.

---

## Example 1 — Level 2: worker cannot find its upstream (DNS)

### Learner View

**Title:** Invoice worker stalls after the data-team migration. **Level:** 2. **Time:** 10 min. **CKAD:** services and networking, observability.

The invoice worker in namespace `billing` stopped producing summaries after the ledger API moved to the data team's namespace last week. Context: `billing` and `data`. You run commands from the `kubectl` workstation and may `exec` into the worker Pod (it has `nslookup` and `curl`).

Symptom: worker logs show the upstream cannot be reached. **Done when** the worker logs show a successful summary fetch and the Deployment is fully rolled out. **Rules:** nothing in `data` or `kube-system` may change; do not recreate the worker Deployment.

### EVALUATOR VIEW

- **Model:** worker (ns `billing`) sets `LEDGER_URL=http://ledger-api/v1/summary`. Service `ledger-api` (ClusterIP 10.96.40.12:80, healthy, 2 endpoints) lives in `data`.
- **Root cause (1):** short name `ledger-api` resolves only inside its own namespace; the worker is in `billing`.
- **Evidence:** logs `curl: (6) Could not resolve host: ledger-api`; `nslookup ledger-api` → `nslookup: can't resolve 'ledger-api'`; `nslookup ledger-api.data` → `10.96.40.12`; `cat /etc/resolv.conf` → `search billing.svc.cluster.local svc.cluster.local cluster.local`, `nameserver 10.96.0.10`; `nslookup kubernetes.default` succeeds (CoreDNS is healthy).
- **Fix:** set host to `ledger-api.data` (or `.data.svc.cluster.local`) in the Deployment env and wait for the rollout. Accepted: an `ExternalName` Service `ledger-api` in `billing`.
- **Verify:** `kubectl -n billing rollout status deploy/invoice-worker`; `logs --tail=3` shows `summary fetched`.
- **Wrong assumptions:** "CoreDNS is broken" (restarting it touches `kube-system`: penalize); "the Service has no endpoints" (`get endpointslices -n data` shows two).
- **Rubric highlights:** localizes to DNS from curl exit 6 (2), shows the cross-namespace cause with `nslookup` both ways (3), minimal change (1), verification (2).

---

## Example 2 — Level 3: Ingress to Service to EndpointSlice to Pod

### Learner View

**Title:** Storefront orders page returns errors after Thursday's release. **Level:** 3. **Time:** 15 min. **CKAD:** services and networking, observability.

Namespace `shop`. Customers request `http://shop.example.test/orders` through the cluster's NGINX Ingress; operations reports errors. Run commands from the workstation; the Ingress controller is reachable on a NodePort and you may send requests with a `Host` header or `--resolve`. Pods have `curl` only.

**Done when** 20 requests to `/orders` through the Ingress return the orders JSON. **Rules:** repair the existing Ingress and Service; do not replace them. `orders-preview` belongs to the staff preview — do not change it and do not route customers to it.

### EVALUATOR VIEW

- **Model:** Ingress `storefront` (host `shop.example.test`, path `/orders` Prefix) → Service `orders:80`. Service `orders`: selector `app: orders`, targetPort `8081`. Deployment `orders-api` (2 replicas, Ready): labels `app=orders-api`, container port 8080 named `http`. Decoy: Service `orders-preview` (selector `app=orders-api`, port 80 → `http`).
- **Staged symptoms:**
  1. External request → controller HTML `503 Service Temporarily Unavailable`. `describe ingress storefront` → `/orders  orders:80 (<none>)`. `get endpointslices -l kubernetes.io/service-name=orders` → ENDPOINTS `<unset>`. `get pods --show-labels` → `app=orders-api`.
  2. After fixing the selector to `app: orders-api`: endpoints appear on port `8081`; request now returns `502 Bad Gateway`. `curl pod-ip:8081` → `Connection refused`; `curl pod-ip:8080` → 200 (valid but misleading: the app is fine).
  3. After targetPort → `http` (or 8080): 200 with the JSON.
- **Root causes (2):** selector label mismatch; targetPort mismatch. The 503 masks the 502.
- **Fix:** `kubectl -n shop patch svc orders ...` for the selector, then targetPort. Pointing the Ingress at `orders-preview` is wrong (violates the rule).
- **Verify:** 20 requests 200; `get endpointslices` shows two ready endpoints on 8080.
- **Wrong assumptions:** "the Ingress rule is wrong" (it is correct); "pods are unhealthy" (they are Ready). Outside-in or inside-out both work; the `describe ingress` backend line and EndpointSlice are the key evidence.

---

## Example 3 — Level 4: readiness plus networking nightmare

### Learner View

**Title:** Ledger gateway failures during month-end close. **Level:** 4. **Time:** 25 min. **CKAD:** services and networking, application deployment, observability, configuration and security.

Namespace `ledger`, ingress controller in `ingress-nginx`. Finance reaches `http://ledger.example.test/api/entries` through the Ingress and reports errors, some constant, some intermittent, changing as the team tried things. The cluster enforces NetworkPolicy. You run from the workstation and from a debug Pod you may create in `ledger` (image with `curl` and `nslookup`).

**Done when** 30 consecutive requests through the Ingress return the entries JSON, each in under 2 seconds, with all desired `ledger-api` replicas Ready. **Rules:** no delete/recreate of `ledger-api`, the Service, the Ingress or the NetworkPolicy (edit them); `ledger-api-v0` belongs to the retiring team and must keep its two replicas; no changes outside `ledger`.

### EVALUATOR VIEW

- **Model:** Ingress `ledger-gw` rule host `ledgr.example.test` (typo). Service `ledger-api` selector `app: ledger-api`. Deployment `ledger-api` (3 replicas, label `app=ledger-api,rel=v1`) readiness probe path `/ready` (app serves `/healthz` only) → 0/3 Ready. Decoy and trap: Deployment `ledger-api-v0` (2 replicas, `app=ledger-api,rel=v0`, Ready via `/healthz`) answers 503 JSON `{"reason":"maintenance"}`. NetworkPolicy `allow-gateway` selects only `rel=v1` pods and allows ingress from pods in `ledger` plus namespaces labeled `name=gateway`; the real controller namespace has `kubernetes.io/metadata.name=ingress-nginx` and no such label. `v0` pods are not selected by any policy.
- **Staged symptoms (state order):**
  1. Host typo → controller 404 page for every request. `describe ingress` shows the typo'd host.
  2. After fixing the host → 503 JSON from the app (not the controller page; `X-`/body shows maintenance). Only `v0` pods are endpoints because `v1` pods are NotReady. `get pods` shows `0/3`; events `Readiness probe failed: ... statuscode: 404`.
  3. After fixing the probe path → mixed: the legacy pods keep returning 503 for ~40% of requests, and requests to `v1` pods time out through the Ingress → controller `504`. From a debug Pod in `ledger`, `curl v1-pod-ip:8080/healthz` → 200 (same-namespace traffic is allowed; misleading but valid).
  4. After narrowing the Service selector to `rel: v1` → requests all 504 (NetworkPolicy blocks the controller).
  5. After fixing the policy namespaceSelector to `kubernetes.io/metadata.name: ingress-nginx` → 200.
- **Root causes (4):** Ingress host typo; readiness probe path; Service selector matches the legacy release; NetworkPolicy namespaceSelector label mismatch.
- **Fix-order dependencies:** none strict; symptoms reveal in the order above. Any order of fixes is valid.
- **Verify:** 30 requests 200 under 2 s; `get pods -l app=ledger-api` shows 3 v1 Ready + 2 v0 untouched; Service endpoints contain only v1; `describe netpol allow-gateway` shows the new selector.
- **Wrong assumptions:** "the 503 means the app is down" (it is the legacy release); "scale v0 down" (violates a rule); "disable the policy" (not minimal; penalize); "pod-IP curl works so the Service path is fine".
- **Rubric highlights:** identifies each cause with its evidence (3 each), uses EndpointSlice and labels for the selector cause, uses a Pod in `ledger` versus the external vantage point to reason about the policy, protected objects untouched (2), verification (2).

---

## Validation notes for these examples

Checked on authoring: state, outputs and fixes agree; each fault has evidence the CKAD toolset can reach; fixes are independent (or stated); levels match the difficulty table; learner views name no cause or fix; no shell script is involved. Example 3's NetworkPolicy leg assumes a CNI that enforces policy and the stated namespace labels.
