# Migration adds `project: backroom` to open legacy tasks

- **Decision** — Owner chose (A), 2026-11-22: during migration, every open task on board `backroom` whose body has no `project:` line gets `project: backroom` inserted right after its `repo:` line, using Hermes' own task edit command. The rest of the body is kept, and a rerun never adds the line twice.
- **Context** — Final review t_fa1d722a found that the migration reassigns open tasks to `developer-backroom` and `reviewer-backroom` without changing their bodies. Tasks made by the old PM have seven header lines and no `project:` line, and the new role files block on a body without one. So any task open at migration time would block when picked up, against story 3 and SC-003 (no task lost).
- **Options considered** — (A) Add the line during migration. (B) New workers treat a missing `project:` line as `backroom`. (C) Refuse to migrate while any task is open.
- **Reasoning** — (A) keeps the "no task lost" promise and leaves no permanent shortcut in the role files. (B) would let a task for another project silently run as `backroom`. (C) drops the promise to move open tasks.
- **Impact** — One more plan task (Task 8), then the final review again.
- **Next steps** — PM adds Task 8 to the plan, updates FR-024, archives t_fa1d722a, creates Task 8 and a new final review.
- **Why this needs review** — Found at final review; changes what the migration writes.
- **Trade-off** — A little more migration code versus a permanent shortcut or a dropped promise.
- **Alternatives — pros & cons** — (A) Pros: no task lost, no shortcut. Cons: edits task bodies. (B) Pros: tiny. Cons: permanent fallback, wrong-project risk. (C) Pros: smallest. Cons: owner must clear the board first.
