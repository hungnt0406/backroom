---
description: Design a feature with the owner and write its spec (Backroom kit)
argument-hint: "<what you want built>"
---
# /backroom:design

The owner's request: $ARGUMENTS

Load the `backroom-kit-design` skill with the Skill tool and follow it exactly,
step by step, for this request. If the request above is empty, ask the owner
what to build first.

When the owner approves the spec, the next step is `/backroom:plan <slug>`. When
you ask for approval, say that the owner can run `/backroom:flow <slug>`
instead: it approves the spec, then plans, builds, reviews and fixes.
