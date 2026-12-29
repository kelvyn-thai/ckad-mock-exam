# ServiceAccount fault menu

Pick faults from different layers. Each must produce distinct evidence, so the Candidate has to walk the chain.

| Layer | Faults | Evidence the Candidate should find |
|---|---|---|
| Workload → SA | `serviceAccountName` typo / SA in other namespace / SA deleted | `kubectl describe rs` FailedCreate `serviceaccount "x" not found`; 0 pods |
| Token | SA `automountServiceAccountToken: false`; pod-level `false`; projected token volume with wrong `audience` or `path`; token `mountPath` shadowed by another volume | log `no token` / 401; no `kube-api-access-*` volume in pod spec |
| Role | `apiGroups: ["v1"]` instead of `[""]`; singular resource (`configmap`); missing `list`/`watch`; `resourceNames` set (breaks `list`); subresource missing (`pods/log`, `deployments/scale`) | `auth can-i <verb> <res> --as=system:serviceaccount:<ns>:<sa>` = no; 403 in logs |
| RoleBinding | subject `namespace` wrong; subject `kind: User` with SA name; binding created in wrong namespace; `roleRef` names a ClusterRole as `kind: Role` (immutable → recreate) | `kubectl get rolebinding -o yaml`; `auth can-i` still no after Role fix |
| ClusterRole scope | ClusterRole bound by RoleBinding in other namespace; aggregation label missing | `auth can-i ... -n <target>` no, yes in other ns |
| Pull identity | SA `imagePullSecrets` names missing Secret (only if lab provides a private registry) | `ErrImagePull` + `describe pod` |

## Always add

- A **look-alike namespace** with identical object names, healthy, so diffing `-n a` vs `-n b` is a valid method and a wrong `-n` edit is caught by the verifier.
- A **shortcut decoy**: an SA already bound to `edit`/`admin`, or the `default` SA. Rules forbid using it; verifier checks `serviceAccountName`.
- A **least-privilege** negative check (neighbouring verb, resource or namespace must stay `no`), so `*` or a ClusterRoleBinding fails.

## Difficulty ramp

- exam = 2 faults, adjacent layers, 10 min
- hard = 3 faults, 15 min
- nightmare = 4 faults across workload/token/Role/RoleBinding, both decoys, 20-25 min
