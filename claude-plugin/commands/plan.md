---
description: Write the build plan for an approved spec (Backroom kit)
argument-hint: "<slug>"
---
# /backroom:plan

The feature slug: $ARGUMENTS

If no slug is given, use the current branch's `feature/<slug>` if there is one;
otherwise ask the owner for it. Work in the feature worktree: the current
checkout if it is on `feature/<slug>`, else `.worktrees/feature/<slug>`. If
`docs/tasks/<slug>/spec.md` is missing there, stop and tell the owner to run
`/backroom:design` first.

Load the `backroom-kit-plan` skill with the Skill tool and follow it exactly.
