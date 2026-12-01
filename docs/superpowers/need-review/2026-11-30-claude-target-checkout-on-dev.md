# The claude target puts the checkout on `dev`

- **Decision** — `install.sh --target claude` puts the project repo's checkout
  on `dev`, as the Hermes install does, and refuses before any change if the
  checkout is not on `dev` and has uncommitted changes. `backroom-claude
  <repo>` refuses to start unless the checkout is on `dev`. Added as plan
  Task 11; the spec's story 3 (scenario 2b), story 5 (scenarios 2 and 2b),
  FR-007, FR-020 and Failure handling are updated.
- **Context** — The final review (task `t_c55f559e`) found that the plan's
  Task 9 left a claude-only project's checkout on `main`, while the session
  PM's promotion step 1 requires the checkout to be on `dev`. Nothing in the
  session ever put it there, so story 6 scenario 1 could not be met.
- **Options considered** — (A) the claude install checks out `dev`, and the
  launcher refuses a checkout off `dev`; (B) the launcher checks out `dev`
  itself on every start when clean; (C) the launcher only refuses, and the
  owner switches once by hand.
- **Reasoning** — A makes both targets behave the same, reuses the existing
  `check_dev_ready` rule, changes the owner's branch once at install time
  rather than on every launch, and the launcher check catches a checkout
  moved off `dev` later.
- **Impact** — A claude install now changes the checkout's branch, as the
  Hermes install already does. Risk is low: it refuses when uncommitted work
  would be in the way. Cost: one small task.
- **Next steps** — The developer builds Task 11; the reviewer reviews it; the
  PM then creates a new final review.
- **Why this needs review** — Approved verbally by the owner (option A), logged
  for re-review: it reverses a choice in the approved plan.
- **Trade-off** — Leaving the owner's checkout untouched versus a promotion
  flow that works from a fresh claude install with no manual step.
- **Alternatives — pros & cons**
  - B, launcher checks out `dev`: no install change; but it moves the owner's
    branch on every session start, which is surprising.
  - C, launcher only refuses: smallest change; but a manual step on first use
    and two targets that behave differently.
