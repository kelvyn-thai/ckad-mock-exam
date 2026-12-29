# Solution — nightmare-ledger (agent only, reveal after attempt)

Four faults, one per layer of the identity chain:

1. Workload → SA: Deployment uses `serviceAccountName: ledgersync` (no hyphen); 0 pods.
   Evidence: `kubectl -n ledger-ops describe rs -l app=ledger-sync` → `serviceaccount "ledgersync" not found`.
   Fix: `kubectl -n ledger-ops set serviceaccount deploy/ledger-sync ledger-sync`
2. Token: SA `ledger-sync` has `automountServiceAccountToken: false`; log `SYNC FAIL no token`.
   Fix: `kubectl -n ledger-ops patch sa ledger-sync -p '{"automountServiceAccountToken":true}'` then
   `kubectl -n ledger-ops rollout restart deploy/ledger-sync` (or set it true at pod level).
3. Role: `apiGroups: ["v1"]` — core group is `""`; log `SYNC FAIL http 403`.
   Fix: `kubectl -n ledger-ops patch role configmap-reader --type=json -p '[{"op":"replace","path":"/rules/0/apiGroups","value":[""]}]'`
4. RoleBinding: subject namespace is `ledger-shadow`, so it grants the look-alike SA.
   Fix: `kubectl -n ledger-ops patch rolebinding ledger-sync-read --type=json -p '[{"op":"replace","path":"/subjects/0/namespace","value":"ledger-ops"}]'`

Check: `kubectl auth can-i list configmaps -n ledger-ops --as=system:serviceaccount:ledger-ops:ledger-sync` → yes;
`... list secrets ...` → no.

Method: `get deploy` (0/1) → `describe rs` (fault 1) → logs (fault 2) → logs 403 + `auth can-i --as` → diff
`get role,rolebinding -o yaml` against `-n ledger-shadow` (faults 3, 4).

Traps: `ops-admin` already has `edit` (switching to it "works" but fails the rules); every name exists in
`ledger-shadow`, so a missing `-n ledger-ops` edits the other team's healthy objects; adding a second subject instead
of fixing the namespace leaves the look-alike SA granted.
