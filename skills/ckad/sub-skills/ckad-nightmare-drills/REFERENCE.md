---
name: ckad-nightmare-drills
description: Generate senior/nightmare CKAD practice drills as realistic Kubernetes production incidents with hidden answer keys, scoring, and verification. Use when asked to create CKAD mock exams, drills, exam practice, or Kubernetes exam scenarios beyond beginner exercises. Does not own staged roadmap/progression or difficulty calibration itself.
---

# CKAD Nightmare Drills

Part of CKAD exam prep — see [ckad](../../SKILL.md) for the overall purpose and sibling skills.

Use this skill to generate CKAD practice that feels like a timed production incident, not a tutorial. The candidate should read a realistic narrative, infer the Kubernetes work, inspect existing cluster state, make minimal changes, and verify the observable outcome.

This reference authors individual drill scenarios only. For staged training progression, progress gates, curriculum coverage, or weak-area focus mode, use [ckad-drill-roadmap](../ckad-drill-roadmap/REFERENCE.md). For how hard the Nightmare tier needs to be calibrated against known public mocks, use [ckad-difficulty-calibration](../ckad-difficulty-calibration/REFERENCE.md).

The critical invariant: candidate-facing questions must strictly look like real production environment issues, operational handovers, release changes, or outage tickets. They must not look like basic course exercises, resource-definition quizzes, or implementation checklists. Do not expose the expected command sequence, hidden defects, scoring rubric, or solution notes during the drill unless the user explicitly asks for an answer key, review, or debrief.

**Never reproduce, reconstruct or paraphrase real or confidential exam questions.** Generate original scenarios from public curriculum topics; do not use remembered exam prompts.

## Default Output

When the user asks for a drill, mock question, or exam set:

- Give each candidate-facing task as a short production-style scenario, usually 1-4 paragraphs.
- Include the namespace, observable symptom or business request, required final state, time pressure if useful, and any values the candidate is allowed to know.
- Embed requirements naturally in prose. Avoid bullets unless the scenario is explicitly a ticket or incident note, and even then avoid ordered implementation steps.
- Reject beginner/course phrasing such as "create a Deployment", "make a Service", or "configure a CronJob" as the leading shape. Reframe it as a production issue, release request, ownership transfer, failed route, compliance change, or scheduled operations requirement.
- Keep internal artifacts hidden: concept map, defects, expected solution, commands, scoring, and verification.

When the user asks for answer keys, grading, generator rules, or a debrief, reveal the relevant hidden notes.

## Drill Design

Read [references/generation-rules.md](references/generation-rules.md) before generating or revising drills.

Read [references/pattern-library.md](references/pattern-library.md) when selecting concepts, hidden defects, scoring, expected solution notes, or verification criteria for a drill set.

For roadmap-based training, exam preparation, command muscle-memory sessions, no-docs drills, workstation simulation advice, or full timed exam simulations, use [ckad-drill-roadmap](../ckad-drill-roadmap/REFERENCE.md) instead — it selects drills from this reference's pattern library but owns the staging/progression logic itself.

Prefer Senior mode unless the user asks for another level:

- Senior: combine 3-5 concepts per task; target a candidate who already knows Kubernetes fundamentals.
- Nightmare: combine 4-7 concepts per task; add distractor resources, derived values, and end-to-end verification pressure.

Always make the task solvable from Kubernetes state and the scenario text. Ambiguity is allowed only when the cluster would contain enough evidence for a prepared candidate to identify the intended resource or failure layer.
