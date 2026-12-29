# nightmare-routing — Application handover and broken customer URL (25 min)

Juniper handed the customer-facing part of `amber-cart` to you. Customers report that
`http://amber.shop.test/checkout/` fails.

Context `route-lab`/`client` is the customer vantage point (use `-c http` for curl, `-c dns` for nslookup).

Make `http://amber.shop.test/checkout/` return the customer page (`Audience: customers`) through the cluster's
existing ingress-nginx controller, as seen from `route-lab/client`.

Rules:
- Handed over: namespace `juniper`, the `release-edge-31` workload and everything it uses, `customer-edge` Service, `customer-route` Ingress.
- Not handed over: the `amber-cart` Deployment and `amber-preview` Service (staff preview). Do not change them or route customers to them.
- Fix resolver config in `route-lab` as needed. Do not change the `client` Pod, the ingress controller, its IngressClass, or anything in `kube-system`.
- Do not edit the `release-edge-31` Deployment; the Pods are healthy.
- No new Ingress/Service replacing the existing ones; repair them.
