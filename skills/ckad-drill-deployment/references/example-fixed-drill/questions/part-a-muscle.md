# Part A — Muscle round

Recall each item from memory, one question at a time, with no notes and no documentation.

## Set A1

Target: 3 min

- **A1.1** Write the one command that creates Deployment `catalog` in namespace `birch` with image `nginx:1.27-alpine` and 3 replicas.
- **A1.2** Write the command that saves the manifest of Deployment `catalog` (namespace `birch`, image `nginx:1.27-alpine`, 3 replicas) to `catalog.yaml` without creating anything in the cluster.
- **A1.3** You create a Deployment with two images, `nginx:1.27-alpine` and `busybox:1.36`, in one create command. What are the container names and the labels? What happens if you also append `-- sleep 3600`?
- **A1.4** Pods of a new Deployment must carry label `tier=web` from the first rollout. Can the create command do it alone? What is the quickest exam route, and what does labelling the Deployment object achieve?
- **A1.5** You create Deployment `sleeper` with image `busybox:1.36` and append `-- sleep 3600` to the create command. Does `sleep 3600` land in the container's `command` or in its `args`?

## Set A2

Target: 3 min

- **A2.1** Write the command that scales Deployment `image-processor` in namespace `cedar` to 5 replicas, but only if it currently has exactly 2.
- **A2.2** Deployment `frontend` wants 3 replicas. You scale its current ReplicaSet to 6 directly. What happens next, and why?
- **A2.3** Which metadata field records the ReplicaSet that owns a Pod and the Deployment that owns a ReplicaSet? Which keys identify the owner?
- **A2.4** Print the desired and available replicas of Deployment `frontend` in namespace `maple` as one `desired/available` value, for example `3/3`, using JSONPath.
- **A2.5** You scaled `frontend` to 6 replicas imperatively, then a teammate re-applies its manifest that says 3. How many replicas result, and how do you avoid the clash?

## Set A3

Target: 3 min

- **A3.1** In namespace `staging`, Deployment `checkout` has container `web` and a sidecar. Write the command that sets `web` to `nginx:1.26-alpine` and leaves the sidecar untouched.
- **A3.2** Print all container names of Deployment `checkout` in namespace `staging` on one line with JSONPath.
- **A3.3** Print `name=image` for every container of Deployment `checkout` in namespace `staging`, one container per line, with JSONPath.
- **A3.4** Which image pull policy does a container get by default for image `nginx:1.27-alpine`, for `nginx`, and for `nginx:latest`?
- **A3.5** A tag typo is rolled out to a 4-replica Deployment with the default strategy. What do the new Pods show, what happens to the old Pods, and does Kubernetes roll back by itself?

## Set A4

Target: 3 min

- **A4.1** In namespace `backend`, list the revisions of Deployment `payments-api`, then show the full Pod template stored in revision 3. Give both commands.
- **A4.2** Write the command that rolls Deployment `payments-api` in namespace `backend` back to revision 2, not just to the previous revision.
- **A4.3** `payments-api` is at revision 4 and you roll back to revision 2. Which revision number does the restored template get, and is revision 2 still listed?
- **A4.4** `payments-api` in namespace `backend` needs three Pod-template changes released as one revision. Give the command sequence, ending with a wait that gives up after 2 minutes.
- **A4.5** Does scaling a Deployment create a new revision? Does adding an annotation to its Pod template? Explain both answers.

## Set A5

Target: 3 min

- **A5.1** Where in a Deployment do max surge and max unavailable live, and which strategy type must be in effect for them to apply?
- **A5.2** A Deployment has 10 replicas with max surge 25% and max unavailable 25%. What is the maximum number of Pods during an update and the minimum number available?
- **A5.3** What happens when you set both max surge and max unavailable to 0 on a Deployment?
- **A5.4** Print the strategy type, max surge and max unavailable of Deployment `frontend` in namespace `maple` on one line, space separated, with JSONPath.
- **A5.5** How do Recreate and RollingUpdate differ? What happens if you switch the type to Recreate while the `rollingUpdate` block is still present?

## Set A6

Target: 3 min

- **A6.1** In namespace `aspen`, list the environment variables of every container of Deployment `catalog`, then remove `LEGACY_CACHE` from container `app` only. Give both commands.
- **A6.2** `kubectl set env deploy/x --from=secret/db-creds` runs against a Secret with keys `username` and `db-password`. What is written into the Deployment, under which names, and is it `env` or `envFrom`?
- **A6.3** What is the difference between `env[].valueFrom.secretKeyRef` and `envFrom[].secretRef`: which keys come in, how are names chosen, and what happens when the Secret gains a key later?
- **A6.4** In namespace `aspen`, import only keys `currency` and `region` of ConfigMap `catalog-config` into Deployment `catalog`. Write the command and the resulting variable names.
- **A6.5** Print every environment variable of container `app` in Deployment `catalog` (namespace `aspen`) that comes from a Secret, as `NAME secretName`, one per line, with JSONPath.

## Set A7

Target: 3 min

- **A7.1** In namespace `cedar`, set requests of CPU 100m and memory 64Mi on container `api` of Deployment `core-api`, leaving limits untouched. Write the command.
- **A7.2** A container sets only limits (CPU 250m, memory 256Mi) and no requests. What requests do its Pods get?
- **A7.3** Give the full field path in a Deployment manifest where CPU and memory requests and limits are placed.
- **A7.4** How do `command` and `args` relate to an image's ENTRYPOINT and CMD? What runs when only `args` is set?
- **A7.5** Compare `command: ["sh","-c","echo start; sleep 3600"]` with `command: ["echo start; sleep 3600"]`. What happens in each case?

## Set A8

Target: 3 min

- **A8.1** You label Deployment `frontend` with `tier=edge`. Do its Pods get the label, and does a rollout start? What changes if the label goes into the Pod template instead?
- **A8.2** What happens when you change the selector of an existing `apps/v1` Deployment, and how do you get the new selector in place?
- **A8.3** How do readiness, liveness and startup probe failures differ in their effect on the container and the Pod?
- **A8.4** A Deployment's Pod template sets restart policy `OnFailure`. What happens when you create it?
- **A8.5** Which of `runAsUser`, `runAsNonRoot`, `allowPrivilegeEscalation` and `capabilities` can be set at Pod level, and which only per container?

## Set A9

Target: 3 min

- **A9.1** Where does the CHANGE-CAUSE column of rollout history come from, and how do you set it today without the deprecated record flag?
- **A9.2** You annotate Deployment `frontend` with `owner=team-edge`. Does a rollout start? What if the annotation is added to the Pod template instead?
- **A9.3** When is editing a live object faster than patching it, and when is applying a file the better choice?
- **A9.4** Print the current revision number of Deployment `checkout` in namespace `staging` with JSONPath.
- **A9.5** What is the difference between a rollout restart and deleting all Pods of a Deployment, regarding revisions, strategy and availability?
