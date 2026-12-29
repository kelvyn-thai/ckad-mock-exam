# Deployment kubectl Command Muscle

## Rule

Commands are a grading and debrief surface; exam task text never names them (Hint-free rule). Verify available flags with the target environment's `--help` because kubectl versions differ.

## Complete Deployment command surface

### Discover API and grammar

```text
kubectl api-resources
kubectl api-versions
kubectl explain
kubectl explain <field-path>
kubectl explain --recursive
kubectl explain --api-version=apps/v1
kubectl explain --output=plaintext-openapiv2
kubectl <command> --help
```

Muscle target: recover the schema or syntax quickly instead of guessing, while knowing when the exam mode permits `explain` or help.

For Nightmare tasks, broad recursive output is emergency reconnaissance, not the default answer shape. Several tasks hide a schema uncertainty that a precise field-path query recovers; the task text never prints that path. In grading, distinguish direct recall, targeted recovery, broad browsing, and trial-and-error mutation; all can reach correctness, but they do not demonstrate equal command efficiency.

### Generate and validate

```text
kubectl create deployment
kubectl create -f
kubectl apply -f
kubectl apply --dry-run=server
kubectl diff -f
kubectl replace -f
```

Drill `create deployment` flags exposed by the live client: name, repeated images where supported, replicas, port, command/args separator, namespace, dry-run, and YAML/JSON output. Generated YAML is a starting point, not proof that selector/template labels, probes, resources, strategy, or other requirements are complete.

Teach the ownership distinction:

- `create` expects absence.
- `apply` manages declared fields and can overwrite imperative scaling if the manifest owns `spec.replicas`.
- `replace` replaces the submitted object and is rarely the safest mutation for a live nightmare task.
- Server dry-run and diff catch grammar/schema changes without persistence.

### Inspect desired and observed state

```text
kubectl get deployment
kubectl get deployment -o yaml|json|wide|name
kubectl get deployment -o jsonpath=...
kubectl get deployment -o custom-columns=...
kubectl get deployment --show-labels
kubectl get deployment --watch
kubectl describe deployment
kubectl events --for deployment/<name>
kubectl get replicasets
kubectl get pods --show-labels
kubectl describe replicaset|pod
```

Require inspection of:

- default `get deployment` columns such as READY, UP-TO-DATE, and AVAILABLE;
- container names before container-specific mutation;
- current image, env, resources, probes, volumes, service account, labels, strategy, and replica counts;
- selector/template compatibility;
- generation/observedGeneration and rollout counters;
- owner references and revision annotations;
- events before speculative mutation.

### Direct Pod-template mutations

```text
kubectl set image
kubectl set env
kubectl set resources
kubectl set serviceaccount
```

Command grammar to test:

- `set image`: `CONTAINER=IMAGE`, multiple named containers, explicit targeting versus wildcard, local/dry-run output.
- `set env`: set/update, remove with `KEY-`, `--list`, `--from=configmap/...`, `--from=secret/...`, prefixes, selected keys, `-c/--containers`, stdin where exposed.
- `set resources`: named container, comma-separated requests and limits, partial updates, resource quantity grammar.
- `set serviceaccount`: exact resource/name and ServiceAccount; verify `.spec.template.spec.serviceAccountName`.

Every direct template mutation can trigger a rollout. The grader must check which container changed and which siblings were preserved.

### Generic mutations

```text
kubectl edit deployment
kubectl patch deployment --type=strategic|merge|json
kubectl label deployment
kubectl annotate deployment
kubectl apply -f
```

Use these for strategy, probes, Pod-template labels/annotations, command/args, volumes, scheduling, security context, history limit, deadlines, and other fields without a direct setter.

Mandatory traps:

- `kubectl label deployment/...` changes Deployment metadata, not Pod-template labels.
- A Pod-template label/annotation change creates a rollout.
- The Deployment selector is immutable; `edit`, `apply`, `patch`, or `set selector` cannot legally retarget an existing `apps/v1` Deployment.
- Patch type and list merge behavior matter, especially `containers[]` keyed by name.
- Do not replace the entire object when a targeted mutation is safer.

### Scale

```text
kubectl scale deployment --replicas=...
kubectl scale --current-replicas=... --replicas=...
```

Drill manual scaling, preconditions, derived replica values, in-flight proportional scaling, and the fact that scaling does not create a Deployment revision.

### Rollout lifecycle

```text
kubectl rollout status
kubectl rollout history
kubectl rollout history --revision=...
kubectl rollout undo
kubectl rollout undo --to-revision=...
kubectl rollout pause
kubectl rollout resume
kubectl rollout restart
```

Muscle target:

- distinguish rollout completion from Pods merely existing;
- know that only Pod-template changes create revisions;
- inspect history before undo;
- understand that rollback restores the Pod template, not unrelated Deployment fields;
- pause to batch template changes, then resume;
- recognize that progress deadlines are not evaluated while paused;
- know that revision history cleanup can make undo impossible;
- verify container images and status after rollback/restart.

### Runtime verification and debugging

```text
kubectl wait
kubectl logs
kubectl logs -c
kubectl logs --previous
kubectl exec -c
kubectl debug
kubectl top pod
kubectl port-forward deployment/<name>
kubectl expose deployment
kubectl auth can-i
```

Use these only when they prove or isolate Deployment behavior. Examples include waiting for availability, targeting the correct container, investigating CrashLoopBackOff, verifying env/files/identity, measuring resource usage, testing the workload directly, or checking whether its ServiceAccount can perform an operation.

### Destructive and direct-child commands

`kubectl delete deployment`, direct ReplicaSet scaling/deletion, and manual Pod replacement exist but are not default solutions. Nightmare drills forbid delete/recreate of the target unless deletion semantics are the explicit subject. Never “fix” a Deployment by fighting its owned ReplicaSet or Pods.

## Grammar traps to rotate

- Context and namespace omitted or wrong.
- `deployment/name` versus a filename position.
- Wrong container name in `set image`, `set resources`, logs, or exec.
- Confusing `-c/--container` with `--containers` on commands that expose different flags.
- Resource quantities: CPU cores/millicores, decimal versus binary memory.
- JSONPath quoting, arrays, and field names containing punctuation.
- Patch quoting and wrong nesting under `spec.template`.
- `command` versus `args` and the `--` separator for generated manifests.
- Object label versus template label versus generated `pod-template-hash`.
- Ready versus Available versus Updated replica counts.
- Field mutation that does or does not trigger a rollout.

## Verified command facts

Checked against kubectl client v1.35.3; confirm with `--help` on the practice machine.

- `kubectl set` has only `env`, `image`, `resources`, `selector`, `serviceaccount` and `subject`. There is no `set volume` and no `set probe`: volumes and probes need `edit`, `patch` or `apply`. `set selector` works on Services only.
- `create deployment` takes repeatable `--image`, `--replicas`, `--port` and `-- COMMAND ARGS`. Several `--image` flags cannot be combined with a command (`error: cannot specify multiple --image options and command`).
- `--port` lands on the first container only. Container names default to the image basename. There is no labels flag; the generated `app=<name>` label sits on the object, the selector and the Pod template.
- Bare `--dry-run` is deprecated and acts as client; write `--dry-run=client` or `--dry-run=server`.
- `--record` is deprecated but still writes the `kubernetes.io/change-cause` annotation; the annotation is the supported way to set a CHANGE-CAUSE.
- `set env --from=secret/NAME` or `--from=configmap/NAME` writes one `valueFrom` entry per key, with the variable name upper-cased and invalid characters turned into `_` (`--prefix` is prepended; `--keys` selects keys). It never writes `envFrom`. Exact naming: verify on a live cluster.

## Repeat lanes

When a Candidate misses a command in an exam task, repeat the matching lane as a short Part A set (set ids in [coverage](coverage.md)):

1. A1 — create, dry-run, generated manifest.
2. A2 — scale, ReplicaSet and Pod ownership, JSONPath inspection.
3. A3 — named-container image mutation, pull policy, container names.
4. A4 — rollout status, history, undo, pause, resume, restart.
5. A5 — strategy fields and surge/unavailable arithmetic.
6. A6 — env, Secret and ConfigMap references, `envFrom`.
7. A7 — resources, `command`, `args`.
8. A8 — Pod-template metadata, selectors, probes, restart policy, security context.
9. A9 — annotations, change cause, revision history, `edit` versus `patch` versus `apply`.

Explain/path lookup and status/events/logs/exec verification are part of every lane. Do not name the lane in the question. Grade correctness, container targeting, collateral changes, command count, and proof.

## Official sources

- [kubectl command reference](https://kubernetes.io/docs/reference/kubectl/generated/)
- [`kubectl explain`](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_explain/)
- [`kubectl scale`](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_scale/)
- [`kubectl rollout`](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_rollout/)
- [`kubectl set env`](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_set/kubectl_set_env/)
