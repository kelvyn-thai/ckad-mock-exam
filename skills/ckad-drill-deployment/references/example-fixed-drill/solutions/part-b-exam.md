# Part B — Exam solutions

Open a task's section only after its attempt is graded. Each Fastest block is the route the matching `solutions/solve-<id>.sh` runs; where the block opens an editor, the script sends the same change as one non-interactive request.

## task-01

Inspect: `kubectl -n maple get deploy,pods` (empty) · `ls ~/ckad/example-fixed-drill/task-01`

### Fastest (CKAD)

```bash
kubectl -n maple create deployment catalog --image=nginx:1.27-alpine --image=busybox:1.36 --replicas=3 --port=80 --dry-run=client -o yaml > ~/ckad/example-fixed-drill/task-01/catalog.yaml
vi ~/ckad/example-fixed-drill/task-01/catalog.yaml
# containers: rename to web and sync; add command ["sleep","3600"] to sync
# template labels: add tier: storefront (selector stays app: catalog)
# Deployment metadata: add labels team: catalog and namespace: maple
kubectl -n maple create -f ~/ckad/example-fixed-drill/task-01/catalog.yaml
kubectl -n maple rollout status deploy/catalog
```

### Alternative — write the file from scratch (non-interactive, same as the reference solve)

```bash
cat > ~/ckad/example-fixed-drill/task-01/catalog.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: catalog
  namespace: maple
  labels:
    app: catalog
    team: catalog
spec:
  replicas: 3
  selector:
    matchLabels:
      app: catalog
  template:
    metadata:
      labels:
        app: catalog
        tier: storefront
    spec:
      containers:
      - name: web
        image: nginx:1.27-alpine
        ports:
        - containerPort: 80
      - name: sync
        image: busybox:1.36
        command: ["sleep", "3600"]
EOF
kubectl -n maple create -f ~/ckad/example-fixed-drill/task-01/catalog.yaml
kubectl -n maple rollout status deploy/catalog
```

### Alternative — create imperatively, edit, export

```bash
kubectl -n maple create deployment catalog --image=nginx:1.27-alpine --replicas=3 --port=80
kubectl -n maple edit deploy catalog
# add container sync with command ["sleep","3600"], add template label tier: storefront, add object label team: catalog
kubectl -n maple get deploy catalog -o yaml > ~/ckad/example-fixed-drill/task-01/catalog.yaml
# strip status and server-set metadata (uid, resourceVersion, generation, creationTimestamp, managedFields)
```

### Trade-offs

- Dry-run YAML plus one editor pass is the quickest route and produces the saved file as a by-product.
- Plain imperative create cannot add labels to Pods or a second container with a command, so it ends in an edit anyway, and the exported file needs cleanup.
- The generated manifest carries no namespace, so the file needs one to create the Deployment on its own.

### Traps

- Two `--image` options plus `-- sleep 3600` is rejected.
- `--port` lands on the first container only.
- Container names default to the image base names (`nginx`, `busybox`).
- `kubectl label deploy` labels the object, not the Pods.
- Adding `tier` to the selector violates the requirement.
- A manifest without a namespace creates the Deployment in whatever namespace is current.

### Verify

`./verify.sh task-01`

## task-02

Inspect: `kubectl -n cedar get deploy frontend -o jsonpath='{.spec.template.spec.containers[*].name}'` · `kubectl -n cedar get deploy frontend -o wide`

### Fastest (CKAD)

```bash
kubectl -n cedar get deploy frontend -o jsonpath='{range .spec.template.spec.containers[*]}{.name}{"\n"}{end}' > ~/ckad/example-fixed-drill/task-02/containers.txt
kubectl -n cedar patch deploy frontend -p '{"spec":{"template":{"spec":{"containers":[{"name":"http","image":"nginx:1.27-alpine","imagePullPolicy":"Always"}]}}}}'
kubectl -n cedar rollout status deploy/frontend
kubectl -n cedar get deploy frontend -o jsonpath='{range .spec.template.spec.containers[*]}{.name}={.image}{"\n"}{end}' > ~/ckad/example-fixed-drill/task-02/images.txt
```

### Alternative — set image, then edit

```bash
kubectl -n cedar set image deploy/frontend http=nginx:1.27-alpine
kubectl -n cedar edit deploy frontend
# http: imagePullPolicy: Always
kubectl -n cedar rollout status deploy/frontend
```

### Alternative — edit only

```bash
kubectl -n cedar edit deploy frontend
# http: image nginx:1.27-alpine and imagePullPolicy: Always in one save
```

### Trade-offs

- One strategic merge patch changes image and pull policy in one revision; containers merge by name, so the sidecar is not touched.
- Set image plus edit costs two revisions.

### Traps

- `set image deploy/frontend *=nginx:1.27-alpine` also changes the sidecar.
- Guessing the container name instead of reading it.
- Writing `images.txt` before the rollout has finished.

### Verify

`./verify.sh task-02`

## task-03

Inspect: `kubectl -n birch get deploy,rs,pods --show-labels` · `kubectl -n birch get rs -o custom-columns=NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].kind`

### Fastest (CKAD)

```bash
kubectl -n birch scale deploy image-processor --replicas=5
kubectl -n birch get rs -o custom-columns=NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].kind
kubectl -n birch delete rs image-processor-legacy
kubectl -n birch annotate deploy image-processor kubernetes.io/change-cause="config reload" --overwrite
kubectl -n birch rollout restart deploy image-processor
kubectl -n birch rollout status deploy/image-processor
kubectl -n birch get rs -l app=image-processor -o jsonpath='{.items[?(@.metadata.annotations.deployment\.kubernetes\.io/revision=="2")].metadata.name}' > ~/ckad/example-fixed-drill/task-03/current-rs.txt
```

### Alternative — patch replicas

```bash
kubectl -n birch patch deploy image-processor -p '{"spec":{"replicas":5}}'
```

### Alternative — edit replicas

```bash
kubectl -n birch edit deploy image-processor
# replicas: 5
```

### Alternative — template annotation instead of a restart

```bash
kubectl -n birch patch deploy image-processor -p '{"metadata":{"annotations":{"kubernetes.io/change-cause":"config reload"}},"spec":{"template":{"metadata":{"annotations":{"config-reload":"1"}}}}}'
kubectl -n birch rollout status deploy/image-processor
```

### Trade-offs

- Setting the cause before the restart lets the new ReplicaSet inherit it, so one revision carries everything.
- A hand-made template annotation does the same as a restart but takes longer to type.

### Traps

- Deleting the ReplicaSet the Deployment owns loses history and it is recreated.
- Deleting Pods instead of rolling out creates no revision and records no cause.
- Setting the cause after the restart also works (verify on a live cluster).

### Verify

`./verify.sh task-03`

## task-04

Inspect: `kubectl -n backend get deploy payments-api -o jsonpath='{.spec.strategy}'` · `kubectl -n backend rollout history deploy/payments-api`

### Fastest (CKAD)

```bash
kubectl -n backend patch deploy payments-api -p '{"spec":{"strategy":{"type":"RollingUpdate","rollingUpdate":{"maxSurge":1,"maxUnavailable":0}}}}'
kubectl -n backend annotate deploy payments-api kubernetes.io/change-cause="upgrade to 1.26" --overwrite
kubectl -n backend set image deploy/payments-api api=nginx:1.26-alpine
kubectl -n backend rollout status deploy/payments-api
# watch the surge in a second terminal: kubectl -n backend get rs -w
```

### Alternative — edit

```bash
kubectl -n backend edit deploy payments-api
# strategy: type RollingUpdate, rollingUpdate maxSurge 1 and maxUnavailable 0 (remove the Recreate type in the same save)
```

### Alternative — JSON patch

```bash
kubectl -n backend patch deploy payments-api --type=json -p '[{"op":"replace","path":"/spec/strategy","value":{"type":"RollingUpdate","rollingUpdate":{"maxSurge":1,"maxUnavailable":0}}}]'
```

### Trade-offs

- Changing the strategy first means the image update already runs under the new limits.
- Annotating before the image change lets the new ReplicaSet copy the cause.
- The deprecated record flag also writes the cause but should not be relied on.

### Traps

- A rolling-update block while the type stays Recreate is rejected.
- Both values at 0 is rejected.
- The record flag is deprecated.

### Verify

`./verify.sh task-04`

## task-05

Inspect: `kubectl -n staging rollout history deploy/checkout` · `kubectl -n staging rollout history deploy/checkout --revision=2`

### Fastest (CKAD)

```bash
kubectl -n staging rollout history deploy/checkout
kubectl -n staging rollout history deploy/checkout --revision=2
echo 2 > ~/ckad/example-fixed-drill/task-05/revision.txt
kubectl -n staging rollout undo deploy/checkout --to-revision=2
kubectl -n staging rollout status deploy/checkout
```

### Alternative — set image and set env back

```bash
kubectl -n staging set image deploy/checkout web=nginx:1.26-alpine
kubectl -n staging set env deploy/checkout -c web PRICING_ENGINE=v2
kubectl -n staging rollout status deploy/checkout
```

### Alternative — edit

```bash
kubectl -n staging edit deploy checkout
# web: image nginx:1.26-alpine, env PRICING_ENGINE=v2
```

### Trade-offs

- Undo to a named revision restores the whole Pod template in one step.
- Two reverse setters make two revisions and risk a mismatch with the recorded release.

### Traps

- Plain undo goes back to revision 3, not 2.
- Reading the number after the undo shows the renumbered revision 5 (verify on a live cluster).

### Verify

`./verify.sh task-05`

## task-06

Inspect: `kubectl -n willow get deploy core-api -o yaml` · `kubectl -n willow rollout history deploy/core-api`

### Fastest (CKAD)

```bash
kubectl -n willow rollout pause deploy/core-api
kubectl -n willow set image deploy/core-api api=nginx:1.27-alpine
kubectl -n willow set env deploy/core-api CORE_REGION=region-a CORE_LOG_FORMAT=json
kubectl -n willow set resources deploy/core-api -c api --requests=cpu=50m,memory=64Mi --limits=cpu=100m,memory=128Mi
kubectl -n willow rollout resume deploy/core-api
kubectl -n willow rollout status deploy/core-api
```

### Alternative — edit

```bash
kubectl -n willow edit deploy core-api
# api: image, env and resources in one save
```

### Alternative — strategic patch

```bash
kubectl -n willow patch deploy core-api -p '{"spec":{"template":{"spec":{"containers":[{"name":"api","image":"nginx:1.27-alpine","env":[{"name":"CORE_REGION","value":"region-a"},{"name":"CORE_LOG_FORMAT","value":"json"}],"resources":{"requests":{"cpu":"50m","memory":"64Mi"},"limits":{"cpu":"100m","memory":"128Mi"}}}]}}}}'
kubectl -n willow rollout status deploy/core-api
```

### Trade-offs

- Pause, three setters, resume gives one revision with no hand-written JSON.
- An edit or a patch is one request, but nested resources are slower to type.

### Traps

- Three changes without pausing produce revision 4.
- Forgetting to resume leaves the Deployment waiting.

### Verify

`./verify.sh task-06`

## task-07

Inspect: `kubectl -n aspen set env deploy/catalog --list` · `kubectl -n aspen get cm catalog-config -o yaml`

### Fastest (CKAD)

```bash
kubectl -n aspen set env deploy/catalog -c app --list | grep -v '^#' | cut -d= -f1 > ~/ckad/example-fixed-drill/task-07/env-before.txt
kubectl -n aspen set env deploy/catalog -c app LEGACY_CACHE- LEGACY_CDN- LOG_LEVEL=info
kubectl -n aspen set env deploy/catalog -c app --from=configmap/catalog-config --keys=currency,region
kubectl -n aspen set env deploy/catalog -c app --from=configmap/catalog-config --keys=page-size --prefix=CATALOG_
kubectl -n aspen rollout status deploy/catalog
```

The last setter replaces the literal and names the variable `CATALOG_PAGE_SIZE` (verify on a live cluster).

### Alternative — setters plus edit for CATALOG_PAGE_SIZE

```bash
kubectl -n aspen set env deploy/catalog -c app LEGACY_CACHE- LEGACY_CDN- LOG_LEVEL=info
kubectl -n aspen set env deploy/catalog -c app --from=configmap/catalog-config --keys=currency,region
kubectl -n aspen edit deploy catalog
# app: CATALOG_PAGE_SIZE with configMapKeyRef name catalog-config, key page-size (replace the literal value)
```

### Alternative — one edit for everything

```bash
kubectl -n aspen edit deploy catalog
# app: delete LEGACY_CACHE and LEGACY_CDN, LOG_LEVEL info, CATALOG_PAGE_SIZE, CURRENCY and REGION from catalog-config keys
```

### Trade-offs

- Setters are exact and quick but each one is its own revision.
- One edit makes one revision but costs typing in the editor.

### Traps

- Leaving out `-c app` also strips `LEGACY_CACHE` from `indexer`.
- A whole-ConfigMap import exposes `theme` and every other key.
- Key names are upper-cased and `-` becomes `_` when imported by key.

### Verify

`./verify.sh task-07`

## task-08

Inspect: `kubectl -n hazel get deploy payments-api -o jsonpath='{.spec.template.spec.containers[0].env}'` · `kubectl -n hazel get secret payments-db payments-gateway`

### Fastest (CKAD)

```bash
kubectl -n hazel edit deploy payments-api
# api: DB_PASSWORD and DB_USER become valueFrom.secretKeyRef (name payments-db, keys password and username), no value left beside valueFrom
# api: add envFrom with secretRef name payments-gateway (no prefix)
kubectl -n hazel rollout status deploy/payments-api
```

### Alternative — one strategic patch (non-interactive, same as the reference solve)

```bash
kubectl -n hazel patch deploy payments-api -p '{"spec":{"template":{"spec":{"containers":[{"name":"api","env":[{"name":"DB_PASSWORD","value":null,"valueFrom":{"secretKeyRef":{"name":"payments-db","key":"password"}}},{"name":"DB_USER","value":null,"valueFrom":{"secretKeyRef":{"name":"payments-db","key":"username"}}}],"envFrom":[{"secretRef":{"name":"payments-gateway"}}]}]}}}}'
kubectl -n hazel rollout status deploy/payments-api
```

### Alternative — set env for the password, edit for the rest

```bash
kubectl -n hazel set env deploy/payments-api --from=secret/payments-db --keys=password --prefix=DB_
kubectl -n hazel edit deploy payments-api
# DB_USER secretKeyRef and the envFrom entry
```

The first command turns `DB_PASSWORD` into a Secret reference (verify on a live cluster).

### Trade-offs

- One edit covers both references and the envFrom entry in one revision.
- No setter writes envFrom, so some editing or patching is unavoidable.
- A setter route needs a second step for `DB_USER`.

### Traps

- The prefix option without the keys option creates `DB_USERNAME`, not `DB_USER`.
- A `value` left beside `valueFrom` is rejected.
- Only envFrom picks up keys added to the Secret later.

### Verify

`./verify.sh task-08`

## task-09

Inspect: `kubectl -n rowan get deploy image-processor -o yaml` · `kubectl -n rowan get pods`

### Fastest (CKAD)

```bash
kubectl -n rowan edit deploy image-processor
# web: delete command; args ["nginx","-g","daemon off; worker_processes 2;"]
# resizer: delete args; command ["sh","-c","while true; do echo resized >> /scratch/out.log; sleep 5; done"]; mount volume scratch at /scratch
# add volume scratch as emptyDir; add container prefetch: image nginx:1.27-alpine, command ["sleep","3600"]
kubectl -n rowan rollout status deploy/image-processor
```

### Alternative — JSON patch (non-interactive, same as the reference solve)

```bash
kubectl -n rowan patch deploy image-processor --type=json -p '[
 {"op":"remove","path":"/spec/template/spec/containers/0/command"},
 {"op":"replace","path":"/spec/template/spec/containers/0/args","value":["nginx","-g","daemon off; worker_processes 2;"]},
 {"op":"remove","path":"/spec/template/spec/containers/1/args"},
 {"op":"add","path":"/spec/template/spec/containers/1/command","value":["sh","-c","while true; do echo resized >> /scratch/out.log; sleep 5; done"]},
 {"op":"add","path":"/spec/template/spec/containers/1/volumeMounts","value":[{"name":"scratch","mountPath":"/scratch"}]},
 {"op":"add","path":"/spec/template/spec/containers/-","value":{"name":"prefetch","image":"nginx:1.27-alpine","command":["sleep","3600"]}},
 {"op":"add","path":"/spec/template/spec/volumes","value":[{"name":"scratch","emptyDir":{}}]}
]'
kubectl -n rowan rollout status deploy/image-processor
```

### Alternative — export, edit, apply

```bash
kubectl -n rowan get deploy image-processor -o yaml > ~/ckad/example-fixed-drill/task-09/image-processor.yaml
vi ~/ckad/example-fixed-drill/task-09/image-processor.yaml
kubectl -n rowan apply -f ~/ckad/example-fixed-drill/task-09/image-processor.yaml
```

### Trade-offs

- One edit changes three containers and the volume in one revision.
- The JSON patch is the scripted equivalent but needs exact container indexes.

### Traps

- Args only for `prefetch` still runs the image's entrypoint.
- `["sh -c ..."]` as one string tries to run a binary with that name.
- `daemon off;` must stay one argument.
- Mounting the scratch volume in two containers breaks the requirement.

### Verify

`./verify.sh task-09`

## task-10

Inspect: `cat ~/ckad/example-fixed-drill/task-10/backend.yaml` · `kubectl api-resources --api-group=apps`

### Fastest (CKAD)

```bash
vi ~/ckad/example-fixed-drill/task-10/backend.yaml
# apiVersion apps/v1; namespace alder; template label tier: api (selector keeps app and tier api)
# template restartPolicy Always (or remove it); containerPort 80 as a number
kubectl -n alder create --dry-run=server -f ~/ckad/example-fixed-drill/task-10/backend.yaml
kubectl -n alder apply -f ~/ckad/example-fixed-drill/task-10/backend.yaml
kubectl -n alder rollout status deploy/backend
```

### Alternative — regenerate a skeleton and merge

```bash
kubectl -n alder create deployment backend --image=httpd:2.4-alpine --replicas=3 --port=80 --dry-run=client -o yaml > ~/ckad/example-fixed-drill/task-10/skeleton.yaml
# add tier: api to selector and template labels, memory limit 64Mi on container api, namespace alder; save as backend.yaml
kubectl -n alder apply -f ~/ckad/example-fixed-drill/task-10/backend.yaml
```

### Trade-offs

- Server-side dry-run surfaces rejections quickly but needs the cluster and reports one batch of errors at a time.
- A regenerated skeleton avoids stale fields but must be re-merged with what the author intended.

### Traps

- Changing the selector to `tier: web` drops the intended `tier=api`.
- Removing or setting the restart policy are both fine; `OnFailure` is not.
- The namespace typo in the file conflicts with `-n alder`.
- A quoted port is a string, not a number.

### Verify

`./verify.sh task-10`

## task-11

Inspect: `kubectl -n poplar describe pod -l app=frontend` · `kubectl -n poplar get deploy frontend -o yaml`

### Fastest (CKAD)

```bash
kubectl -n poplar describe pod -l app=frontend
kubectl explain deployment.spec.template.spec.containers.startupProbe
kubectl -n poplar edit deploy frontend
# web: readinessProbe httpGet path / port 80, periodSeconds 5, failureThreshold 3
# web: livenessProbe tcpSocket port 80, periodSeconds 10, initialDelaySeconds 15
# web: startupProbe httpGet path / port 80, periodSeconds 5, failureThreshold 12
# cache-warmer: livenessProbe exec command ["test","-f","/tmp/warm"]
kubectl -n poplar rollout status deploy/frontend
```

### Alternative — strategic patch per container (non-interactive, same as the reference solve)

```bash
kubectl -n poplar patch deploy frontend -p '{"spec":{"template":{"spec":{"containers":[
 {"name":"web","readinessProbe":{"httpGet":{"path":"/","port":80},"periodSeconds":5,"failureThreshold":3},"livenessProbe":{"tcpSocket":{"port":80},"periodSeconds":10,"initialDelaySeconds":15},"startupProbe":{"httpGet":{"path":"/","port":80},"periodSeconds":5,"failureThreshold":12}},
 {"name":"cache-warmer","livenessProbe":{"exec":{"command":["test","-f","/tmp/warm"]}}}]}}}}'
kubectl -n poplar rollout status deploy/frontend
```

### Alternative — export and apply

```bash
kubectl -n poplar get deploy frontend -o yaml > ~/ckad/example-fixed-drill/task-11/frontend.yaml
vi ~/ckad/example-fixed-drill/task-11/frontend.yaml
kubectl -n poplar apply -f ~/ckad/example-fixed-drill/task-11/frontend.yaml
```

### Trade-offs

- No setter exists for probes, so one edit (or patch) is the route; explain is for recalling field names.
- A patch per container is repeatable but long to type.

### Traps

- The startup budget is period times failure threshold: 5 x 12 = 60 seconds.
- Liveness must be a TCP check, readiness and startup are HTTP checks.
- A named port is fine in a probe as long as the name matches.
- A failure threshold of 3 is the default and is filled in when omitted (verify on a live cluster).

### Verify

`./verify.sh task-11`

## task-12

Inspect: `kubectl -n linden describe pod -l app=checkout` · `kubectl -n linden get cm,secret`

### Fastest (CKAD)

```bash
kubectl -n linden describe pod -l app=checkout
kubectl -n linden edit deploy checkout
# volume pages: configMap checkout-html (replaces checkout-pages)
# new volume tls: secret checkout-tls with items key tls.crt path tls.crt
# new volume cache: emptyDir
# web mounts: pages at /usr/share/nginx/html readOnly, tls at /etc/checkout/tls readOnly, cache at /var/cache/checkout
kubectl -n linden rollout status deploy/checkout
```

### Alternative — JSON patch (non-interactive, same as the reference solve)

```bash
kubectl -n linden patch deploy checkout --type=json -p '[
 {"op":"replace","path":"/spec/template/spec/volumes","value":[
  {"name":"pages","configMap":{"name":"checkout-html"}},
  {"name":"tls","secret":{"secretName":"checkout-tls","items":[{"key":"tls.crt","path":"tls.crt"}]}},
  {"name":"cache","emptyDir":{}}]},
 {"op":"replace","path":"/spec/template/spec/containers/0/volumeMounts","value":[
  {"name":"pages","mountPath":"/usr/share/nginx/html","readOnly":true},
  {"name":"tls","mountPath":"/etc/checkout/tls","readOnly":true},
  {"name":"cache","mountPath":"/var/cache/checkout"}]}
]'
kubectl -n linden rollout status deploy/checkout
```

### Alternative — single-file mount

```bash
kubectl -n linden edit deploy checkout
# tls mount: mountPath /etc/checkout/tls/tls.crt, subPath tls.crt, readOnly true
```

### Alternative — export and apply

```bash
kubectl -n linden get deploy checkout -o yaml > ~/ckad/example-fixed-drill/task-12/checkout.yaml
vi ~/ckad/example-fixed-drill/task-12/checkout.yaml
kubectl -n linden apply -f ~/ckad/example-fixed-drill/task-12/checkout.yaml
```

### Trade-offs

- One edit covers volumes and mounts in one revision; describe on a Pod names the missing object first.
- A single-file mount keeps the private key out of the container even without a list of items, but a listed item is the cleaner state.

### Traps

- There is no volume setter in kubectl (that command exists only in OpenShift).
- A Secret volume without listed items exposes every key, including the private key.
- The read-only setting belongs on the mount, not on the volume.

### Verify

`./verify.sh task-12`

## task-13

Inspect: `kubectl -n spruce get pvc image-store` · `kubectl -n spruce get deploy image-processor -o yaml`

### Fastest (CKAD)

```bash
kubectl -n spruce edit deploy image-processor
# strategy: type Recreate, delete the rollingUpdate block
# volumes: replace scratch with persistentVolumeClaim claimName image-store (mounted at /data in processor)
# Pod securityContext: runAsUser 1000, runAsNonRoot true
# processor securityContext: allowPrivilegeEscalation false, capabilities drop ["ALL"]
kubectl -n spruce set resources deploy/image-processor -c processor --requests=cpu=50m,memory=32Mi
kubectl -n spruce rollout status deploy/image-processor
```

### Alternative — JSON patch plus set resources (non-interactive, same as the reference solve)

```bash
kubectl -n spruce patch deploy image-processor --type=json -p '[
 {"op":"replace","path":"/spec/strategy","value":{"type":"Recreate"}},
 {"op":"replace","path":"/spec/template/spec/volumes","value":[{"name":"data","persistentVolumeClaim":{"claimName":"image-store"}}]},
 {"op":"replace","path":"/spec/template/spec/containers/0/volumeMounts","value":[{"name":"data","mountPath":"/data"}]},
 {"op":"add","path":"/spec/template/spec/securityContext","value":{"runAsUser":1000,"runAsNonRoot":true}},
 {"op":"add","path":"/spec/template/spec/containers/0/securityContext","value":{"allowPrivilegeEscalation":false,"capabilities":{"drop":["ALL"]}}}
]'
kubectl -n spruce set resources deploy/image-processor -c processor --requests=cpu=50m,memory=32Mi
kubectl -n spruce rollout status deploy/image-processor
```

### Alternative — export and apply

```bash
kubectl -n spruce get deploy image-processor -o yaml > ~/ckad/example-fixed-drill/task-13/image-processor.yaml
vi ~/ckad/example-fixed-drill/task-13/image-processor.yaml
kubectl -n spruce apply -f ~/ckad/example-fixed-drill/task-13/image-processor.yaml
```

### Trade-offs

- A setter is the quickest way to write requests; everything else needs an edit.
- Replacing the whole strategy object removes the old rolling-update block in one step.

### Traps

- The privilege-escalation and capabilities settings exist only per container, not on the Pod.
- Recreate with a leftover rolling-update block is rejected.
- A single-writer volume with rolling updates can hit a multi-attach error when Pods land on different nodes.

### Verify

`./verify.sh task-13`

## task-14

Inspect: `kubectl -n juniper get deploy,rs,pods --show-labels` · `kubectl -n juniper get deploy frontend -o yaml`

### Fastest (CKAD)

```bash
kubectl -n juniper get deploy frontend -o yaml > ~/ckad/example-fixed-drill/task-14/f.yaml
vi ~/ckad/example-fixed-drill/task-14/f.yaml
# selector matchLabels: add tier: edge; template labels: add tier: edge and team: web; template annotations: release: r42; Deployment labels: add tier: edge
kubectl -n juniper replace --force -f ~/ckad/example-fixed-drill/task-14/f.yaml
kubectl -n juniper rollout status deploy/frontend
```

### Alternative — edit, let it fail, replace from the saved copy

```bash
kubectl -n juniper edit deploy frontend
# the selector change is refused; kubectl prints the path of the saved copy
kubectl -n juniper replace --force -f /tmp/kubectl-edit-XXXX.yaml
```

### Alternative — delete and create

```bash
kubectl -n juniper delete deploy frontend
# trim status, uid and resourceVersion from the file first
kubectl -n juniper create -f ~/ckad/example-fixed-drill/task-14/f.yaml
kubectl -n juniper rollout status deploy/frontend
```

### Alternative — orphan the old Pods, then remove their ReplicaSet (no downtime)

```bash
kubectl -n juniper delete deploy frontend --cascade=orphan
kubectl -n juniper create -f ~/ckad/example-fixed-drill/task-14/f.yaml
kubectl -n juniper rollout status deploy/frontend
kubectl -n juniper delete rs -l 'app=frontend,tier!=edge'
```

### Trade-offs

- Forced replacement deletes and recreates in one command and tolerates the exported file as is, but all Pods are replaced at once.
- The orphan route avoids the gap at the price of removing the old ReplicaSet by hand.
- Delete plus create needs server-set metadata trimmed from the exported file first.

### Traps

- Edit, apply and patch of the selector are rejected because it is immutable (verify on a live cluster).
- `kubectl label deploy` does not relabel Pods.
- An orphaned ReplicaSet and its Pods stay behind unless removed.

### Verify

`./verify.sh task-14`
