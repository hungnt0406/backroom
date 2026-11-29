# Reviewer ends with CHANGES when its prompt is malformed

- **Decision** — When the `BACKROOM SESSION TASK` prompt of `backroom-reviewer`
  is missing a field, the reviewer ends with
  `OUTCOME: CHANGES task prompt is missing <field>`.

- **Context** — Task 4 of the plan gives the developer a malformed-prompt exit,
  `OUTCOME: FAILED task prompt is missing <field>`. The reviewer's allowed
  outcomes are only `APPROVED`, `CHANGES` and `DEVIATION`, and the plan names no
  exit for a bad prompt.

- **Options considered**
  1. `OUTCOME: CHANGES <reason>`.
  2. `OUTCOME: DEVIATION <reason>`.
  3. Add `OUTCOME: FAILED` to the reviewer.

- **Reasoning** — Option 3 changes the outcome set the spec fixes (FR-011).
  `DEVIATION` makes the PM write a need-review record and wait for the owner,
  which is wrong for a prompt typo the PM can fix itself. `CHANGES` keeps the
  set and lets the PM see the reason; it counts as one review round.

- **Impact** — A malformed prompt is the PM's bug and should not happen. If it
  does, it costs one reviewer round and the reason is visible in the outcome.

- **Next steps** — The PM instructions (Task 5) build the prompt with every
  field, so nothing else changes. If the owner prefers a different exit, edit
  the "The prompt" section of `claude-plugin/agents/backroom-reviewer.md`.
