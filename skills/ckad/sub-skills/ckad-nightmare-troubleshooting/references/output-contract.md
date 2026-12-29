# Lab output contract

Every generated scenario has two views. Present the Learner View first. Keep the Evaluator View out of the response until the attempt ends or the learner asks for it.

## Learner View (shown at start)

1. Title (neutral, no spoilers) and difficulty level
2. CKAD objective coverage (domains, not faults)
3. Namespace and resource context: contexts, namespaces, vantage points (which pod/host the learner runs commands from)
4. Application architecture: components and how a request flows, as the team would describe it
5. Initial observable symptoms: what users or monitoring report, with at most one sample command result
6. Desired final behavior: observable condition and where it is observed
7. Constraints and permitted operations: what may change, what must not (protected objects, no delete/recreate), tools available
8. Suggested time limit
9. Verification criteria that do not reveal the solution (e.g. "30 requests through the Service return the expected body in under 2 s", "all desired replicas Ready")

Never include: root causes, fix commands, hints, answer keys, or spoilers in names. Declarative YAML for the starting state is allowed only as plain Kubernetes objects the learner chooses to apply; do not wrap it in shell steps, and do not label broken fields.

## Evaluator View (hidden)

1. Intended failure model: layers and how faults interact
2. Exact root causes (object, field, wrong value, correct value)
3. Expected diagnostic evidence per fault (the command and the output that exposes it)
4. Valid investigation paths (outside-in, inside-out) and expected order of discovery
5. Possible fixes, including accepted alternatives
6. Verification commands and expected results
7. Scoring rubric (diagnosis, correctness, minimal and non-destructive change, verification, evidence use; hints deducted)
8. Common incorrect assumptions and what each costs the learner
9. Expected troubleshooting reasoning in prose, symptom to cause

Label the section `EVALUATOR VIEW — do not show before the debrief`.

## Scoring default

Per cause: found with evidence 0-3, fixed correctly 0-2. Add: verification performed 0-2, protected objects untouched 0-2, minimal change 0-1. Hints: -1 each. Pass at 70%. Time is reported, not deducted.
