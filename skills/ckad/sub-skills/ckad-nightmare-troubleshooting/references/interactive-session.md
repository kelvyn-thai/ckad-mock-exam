# Interactive session

## Simulated mode loop

1. Present the Learner View. Start the clock if a time limit applies.
2. Wait. The learner proposes one diagnostic command (and where it runs: which pod, node, or external client).
3. Return output consistent with the ground-truth state, prefixed with `SIMULATED` on its own line. Keep realistic format: columns, ages, event wording, curl `-v` lines, exit codes.
4. Add the command and the facts it revealed to a private evidence ledger. Repeat commands return consistent results unless the state changed.
5. Do not volunteer causes, interpretation, or next steps. A learner who asks "what does this mean?" gets a minimal clarification that does not name the fault.
6. When the learner proposes a fix, check it against the state:
   - valid and applicable: update the state, return the realistic result (`patched`, `configured`), and later outputs reflect it (including cascading symptoms now becoming visible; rollouts take simulated time);
   - invalid: return the real error or a no-effect result (`NotFound`, field immutable, unchanged), and explain nothing extra;
   - harmful (violates a constraint): apply it, let the consequence show, and record it for the review.
7. Continue until the acceptance criteria hold in the state or the learner ends the exercise. If they say they are done, check the criteria; if unmet, say which criterion fails without naming the cause.

## Realism rules

- Output must follow [symptom-matrix.md](symptom-matrix.md): the right curl error, status page, and event for the fault.
- Respect the vantage point and tool availability in that file. A minimal image may not have the tool; return the genuine error.
- Do not invent objects the state lacks. If asked for something not modeled (e.g. a node's kubelet logs), return a plausible but neutral result that does not contradict the state, or say it is outside the scenario.
- Do not execute or run anything; do not claim you did. If the learner wants real commands run, they run them.

## Hints (on request only)

Level 1: which layer to look at. Level 2: which object kind. Level 3: which field. Never the value. Each hint is recorded and deducted.

## Real-cluster mode

Requires the learner to state the context and namespace and to confirm they run the commands. You:

- do not assume the scenario exists there; if they want a scenario, offer declarative YAML for them to review and apply themselves, or pick a diagnosis task from what they paste;
- never run, apply, or fix anything;
- read pasted output as evidence, keep the same ledger, and give the same no-spoiler guidance and review.

## Post-exam review

Give after the attempt: the root causes (evaluator view), the path the learner took, signals they missed or misread, wrong assumptions, alternative approaches (outside-in vs inside-out), hints used, a score from the rubric, and the next recommended level and topic. Keep it about reasoning, not about commands to memorize.
