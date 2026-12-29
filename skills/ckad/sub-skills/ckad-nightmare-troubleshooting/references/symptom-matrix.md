# Symptom matrix and vantage points

Use when building simulated output and in the debrief. Outputs you return must match the row for the fault in the state.

## Symptom to layer

| What the learner sees | What it proves | Usual causes | Next evidence |
|---|---|---|---|
| `curl: (6) Could not resolve host` | DNS lookup failed; no TCP attempted | wrong name, wrong namespace, DNS egress blocked, resolver config | `nslookup`/`getent hosts`, `/etc/resolv.conf`, Service exists? |
| `curl: (7) Failed to connect ... Connection refused` | name resolved, host reachable, nothing listening on that port (RST) | targetPort/containerPort mismatch, app not listening, wrong port in URL | endpoints, pod port, `exec` listening check |
| `curl: (28) Connection timed out` / hang | packets dropped or backend not answering | NetworkPolicy drop, unreachable IP, wrong vantage point, slow app (after connect) | compare connect vs transfer time in `curl -v`; try from another pod |
| HTTP 404 with generic controller page | request reached the controller but no rule matched | Ingress host/path/class mismatch | `describe ingress`, `curl --resolve`/Host header |
| HTTP 404 with an app body | routing worked; the app has no such path | rewrite/path prefix wrong | app logs, curl pod IP directly |
| HTTP 503 controller page | no ready endpoints for the backend | selector mismatch, pods not Ready, wrong backend name/port | EndpointSlice, `get pods` Ready column |
| HTTP 503 with app/JSON body | an endpoint answered 503 | maintenance/legacy pod behind the same selector | `X-` headers, which pod answered, labels |
| HTTP 502 | controller reached an endpoint but the upstream failed | connection refused on targetPort, upstream closed connection | targetPort vs containerPort, app logs |
| HTTP 504 | upstream accepted but did not reply in time | slow app, blocked return path, timeout annotation | time to first byte, app logs, netpol |
| TLS handshake error (`curl: (35)`/`(60)`) | TCP fine, TLS negotiation failed | wrong scheme/port, missing or wrong secret, SNI/host | `curl -v` TLS lines, secret name |
| 200 but wrong content | app-level issue | wrong config, wrong backend app | logs, config, which workload answered |

Distinguish: DNS ok but TCP fails (6 is absent, 7/28 present) versus TCP ok but routing fails (connection made, then 404/503).

## Vantage points

- **Inside a Pod:** can resolve cluster DNS and reach ClusterIPs and Pod IPs (subject to NetworkPolicy). A different namespace changes short-name resolution.
- **On a node:** can usually reach Pod IPs, ClusterIPs and NodePorts, but uses the node's resolver, so Service names do not resolve.
- **External client:** only NodePort/LoadBalancer/Ingress addresses. ClusterIP and Pod IPs time out. A Host header or `--resolve` is needed for name-based Ingress.

Always have the simulated learner state where they run a command; the same command can legitimately give different results.

## Tool availability (do not assume)

Minimal images may lack `curl`, `nslookup`, `getent`, `sh`, or `ss`. Return realistic errors (`sh: curl: not found`, `OCI runtime exec failed`) and let the learner use `kubectl debug`, an ephemeral/temporary pod, or `kubectl port-forward` instead. Busybox `nslookup` output differs from bind-utils; `getent hosts` uses the container's resolver and nsswitch.
