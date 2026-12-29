# Fault pattern library (agent only)

Broader taxonomy with evidence per fault: [ckad-nightmare-troubleshooting taxonomy](../../ckad/sub-skills/ckad-nightmare-troubleshooting/references/taxonomy.md).

Pick 3-4 from DIFFERENT layers per lab; chain them so fixing one reveals the next. Never repeat the previous lab's combo (check `~/ckad/troubleshooting/` history).

| Layer | Faults |
|---|---|
| DNS | wrong hosts/A record; ndots/search path; CoreDNS ConfigMap typo; Service in wrong ns FQDN |
| Ingress | wrong backend port/name; wrong pathType/path rewrite; missing/wrong ingressClassName; host mismatch; TLS secret missing |
| Service | targetPort wrong; selector label typo/decoy label; named port mismatch; wrong type; no ready endpoints |
| Pod/Workload | readiness probe wrong path/port; liveness kill loop; bad image tag; wrong command/args; missing env key; ConfigMap/Secret key rename; initContainer failing; resource limit OOMKilled; Pending (nodeSelector/taint/request too big) |
| Config/Security | ServiceAccount/RBAC forbidden (`auth can-i`); securityContext (runAsNonRoot, readOnlyRootFilesystem); Secret defaultMode; volume subPath |
| Network | NetworkPolicy default-deny missing allow; wrong podSelector/namespaceSelector; DNS egress blocked |
| Jobs/Storage | CronJob schedule/concurrency; Job backoffLimit; PVC Pending (storageClass/accessMode); wrong mountPath |

Always add: 1 decoy (look-alike workload/label that must NOT be touched) and 1 explicit "do not change" rule.
Difficulty ramp: exam = 2 faults 1 layer pair, 12 min; hard = 3 faults, 20 min; nightmare = 4 faults across 3+ layers, decoys, 25-30 min.
