---
description: Review a feature branch with three parallel reviewers - Spec, Standards, Break-it (Backroom kit)
argument-hint: "<slug> [--recheck]"
---
# /backroom:review

The feature slug: $ARGUMENTS

With `--recheck`, one reviewer checks only the fixes made since the last
review, instead of three reviewers on the whole diff. Take the flag off the
arguments first; what is left is the slug.

If no slug is given, use the current branch's `feature/<slug>`; otherwise ask
the owner. Load the `backroom-kit-review` skill with the Skill tool and follow
it exactly. It runs three reviewers in parallel on `origin/dev...HEAD`, each on
the model from `backroom-kit-models`, and writes `docs/tasks/<slug>/review.md`
ending in `VERDICT: PASS` or `VERDICT: BLOCKING <n>`. With `--recheck`, follow
the skill's section 7 instead.

Never edit the code under review. Never push. Never merge.
