# Answer key — CKAD Final (examiner only)

Levers, seeded defects, reference path and graded invariants per task.
Verifiers are the authority; this file only explains provenance.

## task-01
levers: all three containers are ordinary ones; the clerk never exits, so the Job cannot complete.
path: delete the Job; load-round then rate-clerk (restartPolicy Always, startup check on /desk/clerk.ready) as init containers, tally as the only container; recreate. A further init step that waits for the ready file also passes.
checks: Job complete with no failed Pod; step order and helper kind; names, images, commands and data unchanged; exact result line.


## task-02
levers: ConfigMap tide-stations seeded; nothing else.
path: Indexed Job (completions 6, parallelism 3, backoffLimit 4, activeDeadlineSeconds 300, restartPolicy Never, podFailurePolicy FailJob on exit 42 + Ignore DisruptionTarget) reading line $JOB_COMPLETION_INDEX+1 of the mounted list; CronJob "40 6,18 * * 1-6" timeZone Europe/Lisbon, Replace, startingDeadlineSeconds 600, history 2/4; kubectl create job tide-digest-backfill --from=cronjob/tide-digest.
checks: index mode/counts; all indexes succeeded; each index's log line; failure settings; CronJob fields (common spellings of the schedule accepted); backfill succeeded and runs the CronJob's image/command.

## task-03
levers: both writers mount the claim root, so latest.txt collides; noticeboard has the whole claim writable and its scratch is a directory on the claim.
path: subPath timing / marshal on the writers; noticeboard mounts both subPaths read-only (or the whole claim read-only at /feeds); /scratch from an emptyDir with sizeLimit 32Mi.
checks: claim kept and bound; Deployment kept and available; season.csv intact; each writer's file in its directory; both feeds readable and on read-only mounts; scratch emptyDir limit; commands and archivist unchanged.


## task-04
levers: seed hook writes a Go service, a single-stage golang Dockerfile, .env, samples/, notes/ and no .dockerignore; setup needs docker (BuildKit).
path: .dockerignore (.env, samples, notes); multi-stage build with CGO_ENABLED=0 and -X main.version=$VERSION into scratch (any small base is fine), labels, USER 10001; build with --build-arg VERSION=2.4.0; docker save -o fernhouse-labels.tar.
checks: size/user/labels; a container answers on 8080; exported filesystem carries no source, secret, data or toolchain; stages and ARG VERSION; a probe build of the context shows what .dockerignore lets through; archive names the image. Teardown removes only the tag fernhouse/labels:2.4.0.

## task-05
levers: seed builds history rev1 spring, rev2 summer (signed off), rev3 autumn draft (rolled out), rev4 draft with readiness path /ready, then pauses the Deployment. Releases differ in TARIFF_TABLE and ROUNDING.
path: read ConfigMap tariff-signoff; rollout history --revision=N to find the matching release; rollout resume (a paused Deployment cannot be rolled back); rollout undo --to-revision=2 (the previous revision, 3, is wrong); set progressDeadlineSeconds 45. Restoring the old template by hand, exactly, is equally valid.
checks: not recreated; 5 replicas, not paused, complete; live pod-template-hash equals the one recorded for the signed-off release; the progress deadline; ConfigMap unchanged; all Pods serve 2026-summer.

## task-06
levers: kiosk-blue and Service kiosk live; Pod kiosk-watch requests the ClusterIP twice a second and logs MISS for any failure.
path: create kiosk-green and Service kiosk-preview; wait for the rollout; save the preview body; patch only the Service selector to track=green; write the reverse patch to rollback.sh.
checks: green shape and readiness; preview and live endpoints equal the green Pods; Service not replaced; blue untouched; watcher original, saw 3.7 then 4.0 with no MISS; rollback.sh is one command naming service kiosk and blue (its text is checked, it is not executed).

## task-07
levers: seed hook installs chart release beryl-web rev1 with --set pinned=keep-me (chart default pinned=""), image busybox:1.35, 1 replica.
path: helm upgrade --reuse-values --set image.tag=1.36 --set replicaCount=3; rollout; save helm history.
checks: not recreated; rollout complete; replicas 3; image busybox:1.36; PINNED env value:keep-me; helm status deployed; latest deployed revision >=2; history.txt line 2 deployed.

## task-08
levers: prod agate-api (2, prod-1) and Service live from seed manifest; seed hook writes kustomize tree (base = prod deployment; prod overlay no-op patch; canary overlay nameSuffix -canary, replicas 1, RELEASE=canary-1).
path: kubectl apply -k overlays/canary; rollout agate-api-canary; kubectl kustomize overlays/canary > canary-rendered.yaml.
checks: prod untouched; canary exists 1 replica env value:canary-1; prod env value:prod-1; both rollouts complete; svc ready endpoints == all agate-api pod IPs (prod+canary); saved render contains agate-api-canary + canary-1 and matches a fresh kustomize render.

## task-09
levers: readiness path /ready (404), liveness port 8008 (refused), no start-up check; nginx listens after 12s on 8088.
path: patch the three checks to /tour/ping on port tour; start-up period 3, threshold >= 30.
checks: not recreated; path and port per check; start-up period and allowance; readiness 4/2; liveness 15/4; rollout; no restarts.


## task-10
levers: two independent faults. reader allocates 40MB under a 24Mi limit (OOMKilled, 137); shipper is told STATUS_PORT=8080, already bound by gateway (bind: Address already in use), while the Service expects 9090.
path: kubectl get pod -o jsonpath lastState; logs -c shipper --previous; get events --field-selector type=Warning,involvedObject.name=<pod>; raise the reader limit (96Mi) and set STATUS_PORT=9090 on the Deployment.
checks: not recreated; names/images/commands unchanged; table size; limit <= 128Mi; three containers steady with 0 restarts; both Service ports; the three evidence files.

## task-11
levers: amber-web + Service live; starter files use extensions/v1beta1 Ingress and apps/v1beta2 Deployment (both unserved on v1.36/v1.31).
path: rewrite files as networking.k8s.io/v1 (pathType Prefix, backend.service) and apps/v1 (selector present); apply both; save top/describe/custom-columns/jsonpath-image artefacts.
checks: amber-web not recreated; files migrated (greps); live ingress host/path/backend; amber-batch exists + rollout complete; artefacts: top.txt pod names, describe.txt deployment, custom-columns headers NAME/READY/RESTARTS, image.txt == busybox:1.36. Metrics need: top requires metrics-server (setup prerequisite).

## task-12
levers: Deployment env refs point at wrong keys (CM key greet, Secret key api_token) so pods fail CreateContainerConfigError; CM ivory-text is immutable (data greeting=hello ivory), Secret key token=ivory-token-9 (seed stringData).
path: JSON-patch the two env keys to greeting/token; rollout; fetch service via run pod to curl.txt (page joins mounted greeting file + $API_TOKEN).
checks: not recreated; env sources configmap:ivory-text/greeting and secret:ivory-secret/token; CM immutable + greeting unchanged; decoded secret unchanged; mounted items path greeting.txt; rollout complete; curl.txt == "hello ivory ivory-token-9".

## task-13
levers: SA slate-reader (automount false) and two ConfigMaps seeded; no rules.
path: Role with list/watch (all CMs) + get with resourceNames [slate-config]; RoleBinding to SA.
checks: role/binding exist with right roleRef/subject; resourceNames scoped; impersonated can-i: get slate-config yes, list yes, watch yes; get slate-other no, create no, update slate-config no, delete no, get secrets no.

## task-14
levers: empty namespace; all sizing objects absent.
path: apply quota (1200m/1Gi/pods 6), LimitRange (200m/128Mi default, 100m/64Mi defaultRequest, 500m/256Mi max), Deployment flint-api 3 replicas no resources surge1/unavailable0, HPA min2 max4 target 60% (autoscaling/v2); rollout.
checks: quota/limitrange fields exact; replicas/strategy resolve 1/0; rollout complete under quota; live pod requests == LimitRange defaults (100m/64Mi); HPA fields + target 60 + eventually a numeric currentMetric. Arithmetic: peak is HPA-at-max (4) plus one surge pod = 5 pods x 100m = 500m <= 1200m; 5 x 64Mi = 320Mi <= 1Gi; pods 5 <= 6. The verifier accepts live replicas 2-4 because the HPA owns scale after creation.

## task-15
levers: Deployment created BEFORE seed hook labels the namespace restricted (enforce/audit/warn); its pod (privileged, root, port 80, nginx:1.27-alpine with no hardening) is refused by PSS.
path: mount emptyDir at /tmp and /var/cache/nginx with pod fsGroup 10001 (the unprivileged nginx cannot start on a bare read-only rootfs); JSON-patch container: image nginxinc/nginx-unprivileged:1.27-alpine, ports [8080], securityContext {allowPrivilegeEscalation false, runAsNonRoot true, runAsUser 10001, privileged false, capabilities drop ALL, seccompProfile RuntimeDefault, readOnlyRootFilesystem true}; rollout.
checks: ns labels still restricted x3; not recreated; every securityContext field; image; containerPort 8080; rollout complete (admitted).

## task-16
levers: seed hook installs CRD crystals.final.example.com (owner annotation final.example.com/owner=ckad-final) and instance pearl-seed-crystal (beryl, 9, round, river-quartz).
path: apply Crystal pearl-main (opal/7/oval/lake-topaz); merge-patch seed instance carats=3; save extracted carats to carats.txt.
checks: CRD owner annotation + kind; schema required sorted == carats gem; pearl-main fields; seed carats 3 with gem/cut/origin unchanged; every pre-existing CRD (snapshotted name=uid:generation by the seed hook before installing) unchanged; carats.txt == 7. Seed refuses a pre-existing crystals CRD and creates rather than applies; teardown deletes only with the owner annotation (foreign CRDs untouchable).

## task-17
levers: Service selector has typo app=ruby-wbe and targetPort 80 while containers serve named port http=8080; zero endpoints.
path: merge-patch Service selector {app=ruby-web,tier=web} and ports [{80, targetPort http}]; fetch body+headers via busybox run pods (wget and wget -S).
checks: deployment untouched; selector fields; targetPort http|8080; cluster port 80; ready endpoints == pod IPs; rollout complete; curl.txt == ruby-1; headers.txt starts HTTP/1.1 200.

## task-18
levers: four backends whose Service port names differ from the container port name; two self-signed pairs, only library-b covers both hosts.
path: kubectl create secret tls spinel-tls; one Ingress (or several) with TLS for both hosts: Exact /branch-status, Prefix /loans, Prefix / to catalogue, Prefix / on desk; backends by port.name.
checks: Secret type and certificate; TLS hosts; port names; path types; HTTPS requests through the controller (port-forward, certificate verified) including /branch-status/history falling to catalogue. /loansharks is deliberately not probed: controllers differ in how strictly they apply Prefix.

## task-19
levers: app+service live; seed hook creates Final-owned ns basalt-src plus src-allowed/src-denied there and local-allowed/local-denied in basalt (sleep pods); no policy yet.
path: apply NetworkPolicy basalt-guard (selector app=basalt-web; Ingress+Egress; ingress from same-ns podSelector client=allowed and ns+podSelector basalt-src/client=allowed on TCP 80; egress to kube-system DNS pods UDP+TCP 53); probe from each client pod with wget -T 5, saving body or the word blocked.
checks: policy exists; podSelector; policyTypes both; exactly two ingress peers (same-ns client=allowed with no namespaceSelector, basalt-src+client=allowed) on port 80; egress port 53; rollout complete; the verifier executes all four wget probes itself (allowed reach basalt-1, denied get nothing) and the saved artefacts agree (blocked files). Traffic denial needs a CNI that enforces NetworkPolicy; without one the denied probes succeed and those two checks fail (never weakened). Teardown deletes basalt-src only when its owner label is ckad-final.

## task-20
levers: the Service named by serviceName is missing; readiness needs all peers resolvable, so the headless Service must publish not-ready addresses; lockhouse-2 never becomes ready.
path: headless lockhouse-peers with publishNotReadyAddresses; ordinary Service lockhouse 80 -> 8080; auditor LEDGER_URL=http://lockhouse-2.lockhouse-peers:8080/ledger.
checks: headless; two members ready; each name answers; lockhouse endpoints and replies from 0 and 1 only; auditor address and reply; StatefulSet and roster unchanged.

