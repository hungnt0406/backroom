---
description: Review a feature branch with three parallel reviewers - Spec, Standards, Break-it (Backroom kit)
argument-hint: "<slug>"
---
# /backroom:review

The feature slug: $ARGUMENTS

If no slug is given, use the current branch's `feature/<slug>`; otherwise ask
the owner. Load the `backroom-kit-review` skill with the Skill tool and follow
it exactly. It runs three reviewers in parallel on `origin/dev...HEAD`, each on
the model from `backroom-kit-models`, and writes `docs/tasks/<slug>/review.md`
ending in `VERDICT: PASS` or `VERDICT: BLOCKING <n>`.

Never edit the code under review. Never push. Never merge.
