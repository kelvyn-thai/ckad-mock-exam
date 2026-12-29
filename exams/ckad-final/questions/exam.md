# CKAD Final — Nightmare

20 tasks · 120 minutes · 100 points (5 points per task, pass mark 66). Every task owns its namespace; work only there unless the task names another one.
Your files go in `~/ckad/ckad-final/<id>/` (created by setup). Show one task with `./show.sh <id>`.

## task-01
Difficulty: Nightmare · Target: 5 min · Namespace: onyx

A dairy co-operative totals each evening's milk round with Job `milk-tally` in namespace `onyx`. Last night's run never finished. All its containers start at once, so the tally can give up before its inputs are there, and the rate clerk, a helper that prices the litres on request, never exits by itself. The Job's manifest is in `~/ckad/ckad-final/task-01/tally-job.yaml`.

Get a successful run of `milk-tally`:

- `load-round` finishes before anything else in the Pod begins.
- `rate-clerk` is running beside `tally`, and `tally` starts only once the clerk is ready, which the clerk signals by creating `/desk/clerk.ready`.
- When `tally` has finished, the clerk is stopped by Kubernetes and the Job completes without a failed Pod.
- Names, images and commands of the three containers, and the delivery data, stay as they are.


## task-02

Difficulty: Nightmare · Target: 6 min · Namespace: mica

Namespace `mica` holds ConfigMap `tide-stations`, whose key `stations` lists six tide gauges, one per line. The harbour office wants last night's readings processed one gauge per shard, and a digest published on a timetable.

- Create Job `tide-crunch` (image `busybox:1.36`) covering shards 0 to 5, each shard with its own completion index, three at a time. Shard N handles line N+1 of the list and prints exactly `shard N station <name>`.
- A worker that exits with status 42 has found corrupt input: the whole Job fails at once, with no further attempt.
- A Pod lost to a node disruption does not count against the failure budget.
- Otherwise the Job tolerates 4 failed Pods and gives up at the next failure, or once it has been running for 5 minutes. A failed worker is replaced by a new Pod, never restarted in place.
- Create CronJob `tide-digest` (image `busybox:1.36`) printing `tide digest ready` at 06:40 and 18:40 Lisbon time, Monday to Saturday, whatever time zone the cluster uses.
- A digest still running when the next one is due is replaced by the new one. A run that could not start on time may still start up to 10 minutes late. The last 2 successful and 4 failed runs are kept.
- Run the digest once now as Job `tide-digest-backfill`, built from the CronJob.
- Both Jobs finish successfully.

## task-03
Difficulty: Nightmare · Target: 5 min · Namespace: jasper

A sailing club's race office runs Deployment `race-desk` in namespace `jasper` on the claim `race-data`. The `timing` and `marshal` containers each write their own `/data/latest.txt`, but they keep overwriting each other, and the `noticeboard` never shows both.

Repair the Deployment without recreating it or the claim:

- `timing` keeps its `/data` files in directory `timing` of the claim, and `marshal` keeps its own in directory `marshal`.
- `noticeboard` reads the two feeds at `/feeds/timing` and `/feeds/marshal` and is unable to change them.
- `noticeboard` gets its `/scratch` working space from temporary storage that is not on the claim and is limited to `32Mi`.
- Everything already on the claim survives, the `archivist` container and all container commands stay as they are, and the Deployment becomes available.


## task-04

Difficulty: Nightmare · Target: 6 min · Namespace: peridot

The plant nursery's label service in `~/ckad/ckad-final/task-04/app` builds into an oversized image that runs as root and takes in everything in the folder. Rework the build in that folder (keep the file name `Dockerfile`) with the host's container engine; no registry is involved.

- Image `fernhouse/labels:2.4.0` exists locally. It is built in stages and ships only what the service needs to run: smaller than 30 MB, with no source code, data, secrets or compiler.
- It runs as numeric user 10001 and listens on port 8080, where `GET /` answers `fernhouse-labels 2.4.0`. The version is supplied at build time through the build argument `VERSION`.
- It carries the labels `org.opencontainers.image.title=fernhouse-labels` and `org.opencontainers.image.version=2.4.0`.
- The environment file, the sample orders and the local notes are never sent to the builder; the source still is.
- Export the image to the archive `~/ckad/ckad-final/task-04/fernhouse-labels.tar`.

## task-05
Difficulty: Nightmare · Target: 6 min · Namespace: citrine

Deployment `tariff-api` (5 replicas) in namespace `citrine` serves parking tariffs behind Service `tariff-api`. Its latest release never finished and was left on hold, and the release still answering requests was never signed off either. ConfigMap `tariff-signoff` names the tariff table that finance approved.

- Every Pod runs the earlier release that carried the approved table, exactly as it was released then; a new release that only changes the table does not count.
- The Deployment is no longer on hold and all 5 replicas are available.
- From now on, a release that stops making progress is reported as failed after 45 seconds.
- Deployment `tariff-api` is not recreated, and ConfigMap `tariff-signoff` stays unchanged.

## task-06

Difficulty: Nightmare · Target: 5 min · Namespace: jade

Museum kiosks call Service `kiosk` in namespace `jade`, backed by Deployment `kiosk-blue` (version 3.7, 3 replicas). Version 4.0 must go live blue/green.

- Create Deployment `kiosk-green` with 3 replicas and the same image, command, port and health check, labelled `app=kiosk` and `track=green`, serving version 4.0 through `KIOSK_VERSION`.
- Create Service `kiosk-preview` on port 80 reaching only the new version, and save its response to `~/ckad/ckad-final/task-06/preview.txt`.
- Once the new version is fully ready, move Service `kiosk` to it. Pod `kiosk-watch` calls the live Service all the time: not a single request may fail. Leave that Pod running.
- Keep `kiosk-blue` unchanged and ready as the fallback.
- Write `~/ckad/ckad-final/task-06/rollback.sh` holding a single command that sends live traffic back to it. Do not run it.

## task-07
Difficulty: Nightmare · Target: 6 min · Namespace: beryl

Namespace `beryl` runs Release `beryl-web` from the chart in `~/ckad/ckad-final/task-07/chart`. The release was installed with a pinned value `keep-me` that must survive every upgrade, and it currently runs one replica of `busybox:1.35`.

- Upgrade the release so the workload runs image `busybox:1.36` with 3 replicas.
- The pinned value in the Pods is still `keep-me` after the upgrade.
- The release ends deployed, not pending or failed.
- Save the release history to `~/ckad/ckad-final/task-07/history.txt`.
- Ensure the rollout completes.

## task-08
Difficulty: Nightmare · Target: 6 min · Namespace: agate

Namespace `agate` serves Deployment `agate-api` (2 replicas, release `prod-1`) behind Service `agate-api`. A Kustomize tree in `~/ckad/ckad-final/task-08/kustomize` holds a base and two overlays. The canary overlay is written but has never been applied.

- Apply the canary overlay so Deployment `agate-api-canary` runs 1 replica serving release `canary-1` beside prod.
- Prod continues to serve release `prod-1` with 2 replicas and is not modified or recreated.
- Service `agate-api` reaches the Pods of both Deployments.
- Save the rendered canary overlay output to `~/ckad/ckad-final/task-08/canary-rendered.yaml`.
- Ensure both rollouts complete.

## task-09
Difficulty: Nightmare · Target: 6 min · Namespace: zircon

Visitors at a museum get no narration: the three Pods of Deployment `audio-guide` in namespace `zircon` never stay in service. The player indexes its tracks before it listens, then answers `GET /tour/ping` on its port named `tour` (8088). Every health check must use that request.

Make the Deployment behave as follows, without recreating it:

- While the player is starting it is checked every 3 seconds, and a start lasting up to 90 seconds must not get it restarted or judged by the other checks.
- Once started, a Pod stops receiving traffic after 2 failed checks in a row, checked every 4 seconds.
- A player that stops answering is restarted after 4 failed checks in a row, checked every 15 seconds.
- All three Pods end up ready with no restarts.


## task-10

Difficulty: Nightmare · Target: 7 min · Namespace: galena

Deployment `frost-relay` in namespace `galena` runs three containers that publish frost warnings for a growers' co-op. Service `frost-relay` is meant to serve the readings on port 80 and the shipper's status on port 9090. The Service is correct; the workload is not.

Collect this evidence before you repair anything, in `~/ckad/ckad-final/task-10/`:

- `termination.txt`: one line with the name of the container the kernel killed, the recorded reason and the exit code, separated by spaces.
- `previous.log`: the log of the previous run of the other failing container.
- `events.txt`: the warning events of the failing Pod.

Then repair it:

- Port 80 serves the readings and port 9090 answers `shipper ok`; all three containers run without restarting.
- Repair the Deployment itself without recreating it. Container names, images and commands stay, the calibration table keeps its size, and `reader` keeps a memory limit of at most `128Mi`.

## task-11
Difficulty: Nightmare · Target: 6 min · Namespace: amber

Namespace `amber` runs Deployment `amber-web` behind Service `amber-web`. The starter files in `~/ckad/ckad-final/task-11/starter` use API versions this cluster no longer serves, so neither object exists.

- Migrate both starter files to API versions the cluster serves, preserving every name and value, then apply them.
- Ingress `amber-ing` serves host `amber.final.test`, path `/` with path type `Prefix`, to Service `amber-web` port 80.
- Deployment `amber-batch` runs 1 replica.
- Deployment `amber-web` is not recreated.
- Save the namespace's Pod CPU and memory usage list to `~/ckad/ckad-final/task-11/top.txt`.
- Save the description of Deployment `amber-web` to `~/ckad/ckad-final/task-11/describe.txt`.
- Save a custom-columns Pod list with columns `NAME`, `READY` and `RESTARTS` to `~/ckad/ckad-final/task-11/custom-columns.txt`.
- Save the extracted image of the first container of `amber-web`, and nothing else, to `~/ckad/ckad-final/task-11/image.txt`.
- Ensure the `amber-batch` rollout completes.

## task-12
Difficulty: Nightmare · Target: 5 min · Namespace: ivory

Deployment `ivory-web` in namespace `ivory` never starts. ConfigMap `ivory-text` holds key `greeting` and cannot be modified after creation; Secret `ivory-secret` holds its token.

- The `GREETING` environment variable reads key `greeting` of ConfigMap `ivory-text`.
- The `API_TOKEN` environment variable reads key `token` of Secret `ivory-secret`.
- The mounted file `/etc/ivory/greeting.txt` carries key `greeting` of ConfigMap `ivory-text`.
- ConfigMap `ivory-text` and Secret `ivory-secret` keep their exact contents.
- From inside the cluster, request Service `ivory-web` and save the response body to `~/ckad/ckad-final/task-12/curl.txt`.
- Deployment `ivory-web` is not recreated.
- Ensure the rollout completes.

## task-13
Difficulty: Nightmare · Target: 7 min · Namespace: slate

Namespace `slate` holds ServiceAccount `slate-reader` and ConfigMaps `slate-config` and `slate-other`. The account has no permissions yet, and it must never gain write access.

- Create Role `slate-config-role` allowing `list` and `watch` on all ConfigMaps, and `get` on the single ConfigMap named `slate-config` only.
- Create RoleBinding `slate-config-binding` granting that Role to ServiceAccount `slate-reader`.
- The account can do nothing else in the namespace: no other ConfigMap, no creating, updating or deleting, and no Secrets.

## task-14
Difficulty: Nightmare · Target: 6 min · Namespace: flint

Namespace `flint` has a fixed compute budget. You are sizing a new API so its rollouts always fit.

- Create ResourceQuota `flint-quota` capping total CPU requests at `1200m`, total memory requests at `1Gi`, and Pods at `6`.
- Create LimitRange `flint-limits` for containers: default limit 200m CPU and 128Mi memory; default request 100m CPU and 64Mi memory; maximum 500m CPU and 256Mi memory.
- Create Deployment `flint-api` with 3 replicas of `busybox:1.36` running `sleep 3600`, declaring no resources of its own so the defaults apply.
- Its rollout creates at most 1 extra Pod and never makes a Pod unavailable.
- Create HorizontalPodAutoscaler `flint-api` targeting Deployment `flint-api`, scaling between 2 and 4 replicas at 60 percent average CPU utilization.
- Ensure the rollout completes under the quota, and the autoscaler reports a live CPU metric.

## task-15
Difficulty: Nightmare · Target: 6 min · Namespace: marble

Namespace `marble` enforces Pod Security Standards at the `restricted` level for enforce, audit and warn. Deployment `marble-web` was written for a permissive namespace, so the API server refuses its Pods. The labels must stay exactly as they are.

- Rewrite the `web` container to image `nginxinc/nginx-unprivileged:1.27-alpine` listening on port 8080.
- The container runs as user 10001 and never as root, may not escalate privileges, is not privileged, drops every capability, uses the runtime default seccomp profile, and has a read-only root filesystem.
- Deployment `marble-web` is not recreated.
- Ensure the rollout completes.

## task-16
Difficulty: Nightmare · Target: 5 min · Namespace: pearl

Setup installed the custom resource definition `crystals.final.example.com` (kind `Crystal`) in this cluster; its spec requires `gem` and `carats`. Namespace `pearl` already holds Crystal `pearl-seed-crystal`.

- Create Crystal `pearl-main` with gem `opal`, 7 carats, cut `oval`, and origin `lake-topaz`.
- Update `pearl-seed-crystal` to 3 carats, leaving its other fields unchanged.
- Save the extracted carat count of `pearl-main`, and nothing else, to `~/ckad/ckad-final/task-16/carats.txt`.
- No other custom resource definition is modified.

## task-17
Difficulty: Nightmare · Target: 6 min · Namespace: ruby

Deployment `ruby-web` in namespace `ruby` is healthy, but Service `ruby-web` has never answered a request.

- Fix Service `ruby-web` only: it selects Pods labelled `app=ruby-web` and `tier=web`, keeps cluster port 80, and reaches the web server the Pods actually serve.
- Deployment `ruby-web` is completely unchanged.
- From inside the cluster, request the Service and save the response body to `~/ckad/ckad-final/task-17/curl.txt` and the response headers to `~/ckad/ckad-final/task-17/headers.txt`.
- Ensure the rollout completes.

## task-18

Difficulty: Nightmare · Target: 6 min · Namespace: spinel

A county library is putting its applications behind one front door. Namespace `spinel` runs Services `catalogue`, `loans`, `status` and `desk`. `~/ckad/ckad-final/task-18/certs` holds two certificate and key pairs; only one is valid for both host names below.

- Create the TLS Secret `spinel-tls` from the right pair.
- Publish the applications with Ingress through the cluster's default ingress class, serving both hosts over TLS with that Secret.
- On `books.spinel.test`, `/loans` and everything below it goes to `loans`.
- On the same host, exactly `/branch-status` goes to `status`.
- Every other path on that host, including paths below `/branch-status`, goes to `catalogue`.
- Everything on `desk.spinel.test` goes to `desk`.
- Each backend refers to its Service port by name.
- The Deployments and Services stay unchanged.

## task-19
Difficulty: Nightmare · Target: 7 min · Namespace: basalt

Namespace `basalt` runs Deployment `basalt-web` behind Service `basalt-web`. Four client Pods already exist: `local-allowed` and `local-denied` in `basalt`, and `src-allowed` and `src-denied` in namespace `basalt-src`, labelled `client=allowed` or `client=other` accordingly.

- Create NetworkPolicy `basalt-guard` for the `basalt-web` Pods denying all ingress and egress by default.
- Ingress is allowed only on TCP port 80, only from Pods labelled `client=allowed` in `basalt` itself, and from Pods labelled `client=allowed` in namespace `basalt-src`.
- Egress is allowed only for DNS (port 53) to the DNS Pods in `kube-system`.
- From each of the four client Pods, request `basalt-web.basalt.svc.cluster.local` on port 80: save the response body for the two allowed clients to `local-allowed.txt` and `src-allowed.txt` in `~/ckad/ckad-final/task-19/`, and save exactly the word `blocked` for the two denied clients to `local-denied.txt` and `src-denied.txt`.
- Ensure the rollout completes.

## task-20
Difficulty: Nightmare · Target: 5 min · Namespace: obsidian

A canal company runs one record keeper per lockhouse as StatefulSet `lockhouse` in namespace `obsidian`. The keepers cannot form their group: each counts itself ready only when it can reach all three members by name. `lockhouse-2` is closed for dredging and stays not ready, yet the others and the auditor must still be able to reach it.

- Give every member its own stable DNS name under the group name the StatefulSet already expects, on port 8080, whether or not the member is ready.
- Offer visitors one Service named `lockhouse` on port 80 that sends requests to ready members only.
- Deployment `auditor` must read `/ledger` from `lockhouse-2` and from no other member; it takes the address from its `LEDGER_URL` setting.
- Leave the StatefulSet and ConfigMap `lockhouse-roster` unchanged.

