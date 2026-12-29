# Difficulty Calibration

Nightmare tier is only useful if it is calibrated against something real. Candidates who drill only against known easy public mock content (single-concept, course-exercise style — e.g. "create a Deployment named X", "make a Service", "configure a CronJob") can come away with a false sense of readiness. This reference defines the floor those mocks represent and the multipliers Nightmare tier must clear against that floor.

## The Too-Easy Floor

Treat known public single-concept CKAD mock exams as an explicit floor, not a target. Floor characteristics:

- One concept tested per task (a Deployment, a Service, a CronJob, in isolation).
- Imperative, course-exercise phrasing ("create X named Y", "configure Z to do W").
- Minimal or no distractors — the intended resource and fix are usually unambiguous from the prompt alone.
- Success checked as single-resource existence/correctness, not an end-to-end observable outcome.

When a candidate cites one of these sources as their practice history, treat its difficulty as the floor being compared against, never as an acceptable Nightmare-tier target. Nightmare-tier drills must not resemble this floor in structure or phrasing — see [ckad-nightmare-drills](../../ckad-nightmare-drills/REFERENCE.md)'s own narrative-only, production-incident contract, which this floor comparison reinforces rather than replaces.

## Multipliers Against the Floor

Express Nightmare-tier difficulty as concrete ratios against the floor, not a vague "much harder" statement:

```text
concept density        4-7 concepts per task   (vs. 1 concept per task on the floor)
defects/distractors     at least 1 hidden defect or distractor the floor tasks do not include
property depth          several commonly-forgotten fields around the resource, not only
                        name/image/command/replicas/port
verification depth      end-to-end observable outcome (e.g. a routed request succeeding),
                        not the floor's single-resource existence check
time pressure           10-18 minute target, reading + inspection + edit + verification combined
```

Before assembling a Stage 3 set or a full Stage 4 mock (see [ckad-drill-roadmap](../../ckad-drill-roadmap/REFERENCE.md)), confirm the intended tasks clear these multipliers. If a review of recent Nightmare-tier drills shows them trending back toward single-concept, course-exercise phrasing, correct the next generated set back to these multipliers before continuing — difficulty must not quietly regress toward the floor over time or across sessions.

Treat property depth as mandatory, not optional. A task like "create a CronJob with image and command" is below the serious-practice floor unless it also checks adjacent CronJob/Job properties such as history limits, active deadlines, concurrency or starting deadlines, runtime dependencies, manual execution, and terminal verification.

## Exam confidentiality

Never ask for, record or compare anything about a real exam, and never reproduce confidential exam questions. Calibrate only from the learner's practice results and public material. If practice feels too hard, hand pacing to [ckad-drill-roadmap](../../ckad-drill-roadmap/REFERENCE.md); do not redefine what Nightmare tier means.
