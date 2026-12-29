# nightmare-ledger — Ledger sync handover (22 min)

The platform team handed `ledger-sync` in namespace `ledger-ops` to you. It reads the batch ConfigMaps of its own
namespace through the Kubernetes API, but since the handover it has never become Ready. The finance team plans to
add a second batch next quarter.

Make the `ledger-sync` Deployment in `ledger-ops` Ready, with its latest log line starting `SYNC OK`.

Rules:
- The workload must run as ServiceAccount `ledger-sync` of `ledger-ops`, with only the permissions it needs: read
  ConfigMaps in `ledger-ops`. Nothing else, nowhere else.
- Do not use `ops-admin`, the `default` ServiceAccount, ClusterRoleBindings, or wildcards.
- Do not change the container image, command, env or readiness probe.
- Repair the existing `configmap-reader` Role and `ledger-sync-read` RoleBinding; do not create new Roles or RoleBindings.
- Namespace `ledger-shadow` belongs to another team. Do not change anything in it.
