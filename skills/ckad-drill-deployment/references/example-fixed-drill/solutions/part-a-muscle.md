# Part A — Muscle round solutions

Scoring per question: Answer earns 2, Partial earns 1, anything else earns 0. For command questions the Answer is the fastest correct command; a correct but slower route (edit, patch, full manifest, extra inspection) earns the Partial. Accept lists equivalent forms that also earn 2. Facts marked "(verify on a live cluster)" come from Kubernetes docs and source and were not exercised offline.

## Set A1 — Create and generate

- **A1.1** · Kind: command
  - Answer: `kubectl -n birch create deployment catalog --image=nginx:1.27-alpine --replicas=3`
  - Accept: `deploy` for `deployment`; `-n birch` anywhere on the line; `-r 3` or `--replicas 3`.
  - Partial: Two commands (create, then `kubectl -n birch scale deploy catalog --replicas=3`), or a hand-written or generated manifest created from a file.
  - Why: `create deployment` takes the image and the replica count as flags, so one command is enough.
- **A1.2** · Kind: command
  - Answer: `kubectl -n birch create deployment catalog --image=nginx:1.27-alpine --replicas=3 --dry-run=client -o yaml > catalog.yaml`
  - Accept: `-o yaml` before `--dry-run=client`; `--dry-run=server` (nothing is persisted either).
  - Partial: Bare `--dry-run` (deprecated: kubectl warns and treats it as `client`), or the right flags with the redirect missing so the YAML only prints.
  - Why: The generator output is a valid starting manifest and already carries `namespace: birch` (checked with client v1.35.3).
- **A1.3** · Kind: what-if
  - Answer: Containers `nginx` and `busybox` (image name without the tag). Label `app=<deployment name>` on the Deployment, in `selector.matchLabels` and on the Pod template. With two images a trailing `-- sleep 3600` is rejected (`cannot specify multiple --image options and command`).
  - Accept: Any wording that names both container names, the `app=<name>` label and the rejection.
  - Partial: Container names or labels right but the other missing, or the rejection missing.
  - Why: The generator names containers after the images and labels after the Deployment, and one `command` cannot belong to several containers.
- **A1.4** · Kind: imperative-declarative
  - Answer: No, `create deployment` has no flag for Pod labels. Generate the manifest with `--dry-run=client -o yaml > f.yaml`, add `tier: web` under `spec.template.metadata.labels`, then `kubectl create -f f.yaml`. `kubectl label deploy NAME tier=web` labels only the Deployment object, not its Pods.
  - Accept: `kubectl apply -f f.yaml` instead of `create -f`.
  - Partial: Create first, then patch the label into the Pod template (works, but the first rollout runs without the label and the patch forces a second rollout).
  - Why: Pod labels belong to the template; the selector `app=<name>` still matches because Pods may carry extra labels.
- **A1.5** · Kind: what-if
  - Answer: `command`: the container gets `command: ["sleep", "3600"]` and no `args`.
  - Accept: Any statement that both words become the container `command`.
  - Partial: `command: ["sleep"]` with `args: ["3600"]`.
  - Why: Everything after `--` becomes the container `command` list (checked with `--dry-run=client -o yaml`).

## Set A2 — Scale and ownership

- **A2.1** · Kind: command
  - Answer: `kubectl -n cedar scale deploy image-processor --current-replicas=2 --replicas=5`
  - Accept: `deployment/image-processor`; `-n cedar` anywhere on the line.
  - Partial: Check first with `kubectl -n cedar get deploy image-processor`, then scale without the precondition, or change `spec.replicas` with `patch` or `edit` after checking.
  - Why: `--current-replicas` is a precondition validated before scaling, so a mismatch fails and changes nothing.
- **A2.2** · Kind: what-if
  - Answer: The Deployment controller sets the ReplicaSet back to 3 and the extra Pods are terminated; the Deployment owns the replica count.
  - Accept: Any wording that the change is reverted to 3 because the Deployment controller reconciles.
  - Partial: Says the change is reverted or overwritten without naming the Deployment controller or `spec.replicas` as the owner of the count.
  - Why: A ReplicaSet owned by a Deployment is managed state, so the count must be changed on the Deployment.
- **A2.3** · Kind: field
  - Answer: `metadata.ownerReferences`; each entry has `kind`, `name`, `uid` and `controller: true`. A Pod points to its ReplicaSet and a ReplicaSet points to its Deployment.
  - Accept: `ownerReferences` with any subset of those keys.
  - Partial: Names the "Controlled By" line of `kubectl describe` only, or the `pod-template-hash` label or the selector (those match objects, they do not record ownership).
  - Why: Ownership is an explicit reference used for adoption and garbage collection; labels only select.
- **A2.4** · Kind: jsonpath
  - Answer: `kubectl -n maple get deploy frontend -o jsonpath='{.spec.replicas}/{.status.availableReplicas}'`
  - Accept: `{.spec.replicas}{"/"}{.status.availableReplicas}`; `deployment/frontend`.
  - Partial: `-o custom-columns=DESIRED:.spec.replicas,AVAILABLE:.status.availableReplicas` (two columns, not one value), or the READY column of `kubectl get deploy` (that counts ready Pods, not available ones).
  - Why: Text between `{}` blocks prints literally, and `availableReplicas` is omitted at zero, so the output is `3/` then.
- **A2.5** · Kind: imperative-declarative
  - Answer: 3 replicas: apply re-asserts every field the manifest declares. Avoid the clash by keeping the manifest as the source of truth (change `replicas` there) or by removing `replicas` from the manifest when something else manages the count.
  - Accept: Any wording that the manifest wins and names one of the two avoidance routes.
  - Partial: Says 3 replicas but offers no way to avoid the clash.
  - Why: Apply owns the fields in the file, so a manual scale lasts only until the next apply. If `replicas` was applied before, deleting it from the file resets the count to 1 on the next apply (verify on a live cluster).

## Set A3 — Images and pull policy

- **A3.1** · Kind: command
  - Answer: `kubectl -n staging set image deploy/checkout web=nginx:1.26-alpine`
  - Accept: `deployment/checkout`; `deploy checkout web=nginx:1.26-alpine`; `-n staging` anywhere on the line.
  - Partial: `kubectl edit` or `patch` that changes only the `web` image (correct, slower, and the container name must be known first).
  - Why: `set image` targets one container as `NAME=IMAGE`; `*=IMAGE` would change the sidecar too.
- **A3.2** · Kind: jsonpath
  - Answer: `kubectl -n staging get deploy checkout -o jsonpath='{.spec.template.spec.containers[*].name}'`
  - Accept: `-o custom-columns=NAMES:.spec.template.spec.containers[*].name` (comma-separated); a `{range ...}{.name}{" "}{end}` loop.
  - Partial: Reading the names from `get deploy -o yaml` or `describe`.
  - Why: `[*]` joins all matches with spaces, and container names live under `spec.template.spec.containers`.
- **A3.3** · Kind: jsonpath
  - Answer: `kubectl -n staging get deploy checkout -o jsonpath='{range .spec.template.spec.containers[*]}{.name}={.image}{"\n"}{end}'`
  - Accept: `{.name}{"="}{.image}{"\n"}` inside the same `range` loop.
  - Partial: The right `range`/`end` loop without `{"\n"}` (all pairs on one line), or `-o custom-columns=NAME:.spec.template.spec.containers[*].name,IMAGE:.spec.template.spec.containers[*].image` (columns, not pairs).
  - Why: `range` repeats its body per container, so each name stays paired with its image.
- **A3.4** · Kind: what-if
  - Answer: `nginx:1.27-alpine`: `IfNotPresent`. `nginx` without a tag: `Always`. `nginx:latest`: `Always`. (verify on a live cluster)
  - Accept: Any wording that gives the three values.
  - Partial: Two of the three, or the rule (`Always` for `latest` or no tag, otherwise `IfNotPresent`) without applying it to bare `nginx`.
  - Why: A missing tag means `latest`, and the default is written at creation, so `kubectl get deploy NAME -o jsonpath='{.spec.template.spec.containers[*].imagePullPolicy}'` shows it.
- **A3.5** · Kind: what-if
  - Answer: The new Pods show `ErrImagePull`, then `ImagePullBackOff`. The old Pods keep serving because only up to max unavailable of them are replaced. The rollout stalls, after `progressDeadlineSeconds` (default 600) the Deployment reports `Progressing=False` with reason `ProgressDeadlineExceeded`, and there is no automatic rollback.
  - Accept: Any wording that covers the Pod status, old Pods serving, the stalled rollout and no automatic rollback.
  - Partial: Right Pod status and old Pods still serving, but no stalled-rollout or no-rollback statement.
  - Why: Recovery is manual: `rollout undo` or a corrected `set image`.

## Set A4 — Rollout lifecycle

- **A4.1** · Kind: command
  - Answer: `kubectl -n backend rollout history deploy/payments-api` then `kubectl -n backend rollout history deploy/payments-api --revision=3`
  - Accept: `--revision 3`; `deployment/payments-api`.
  - Partial: Reading revision numbers and templates from the ReplicaSets (`kubectl -n backend get rs -o yaml`, annotation `deployment.kubernetes.io/revision`): correct, slower.
  - Why: `--revision` prints the stored Pod template of that revision (image, env, probes) so you can compare before an undo.
- **A4.2** · Kind: command
  - Answer: `kubectl -n backend rollout undo deploy/payments-api --to-revision=2`
  - Accept: `--to-revision 2`; `deployment/payments-api`.
  - Partial: Rebuilding revision 2's template by hand (read it with `rollout history --revision=2`, then `set image`, `patch` or `edit`): correct, slower.
  - Why: Plain `undo` goes back only one revision, and undo restores the Pod template and nothing else.
- **A4.3** · Kind: what-if
  - Answer: The restored template becomes revision 5 (highest number plus one) and revision 2 disappears from the history, because its ReplicaSet is reused under the new number. (verify on a live cluster)
  - Accept: Any wording with a new highest number and revision 2 no longer listed.
  - Partial: A new revision number but revision 2 still listed, or revision 2 gone without the new number.
  - Why: Revision numbers only grow, and the history lists each template once, under its newest number.
- **A4.4** · Kind: command
  - Answer: `kubectl -n backend rollout pause deploy/payments-api`; the three changes (for example `set image`, `set env`, `set resources`); `kubectl -n backend rollout resume deploy/payments-api`; `kubectl -n backend rollout status deploy/payments-api --timeout=2m`
  - Accept: `--timeout 2m` or `--timeout=120s`; any three template-changing commands.
  - Partial: One `edit` or `patch` that changes all three fields at once (one revision, but not the pause route), or the pause and resume steps right with `rollout status` lacking `--timeout` (waits without a limit).
  - Why: While paused no ReplicaSet is created, so resume releases all changes as one revision.
- **A4.5** · Kind: what-if
  - Answer: Scaling creates no revision because replicas are not part of the Pod template. A Pod-template annotation change does create a new revision and ReplicaSet; that is how `rollout restart` works (it sets a `kubectl.kubernetes.io/restartedAt` annotation on the template).
  - Accept: Any wording with no revision for scaling and a new revision for a template annotation.
  - Partial: One of the two cases right.
  - Why: A new revision appears only when `spec.template` changes.

## Set A5 — Strategy

- **A5.1** · Kind: field
  - Answer: `spec.strategy.rollingUpdate.maxSurge` and `spec.strategy.rollingUpdate.maxUnavailable`, which apply when `spec.strategy.type` is `RollingUpdate` (the default).
  - Accept: `strategy.rollingUpdate.*` with the type `RollingUpdate`.
  - Partial: The right paths without the strategy type, or the type right with the fields placed under `spec.rollingUpdate` or in the Pod template.
  - Why: The rolling-update block is read only for type `RollingUpdate`, and it is refused together with `Recreate`.
- **A5.2** · Kind: what-if
  - Answer: Maximum 13 Pods (10 plus a surge of 3, since 2.5 rounds up) and minimum 8 available (10 minus 2 unavailable, since 2.5 rounds down). (verify on a live cluster)
  - Accept: 13 and 8, with or without the rounding explanation.
  - Partial: One of the two numbers right, or the unrounded 12.5 and 7.5.
  - Why: Surge rounds up and unavailable rounds down.
- **A5.3** · Kind: what-if
  - Answer: Rejected by API validation: both cannot be 0 because the rollout could never make progress. (verify on a live cluster)
  - Accept: Any wording that the object is refused.
  - Partial: Says the rollout would hang or never progress, without knowing the API refuses the object.
  - Why: A rollout needs room to add a Pod or permission to remove one.
- **A5.4** · Kind: jsonpath
  - Answer: `kubectl -n maple get deploy frontend -o jsonpath='{.spec.strategy.type} {.spec.strategy.rollingUpdate.maxSurge} {.spec.strategy.rollingUpdate.maxUnavailable}'`
  - Accept: `{" "}` between the three expressions; `deployment/frontend`.
  - Partial: Reading the values from `kubectl describe deploy frontend` (`StrategyType`, `RollingUpdateStrategy`) or from `-o yaml`.
  - Why: Percentages print as stored (`25%`), and a missing `rollingUpdate` block prints as empty text.
- **A5.5** · Kind: difference
  - Answer: RollingUpdate replaces Pods gradually within max surge and max unavailable, so the app stays available. Recreate stops all old Pods before starting new ones, so there is downtime. Setting the type to Recreate while the `rollingUpdate` block is still present is rejected by validation. (verify on a live cluster)
  - Accept: A patch that sets `type: Recreate` and `rollingUpdate: null` together.
  - Partial: Only the behaviour difference, or only the validation rule.
  - Why: The rolling-update settings mean nothing for Recreate, so the API refuses both together.

## Set A6 — Env and config

- **A6.1** · Kind: command
  - Answer: `kubectl -n aspen set env deploy/catalog --list` then `kubectl -n aspen set env deploy/catalog -c app LEGACY_CACHE-`
  - Accept: `--containers=app`; `deployment/catalog`.
  - Partial: Reading env from `get deploy -o yaml`, or deleting the entry from container `app` with `kubectl edit` (correct, slower).
  - Why: `--list` covers every container, a trailing `-` removes the variable, and without `-c` the removal would hit every container.
- **A6.2** · Kind: what-if
  - Answer: One `env` entry per key, each with `valueFrom.secretKeyRef` (Secret `db-creds`, that key), named `USERNAME` and `DB_PASSWORD` (upper-case, invalid characters become `_`). It is not `envFrom`. (verify on a live cluster)
  - Accept: Any wording with per-key `secretKeyRef` entries and upper-cased names.
  - Partial: Per-key `secretKeyRef` entries right but the generated names wrong or unknown.
  - Why: The command copies key by key at the moment it runs, so keys added to the Secret later are not picked up.
- **A6.3** · Kind: difference
  - Answer: `secretKeyRef` takes one named key and the env var name is free to choose. `envFrom` imports every key of the Secret under the key's own name (optional `prefix`). Values are read at container start, so a key added to the Secret later reaches Pods only after they restart.
  - Accept: Any wording with one key versus all keys, free name versus key name, and restart.
  - Partial: One key versus all keys, but not the naming control or not the restart behaviour.
  - Why: Use `secretKeyRef` to pick or rename a key, and `envFrom` for a bulk import.
- **A6.4** · Kind: command
  - Answer: `kubectl -n aspen set env deploy/catalog --from=configmap/catalog-config --keys=currency,region`; the variables are `CURRENCY` and `REGION`. (verify on a live cluster)
  - Accept: `--keys=currency --keys=region`; `deployment/catalog`.
  - Partial: `--from=configmap/catalog-config` without `--keys` (imports every key), or two `configMapKeyRef` entries written with `kubectl edit` (correct, slower).
  - Why: `--keys` limits the import to the listed keys, and the variable names are derived from the key names.
- **A6.5** · Kind: jsonpath
  - Answer: `kubectl -n aspen get deploy catalog -o jsonpath='{range .spec.template.spec.containers[?(@.name=="app")].env[?(@.valueFrom.secretKeyRef)]}{.name} {.valueFrom.secretKeyRef.name}{"\n"}{end}'`
  - Accept: Any filter pair that selects container `app` by name and then only the entries that have a `secretKeyRef`.
  - Partial: The same path without the container filter, or printing all env of `app` with `-o yaml` and picking the Secret entries by eye.
  - Why: Two filters in one path (container by name, then env entries with a `secretKeyRef`); variables imported with `envFrom` never appear in `env`.

## Set A7 — Resources, command and args

- **A7.1** · Kind: command
  - Answer: `kubectl -n cedar set resources deploy/core-api -c api --requests=cpu=100m,memory=64Mi`
  - Accept: `--containers=api`; `deployment/core-api`; `--requests cpu=100m,memory=64Mi`.
  - Partial: `kubectl edit` or `patch` of `resources.requests` under container `api` (correct, slower).
  - Why: Only `--requests` is given, so existing limits stay; without `-c` every container would change.
- **A7.2** · Kind: what-if
  - Answer: The Pods get requests equal to the limits (CPU 250m, memory 256Mi), while the Deployment's own template keeps showing only the limits. (verify on a live cluster)
  - Accept: Any wording that requests default to the limits.
  - Partial: Says requests default to the limits but claims the Deployment template shows them too.
  - Why: The defaulting happens on the Pods, not in the template.
- **A7.3** · Kind: field
  - Answer: `spec.template.spec.containers[].resources.requests` and `.limits`, each a map of `cpu` and `memory`, set per container.
  - Accept: `containers[].resources` with the `spec.template.spec` prefix stated or clearly implied.
  - Partial: `containers[].resources` without the template path, or placed at `spec.resources` of the Deployment.
  - Why: Resources belong to a container in the Pod template, so each container has its own.
- **A7.4** · Kind: difference
  - Answer: `command` replaces the image ENTRYPOINT and `args` replaces the image CMD. With only `args`, the image ENTRYPOINT runs with those arguments (the image CMD is ignored).
  - Accept: Any wording with both mappings and the only-`args` result.
  - Partial: States the mapping but not what runs with only `args`.
  - Why: Kubernetes names differ from Docker names, and setting `command` alone also discards the image CMD.
- **A7.5** · Kind: what-if
  - Answer: The first runs `sh -c`, so the shell prints `start` and then sleeps 3600 seconds. The second tries to execute one program literally named `echo start; sleep 3600`, which does not exist, so the container fails to start.
  - Accept: Any wording that the second form fails because there is no shell.
  - Partial: Gets the working form right but cannot say what the second does.
  - Why: Without `sh -c` nothing interprets the `;`.

## Set A8 — Metadata, selectors, probes, restart policy, security

- **A8.1** · Kind: what-if
  - Answer: No. The label lands only on the Deployment's own metadata, so Pods do not get it and no rollout starts. A label in `spec.template.metadata.labels` changes the Pod template, so a rollout starts and the new Pods carry it (the selector must still match).
  - Accept: Any wording covering Pods, rollout and the template-label case.
  - Partial: Right about the Deployment-only label but not about the template label, or the reverse.
  - Why: Only `spec.template` changes trigger a rollout.
- **A8.2** · Kind: what-if
  - Answer: The API rejects the update because `spec.selector` is immutable on `apps/v1` Deployments. Delete and recreate the Deployment with the new selector and matching template labels, for example `kubectl replace --force -f deploy.yaml` or `kubectl delete` then `kubectl create -f`. (verify on a live cluster)
  - Accept: Any delete-and-recreate route.
  - Partial: Says it is rejected but gives no recreate route.
  - Why: Changing the selector would orphan existing ReplicaSets and Pods; `kubectl set selector` handles Services only.
- **A8.3** · Kind: difference
  - Answer: A readiness failure marks the Pod not Ready and removes it from Service endpoints, without restarting the container. A liveness failure makes the kubelet kill and restart the container. While a startup probe has not yet succeeded, liveness and readiness probes do not run, and if it keeps failing the container is killed and restarted.
  - Accept: Any wording that covers all three effects.
  - Partial: Two of the three effects right.
  - Why: Readiness gates traffic, liveness recovers a stuck container, and startup protects slow starts.
- **A8.4** · Kind: what-if
  - Answer: The create is rejected by validation: a Deployment's Pod template allows only `restartPolicy: Always`. A Job or a bare Pod can use `OnFailure` or `Never`. (verify on a live cluster)
  - Accept: Any wording that only `Always` is valid for a Deployment.
  - Partial: Says Pods under a Deployment always restart, without saying the object is rejected.
  - Why: A Deployment must keep Pods running, so the other restart policies are invalid.
- **A8.5** · Kind: field
  - Answer: Both levels: `runAsUser` and `runAsNonRoot` (the container value wins). Container level only: `allowPrivilegeEscalation` and `capabilities`.
  - Accept: Pod `spec.template.spec.securityContext` for the first two, container `securityContext` for the last two.
  - Partial: Three of the four placed correctly.
  - Why: The Pod `securityContext` holds identity settings, while the container `securityContext` also holds the privilege controls.

## Set A9 — Annotations and history

- **A9.1** · Kind: field
  - Answer: It comes from the annotation `kubernetes.io/change-cause`, copied to the new ReplicaSet when a revision is created. Set it with `kubectl annotate deploy/NAME kubernetes.io/change-cause="<text>" --overwrite`. (verify on a live cluster)
  - Accept: Setting the same annotation with `patch` or `edit`.
  - Partial: Knows it is an annotation but not the key, or names the key without a way to set it.
  - Why: `--record` is deprecated and only wrote this same annotation; annotating after the change also updates the current ReplicaSet's cause (verify on a live cluster).
- **A9.2** · Kind: what-if
  - Answer: No rollout: an annotation on the Deployment's own metadata is not part of the Pod template. The same annotation under `spec.template.metadata.annotations` changes the template, so a rollout starts and the new Pods carry it.
  - Accept: Any wording covering both placements.
  - Partial: Right about one of the two placements.
  - Why: Deployment metadata is bookkeeping, while the template is the desired Pod.
- **A9.3** · Kind: imperative-declarative
  - Answer: `kubectl edit` is faster for several nested changes to one live object, which land as one revision. `kubectl patch` suits one precise change as a repeatable one-liner. `kubectl apply -f` is better when a file must stay the source of truth or the object is new.
  - Accept: Equivalent trade-offs for all three tools.
  - Partial: Two of the three tools covered, or only the generic remark that edit is interactive.
  - Why: Choose by the number of changes and by who owns the manifest.
- **A9.4** · Kind: jsonpath
  - Answer: `kubectl -n staging get deploy checkout -o jsonpath='{.metadata.annotations.deployment\.kubernetes\.io/revision}'`
  - Accept: `{.metadata.annotations['deployment\.kubernetes\.io/revision']}` (both forms checked offline).
  - Partial: The highest number in `rollout history`, or the annotation read from `describe` or `-o yaml` (correct, slower).
  - Why: Dots inside the annotation key must be escaped with a backslash.
- **A9.5** · Kind: difference
  - Answer: `rollout restart` sets a Pod-template annotation, so it creates a new revision and replaces Pods gradually under the strategy (max surge, max unavailable) without downtime. Deleting all Pods lets the ReplicaSet recreate them at once: no revision, no strategy applied, possible downtime.
  - Accept: Any wording that contrasts a managed rolling replacement with an all-at-once recreation.
  - Partial: Explains one side only, or says both behave the same.
  - Why: A rollout restart is a normal rollout that honours the strategy, while deleting every Pod bypasses it.
