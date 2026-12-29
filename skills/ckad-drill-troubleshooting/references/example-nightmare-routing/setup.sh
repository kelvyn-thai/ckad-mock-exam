#!/usr/bin/env bash
# SETUP ONLY: application handover and broken customer URL.
# Run from this example folder: bash setup.sh
set -euo pipefail
command -v kubectl >/dev/null
command -v jq >/dev/null || { echo 'Setup requires jq.' >&2; exit 1; }
echo "Setting up in context: $(kubectl config current-context)"

# Discover the existing nginx routing infrastructure, without modifying it.
classes="$(kubectl get ingressclasses -o json)"
class_name="$(printf '%s' "$classes" | jq -r '[.items[] | select(.spec.controller == "k8s.io/ingress-nginx") | .metadata.name] | if length == 1 then .[0] else empty end')"
if [ -z "$class_name" ]; then
  echo 'Setup needs exactly one IngressClass handled by ingress-nginx. Run kubectl get ingressclasses and share the output.' >&2
  exit 1
fi
services="$(kubectl get services -A -o json)"
controller_candidates="$(printf '%s' "$services" | jq '[.items[] | select(.metadata.labels["app.kubernetes.io/name"] == "ingress-nginx" and .metadata.labels["app.kubernetes.io/component"] == "controller") | select(any(.spec.ports[]; .port == 80)) | select(.spec.clusterIP != "None" and .spec.clusterIP != null)]')"
if [ "$(printf '%s' "$controller_candidates" | jq length)" != 1 ]; then
  echo 'Setup needs exactly one ingress-nginx controller Service exposing port 80. Share kubectl get svc -A output.' >&2
  exit 1
fi
controller_namespace="$(printf '%s' "$controller_candidates" | jq -r '.[0].metadata.namespace')"
controller_service="$(printf '%s' "$controller_candidates" | jq -r '.[0].metadata.name')"
ready_endpoints="$(kubectl -n "$controller_namespace" get endpointslices -l "kubernetes.io/service-name=$controller_service" -o json | jq '[.items[].endpoints[]? | select(.conditions.ready != false)] | length')"
if [ "$ready_endpoints" -eq 0 ]; then
  echo 'Ingress controller has no ready endpoints. Restore its availability before starting this lab.' >&2
  exit 1
fi
for lab_namespace in juniper summit route-lab; do
  if kubectl get namespaces -o name | grep -qx "namespace/$lab_namespace"; then
    echo "Namespace $lab_namespace already exists. Stopped without deleting anything." >&2
    exit 1
  fi
done

kubectl create -f - <<'YAML'
apiVersion: v1
kind: Namespace
metadata:
  name: juniper
  labels:
    ckad-mock-exam/lab: nightmare-routing
---
apiVersion: v1
kind: Namespace
metadata:
  name: summit
  labels:
    ckad-mock-exam/lab: nightmare-routing
---
apiVersion: v1
kind: Namespace
metadata:
  name: route-lab
  labels:
    ckad-mock-exam/lab: nightmare-routing
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: release-settings-31
  namespace: juniper
data:
  SHOP: amber-cart
  AUDIENCE: customers
  nginx.conf: |
    events {}
    http {
      access_log /dev/stdout;
      error_log /dev/stderr;
      server {
        listen 8080;
        root /srv/site;
        location / { index index.html; }
        location = /healthz { return 200 'healthy\n'; }
      }
    }
---
apiVersion: v1
kind: Secret
metadata:
  name: payment-access-31
  namespace: juniper
type: Opaque
stringData:
  api-key: practice-only-amber-payment-key
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: release-edge-31
  namespace: juniper
spec:
  replicas: 3
  revisionHistoryLimit: 2
  selector:
    matchLabels:
      workload: release-edge-31
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  template:
    metadata:
      labels:
        workload: release-edge-31
        app: old-catalog
        track: stable
      annotations:
        linkerd.io/inject: disabled
        business-system: amber-cart
        audience: customers
    spec:
      terminationGracePeriodSeconds: 10
      initContainers:
      - name: build-page
        image: busybox:1.36
        command: [sh, -c]
        args:
        - |
          test -s /payment/api-key
          mkdir -p /site/checkout
          printf '<html><h1>%s</h1><p>Audience: %s</p><p>Release: customer-31</p></html>\n' "$SHOP" "$AUDIENCE" > /site/checkout/index.html
        envFrom:
        - configMapRef:
            name: release-settings-31
        volumeMounts:
        - name: site
          mountPath: /site
        - name: payment
          mountPath: /payment
          readOnly: true
        resources:
          requests:
            cpu: 10m
            memory: 8Mi
          limits:
            memory: 32Mi
      containers:
      - name: customer-web
        image: nginx:1.26
        command: [nginx, -c, /etc/site/nginx.conf, -g, 'daemon off;']
        env:
        - name: PAYMENT_KEY
          valueFrom:
            secretKeyRef:
              name: payment-access-31
              key: api-key
        ports:
        - name: web
          containerPort: 8080
        readinessProbe:
          httpGet:
            path: /healthz
            port: web
          initialDelaySeconds: 3
          periodSeconds: 4
        livenessProbe:
          httpGet:
            path: /healthz
            port: web
          initialDelaySeconds: 10
          periodSeconds: 10
        resources:
          requests:
            cpu: 20m
            memory: 24Mi
          limits:
            cpu: 200m
            memory: 64Mi
        volumeMounts:
        - name: site
          mountPath: /srv/site
          readOnly: true
        - name: settings
          mountPath: /etc/site
          readOnly: true
      volumes:
      - name: site
        emptyDir: {}
      - name: settings
        configMap:
          name: release-settings-31
          items:
          - key: nginx.conf
            path: nginx.conf
      - name: payment
        secret:
          secretName: payment-access-31
          defaultMode: 256
---
apiVersion: v1
kind: Service
metadata:
  name: customer-edge
  namespace: juniper
spec:
  selector:
    workload: release-edge-31
  ports:
  - name: http
    port: 80
    targetPort: 8081
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: amber-cart
  namespace: juniper
  annotations:
    description: Staff preview; owned by Juniper and excluded from the handover
spec:
  replicas: 1
  selector:
    matchLabels:
      workload: preview-31
  template:
    metadata:
      labels:
        workload: preview-31
        app: amber-cart
        track: preview
      annotations:
        linkerd.io/inject: disabled
    spec:
      containers:
      - name: preview
        image: nginx:1.26
        command: [/bin/sh, -c]
        args:
        - |
          printf '%s\n' '<html><h1>amber-cart</h1><p>Audience: staff-preview</p></html>' > /usr/share/nginx/html/index.html
          exec nginx -g 'daemon off;'
        ports:
        - name: http
          containerPort: 80
        readinessProbe:
          httpGet:
            path: /
            port: http
          periodSeconds: 5
        resources:
          requests:
            cpu: 10m
            memory: 16Mi
          limits:
            memory: 64Mi
---
apiVersion: v1
kind: Service
metadata:
  name: amber-preview
  namespace: juniper
spec:
  selector:
    workload: preview-31
  ports:
  - port: 80
    targetPort: http
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: resolver-settings
  namespace: route-lab
data:
  Corefile: |
    .:53 {
      errors
      log
      hosts {
        192.0.2.60 amber.shop.test
        fallthrough
      }
      forward . /etc/resolv.conf
      reload 2s
    }
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: resolver
  namespace: route-lab
spec:
  replicas: 1
  selector:
    matchLabels:
      app: lab-resolver
  template:
    metadata:
      labels:
        app: lab-resolver
      annotations:
        linkerd.io/inject: disabled
    spec:
      containers:
      - name: dns
        image: coredns/coredns:1.12.0
        args: [-conf, /etc/coredns/Corefile]
        ports:
        - name: dns-udp
          containerPort: 53
          protocol: UDP
        - name: dns-tcp
          containerPort: 53
          protocol: TCP
        resources:
          requests:
            cpu: 10m
            memory: 16Mi
          limits:
            memory: 64Mi
        volumeMounts:
        - name: config
          mountPath: /etc/coredns
          readOnly: true
      volumes:
      - name: config
        configMap:
          name: resolver-settings
---
apiVersion: v1
kind: Service
metadata:
  name: resolver
  namespace: route-lab
spec:
  selector:
    app: lab-resolver
  ports:
  - name: dns-udp
    port: 53
    targetPort: dns-udp
    protocol: UDP
  - name: dns-tcp
    port: 53
    targetPort: dns-tcp
    protocol: TCP
YAML

# The class is discovered above; the learner is not asked to install a controller.
kubectl create -f - <<YAML
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: customer-route
  namespace: juniper
spec:
  ingressClassName: $class_name
  rules:
  - host: amber.shop.test
    http:
      paths:
      - path: /checkout
        pathType: Prefix
        backend:
          service:
            name: customer-edge
            port:
              number: 8080
YAML

resolver_ip="$(kubectl -n route-lab get svc resolver -o jsonpath='{.spec.clusterIP}')"
kubectl create -f - <<YAML
apiVersion: v1
kind: Pod
metadata:
  name: client
  namespace: route-lab
  annotations:
    linkerd.io/inject: disabled
spec:
  dnsPolicy: None
  dnsConfig:
    nameservers:
    - $resolver_ip
    searches:
    - route-lab.svc.cluster.local
    - svc.cluster.local
    - cluster.local
    options:
    - name: ndots
      value: "1"
  containers:
  - name: http
    image: curlimages/curl:8.12.1
    command: [sh, -c, 'while true; do sleep 3600; done']
    resources:
      requests:
        cpu: 5m
        memory: 8Mi
      limits:
        memory: 32Mi
  - name: dns
    image: busybox:1.36
    command: [sh, -c, 'while true; do sleep 3600; done']
    resources:
      requests:
        cpu: 5m
        memory: 8Mi
      limits:
        memory: 32Mi
YAML

for lab_workload in release-edge-31 amber-cart; do
  kubectl -n juniper rollout status "deployment/$lab_workload" --timeout=180s
done
kubectl -n route-lab rollout status deployment/resolver --timeout=180s
kubectl -n route-lab wait --for=condition=Ready pod/client --timeout=180s
kubectl -n route-lab exec client -c dns -- nslookup amber.shop.test >/dev/null
backend_ip="$(kubectl -n juniper get pods -l workload=release-edge-31 -o jsonpath='{.items[0].status.podIP}')"
kubectl -n route-lab exec client -c http -- curl -fsS --max-time 10 "http://$backend_ip:8080/checkout/" >/dev/null
kubectl -n route-lab exec client -c http -- curl -fsS --max-time 10 http://amber-preview.juniper.svc.cluster.local >/dev/null
if kubectl -n route-lab exec client -c http -- curl -fsSL --connect-timeout 3 --max-time 5 http://amber.shop.test/checkout/ >/dev/null 2>&1; then
  echo 'Unexpected: the incident URL already works. Stop and inspect lab setup.' >&2
  exit 1
fi
echo
echo 'NIGHTMARE ROUTING LAB READY. Read task.md and start a 25-minute timer.'
echo 'Use route-lab/client for the customer request. Do not use the DNS resolver of your own machine for grading.'
