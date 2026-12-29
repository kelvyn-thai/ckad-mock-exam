# Scenario design and difficulty

## Build the ground-truth state first

Before writing any symptom, write (privately) the full state: namespaces, workloads, labels, Services, EndpointSlices, Ingress, policies, ConfigMaps/Secrets, and which fields are wrong. Every simulated output and every verification is derived from this state; never improvise an output that the state cannot produce.

State model: `layer -> object -> field -> value (healthy | broken) -> evidence it produces`.

## Failure chains

A nightmare is a chain, not a pile of unrelated defects:

```text
Client -> DNS -> Ingress -> Service -> EndpointSlice -> Pod -> Application
```

Rules:

- Faults sit in different layers and interact: one masks another, or one only becomes visible after another is fixed (e.g. 404 hides a 503, which hides a 502).
- State fix-order dependencies in the Evaluator View; independent faults can be fixed in any order.
- Include one decoy: a look-alike object that is valid and must not be changed, plus one piece of misleading-but-true evidence (e.g. direct Pod-IP curl works while the Service path fails).
- Every fault must leave observable evidence somewhere the CKAD toolset can reach. No hidden behavior that needs outside knowledge.

## Solvability and consistency checklist

Run before presenting a scenario:

1. Each fault has at least one distinct, correct piece of evidence and a fix expressible with kubectl.
2. The learner can reach the final state without deleting protected objects or doing anything the constraints forbid.
3. Symptoms per stage match [symptom-matrix.md](symptom-matrix.md).
4. Names, labels, ports, IPs and counts are identical everywhere they appear.
5. The acceptance criteria are observable from a stated vantage point.
6. No fault depends on CNI, controller, or version behavior unless stated as an advanced extension.
7. Titles, names and labels contain no spoilers (`broken-*`, `wrong-*`, `fixme`).

## Difficulty levels

Difficulty is diagnostic complexity, not trickery.

| Level | Shape | Typical time |
|---|---|---|
| 1 Foundation | One layer, one clear symptom (e.g. ImagePullBackOff, wrong selector) | 5-8 min |
| 2 Intermediate | Several resources involved, one root cause | 8-12 min |
| 3 Advanced | Several plausible causes, 1-2 root causes, systematic isolation needed | 12-18 min |
| 4 Nightmare | 3+ interacting root causes, cascading symptoms, ambiguous evidence, a decoy, time pressure | 20-30 min |
| 5 Extreme | 4+ causes across networking, workloads, config and app behavior; may include advanced extensions; careful reasoning chain | 30-40 min |

## Adapting to the learner

Track these signals during a session and in the debrief: namespace/context check, layer isolation order (outside-in or inside-out, not random), evidence cited before each fix, minimal changes, protected objects untouched, verification run after the fix, hints used.

- Escalate one level after two clean, evidence-driven solves; add a decoy or a cascading symptom first, then another cause.
- Hold the level after a solve with hints; step down after repeated guessing or unverified fixes.
- Bias topics toward failures the learner missed; keep within CKAD scope.

## Exam relevance

Prefer the CKAD objectives: observability and maintenance (probes, logs, events, debugging), services and networking (Services, Ingress, NetworkPolicy), configuration and security (ConfigMap, Secret, ServiceAccount, SecurityContext, quotas), and deployment (rollouts). The scenario narrative follows [ckad-nightmare-drills](../../ckad-nightmare-drills/REFERENCE.md): a production incident or handover, not a tutorial.
