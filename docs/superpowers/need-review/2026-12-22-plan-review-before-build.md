# One reviewer tries to break the plan before the build

- **Decision** — `/backroom:plan` ends with one reviewer (`review-plan:`, default `cliproxy/gpt-6.2-sol`) that looks for
  flaws in the plan. Plain corrections are applied; only design changes go to the owner. One round, and a failed run
  does not stop the build.
- **Context** — In one real build, 7 blocking findings came up in the first two reviews after the build. One was
  prescribed by the plan (write shared state, then connect to a dependency) and cost an extra fix and review round.
- **Options considered** — No plan review; the generic plan reviewer of `writing-plans` (completeness, spec match);
  a reviewer that walks through failures step by step.
- **Reasoning** — A trial ran the third option twice, blind, on that build's original plan. Both runs found the
  prescribed flaw and 3 of the 7 blocking findings, in about 3 minutes each. That plan had already had an ordinary
  review, which missed it.
- **Impact** — One more reviewer run per plan. The trial also over-reported: 11 and 12 "blocking" findings, many of
  which the builder fixed by itself. The prompt now calls those minor. That change has not been tried.
- **Next steps** — The owner compares the next few plan reviews with the reviews after the build, and drops the step if
  it does not pay.
- **Why this needs review** — Approved verbally, logged for re-review. The evidence is one plan and one model.
- **Trade-off** — A few minutes and tokens on every plan, against a rarer but costly rebuild.
- **Alternatives — pros & cons**
  - *No plan review*: pro, cheaper; con, plan flaws surface only after the build.
  - *Generic plan reviewer*: pro, already written; con, it asks whether the plan can be built, not whether it works.
