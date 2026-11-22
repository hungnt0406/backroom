# `project:` line goes on every open task, assigned or not

- **Decision** — The migration adds `project: backroom` to every task on board `backroom` that is not `done` or `archived`, including tasks with no assignee and tasks assigned to another profile. Only developer and reviewer tasks are still reassigned.
- **Context** — Task 8 says "each open task (not done/archived)". The reassign step only touches `developer` and `reviewer`, so a task with no assignee, now or later, could be picked up by a new worker with a body that has no `project:` line.
- **Options considered** — (1) Every open task. (2) Only the tasks that get reassigned.
- **Reasoning** — (1) follows the plan's wording and FR-024 ("every open task") and covers a `todo` task that is assigned later. (2) would leave a trap for the task the PM assigns next.
- **Impact** — A task whose body has no `repo:` line is left unchanged and the run prints `skipped <id>`; the owner can fix that body by hand. A task whose body already has any `project:` line is left alone, even `project: shop`.
- **Next steps** — None.
