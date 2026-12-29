# Solution — nightmare-routing (agent only, reveal after attempt)

Three independent faults, one per layer:

1. DNS: `resolver-settings` Corefile maps `amber.shop.test` to bogus `192.0.2.60`. Set it to the ingress-nginx controller Service ClusterIP
   (`kubectl get svc -A -l app.kubernetes.io/component=controller`). CoreDNS `reload 2s` picks it up; no restart needed.
2. Ingress backend: `customer-route` points to port 8080 but Service `customer-edge` exposes port 80 (name `http`). Use `port.number: 80` or `port.name: http`.
3. Service targetPort: `customer-edge` targetPort 8081, container listens on 8080 (`web`). `kubectl patch svc customer-edge -n juniper --type=json -p '[{"op":"replace","path":"/spec/ports/0/targetPort","value":"web"}]'`.

Method: curl from client -> nslookup (fault 1) -> `curl -H 'Host: amber.shop.test' http://<controller-ip>/checkout/` (503/404 → fault 2) ->
`kubectl get endpointslices -n juniper` / curl `customer-edge` directly (fault 3).

Traps: `amber-preview` selector/labels look like the "amber-cart" app; pods of the real workload are labelled `app: old-catalog`.
