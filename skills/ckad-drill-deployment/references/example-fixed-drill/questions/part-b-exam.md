# Part B — Exam tasks

## task-01
Difficulty: Hard · Target: 7 min · Namespace: maple

The catalog team is moving a new service onto the practice cluster, and namespace `maple` is still empty. The setup must be reproducible from a saved manifest.

- Create Deployment `catalog` in namespace `maple` with 3 replicas.
- Container `web` runs image `nginx:1.27-alpine` and exposes container port 80.
- Container `sync` runs image `busybox:1.36` and sleeps for 3600 seconds.
- Every Pod carries the labels `app=catalog` and `tier=storefront`, but the Deployment selects its Pods by `app=catalog` only.
- The Deployment object itself carries the label `team=catalog`.
- The manifest the Deployment was created from is saved as `~/ckad/example-fixed-drill/task-01/catalog.yaml`, and that file by itself is enough to create the Deployment in `maple`.
- Ensure the rollout completes.

## task-02
Difficulty: Hard · Target: 6 min · Namespace: cedar

Deployment `frontend` in namespace `cedar` runs a web server container and a log shipping sidecar. The web server needs a version bump, and the team wants a record of the container layout before and after.

- Write the names of all containers of `frontend`, one per line, in the order they are defined, to the file named `containers` with the extension `.txt` in `~/ckad/example-fixed-drill/task-02/`.
- The web server container runs image `nginx:1.27-alpine`.
- The image of the web server container is pulled from the registry every time one of its containers starts.
- The log shipping sidecar stays exactly as it is.
- After the rollout has completed, write each container as `<container>=<image>`, one per line, in the same order, to `~/ckad/example-fixed-drill/task-02/images.txt`.
- Ensure the rollout completes with all replicas available.

## task-03
Difficulty: Hard · Target: 8 min · Namespace: birch

Deployment `image-processor` in namespace `birch` is under-provisioned, and the namespace still holds leftovers from an earlier migration. The configuration it reads was updated today.

- `image-processor` runs 5 replicas.
- A ReplicaSet in `birch` that no Deployment manages is obsolete: remove it together with its Pods, and remove nothing that `image-processor` manages.
- ConfigMap `image-processor-config` was updated: every `image-processor` Pod is replaced once, through one new revision, so that it reads the current configuration. No container setting changes.
- The release history of `image-processor` shows the cause `config reload` for this release.
- When everything else is done, write the name of the ReplicaSet that now manages the `image-processor` Pods to `~/ckad/example-fixed-drill/task-03/current-rs.txt`.
- Ensure the rollout completes.

## task-04
Difficulty: Hard · Target: 8 min · Namespace: backend

Deployment `payments-api` in namespace `backend` must be safe to update during business hours, and then move to the next web server release.

- During any update of `payments-api`, at least 4 Pods stay available and no more than 5 Pods exist at the same time. The Deployment keeps its 4 replicas.
- Release image `nginx:1.26-alpine` for container `api`.
- The release history of `payments-api` shows the cause `upgrade to 1.26` for the revision that runs that image.
- Ensure the rollout completes.

## task-05
Difficulty: Hard · Target: 8 min · Namespace: staging

A pricing defect has shown up in namespace `staging` in the releases of Deployment `checkout` that came after the one recorded as `hotfix pricing`.

- `checkout` runs exactly the Pod configuration of the release recorded as `hotfix pricing`.
- Write that release's revision number, as it was shown before your change, to `~/ckad/example-fixed-drill/task-05/revision.txt`.
- `checkout` keeps its 3 replicas.
- Ensure the rollout completes.

## task-06
Difficulty: Hard · Target: 8 min · Namespace: willow

Deployment `core-api` in namespace `willow` needs a configuration release, and the audit trail must show it as one single step.

- Container `api` of `core-api` gets all of the following as exactly one new revision.
- It runs image `nginx:1.27-alpine`.
- It receives the environment variables `CORE_REGION=region-a` and `CORE_LOG_FORMAT=json`.
- It requests 50m CPU and 64Mi memory.
- It is limited to 100m CPU and 128Mi memory.
- Ensure the rollout completes with all 3 replicas available and no change left waiting.

## task-07
Difficulty: Hard · Target: 8 min · Namespace: aspen

Deployment `catalog` in namespace `aspen` carries environment variables that nobody owns anymore, and its settings now live in ConfigMap `catalog-config`.

- Before changing anything, write the names of all environment variables currently defined for container `app` of `catalog`, one per line, to `~/ckad/example-fixed-drill/task-07/env-before.txt`.
- In container `app` only, remove every variable whose name starts with `LEGACY_`.
- In container `app`, `LOG_LEVEL` is `info`.
- In container `app`, `CATALOG_PAGE_SIZE` takes its value from key `page-size` of ConfigMap `catalog-config`.
- Container `app` also receives `CURRENCY` and `REGION`, taken from keys `currency` and `region` of that ConfigMap.
- No other key of the ConfigMap reaches container `app`.
- Container `indexer` keeps its current environment.
- Ensure the rollout completes.

## task-08
Difficulty: Hard · Target: 8 min · Namespace: hazel

A security review found a database password stored in plain text in Deployment `payments-api` in namespace `hazel`.

- The password is no longer stored in `payments-api`.
- In container `api`, `DB_PASSWORD` takes its value from key `password` of Secret `payments-db`, and `DB_USER` takes its value from key `username` of the same Secret.
- Every key of Secret `payments-gateway` is available in container `api` as an environment variable of the same name, including keys added to that Secret later, without another change to the Deployment.
- `DB_HOST` keeps its value.
- Ensure the rollout completes.

## task-09
Difficulty: Hard · Target: 10 min · Namespace: rowan

The image processing team is reworking how the containers of Deployment `image-processor` in namespace `rowan` start.

- Container `web` starts through the image's own entrypoint and is passed the arguments `nginx -g "daemon off; worker_processes 2;"`.
- Container `resizer` runs the shell loop `while true; do echo resized >> /scratch/out.log; sleep 5; done` and keeps running.
- Directory `/scratch` in `resizer` is scratch space that only `resizer` mounts and that is erased when the Pod is replaced.
- A new container `prefetch` with image `nginx:1.27-alpine` runs `sleep 3600` without running the image's entrypoint.
- Ensure the rollout completes.

## task-10
Difficulty: Hard · Target: 8 min · Namespace: alder

A colleague handed over a Deployment manifest for namespace `alder`, and the cluster refuses it.

- Correct `~/ckad/example-fixed-drill/task-10/backend.yaml` in place so that the cluster accepts it.
- Create Deployment `backend` from the corrected file in namespace `alder`.
- Keep everything the author intended: 3 replicas, Pods labelled `app=backend` and `tier=api`, and container `api` with its image, port and memory limit.
- Ensure the rollout completes.

## task-11
Difficulty: Nightmare · Target: 12 min · Namespace: poplar

Users get errors from Deployment `frontend` in namespace `poplar`, and no `frontend` Pod is ready. The web server serves HTTP on port 80, and `/` is its status page. Deployment `frontend-assets` is served through a CDN and is not part of this ticket.

- Container `web` is ready only while GET `/` on port 80 succeeds, checked every 5 seconds, and it is marked not ready after 3 consecutive failures.
- Container `web` is restarted when port 80 stops accepting TCP connections, checked every 10 seconds, starting 15 seconds after the container starts.
- Container `web` may take up to 60 seconds to start: until GET `/` on port 80 succeeds, checked every 5 seconds, no other health check runs.
- Container `cache-warmer` is restarted whenever the file `/tmp/warm` does not exist.
- Ensure every `frontend` Pod becomes ready and the rollout completes.

## task-12
Difficulty: Nightmare · Target: 12 min · Namespace: linden

The `checkout` Pods in namespace `linden` never start. The web content lives in ConfigMap `checkout-html`. The draft in ConfigMap `checkout-html-draft` is still in review by the content team.

- Container `web` serves the content of ConfigMap `checkout-html` from `/usr/share/nginx/html`, mounted read-only.
- The certificate in key `tls.crt` of Secret `checkout-tls` is available to `web` as `/etc/checkout/tls/tls.crt`, mounted read-only.
- The private key of that Secret is not available in the container.
- Container `web` has a writable directory `/var/cache/checkout` that is erased when the Pod is replaced.
- Ensure every `checkout` Pod starts and the rollout completes.

## task-13
Difficulty: Nightmare · Target: 12 min · Namespace: spruce

Deployment `image-processor` in namespace `spruce` must keep its output on durable storage and meet the cluster's hardening rules. Thumbnails are produced by `image-processor-preview`, owned by another team.

- `image-processor` keeps its output under `/data` on the existing claim `image-store` instead of its current scratch volume, which is removed.
- The claim attaches to one node at a time, so an update never runs old and new Pods at the same time.
- Every container of the Pod runs as user ID 1000, and the Pod refuses to start any container as root.
- In container `processor`, processes cannot gain more privileges than their parent, and all Linux capabilities are dropped.
- Container `processor` requests 50m CPU and 32Mi memory and has no limits.
- Ensure the rollout completes.

## task-14
Difficulty: Nightmare · Target: 12 min · Namespace: juniper

The web team is bringing Deployment `frontend` in namespace `juniper` in line with a new labelling standard. The networking team will add a Service next week. Deployment `frontend-legacy` must not change.

- Every `frontend` Pod carries the labels `app=frontend`, `tier=edge` and `team=web`, and the annotation `release=r42`.
- Deployment `frontend` selects its Pods by `app=frontend` and `tier=edge` together and is still named `frontend`.
- The Deployment object itself carries the label `tier=edge`.
- When you are done, no Pod of the previous selection remains and 3 replicas are available.
- Ensure the rollout completes.
