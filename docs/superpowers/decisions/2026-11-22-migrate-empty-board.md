# Migration skips the empty line a board with no tasks feeds the task loop

- **Decision** — In `bin/migrate.sh` step "migrate 3/6", the task loop skips a row with an empty id (`[ -n "$id" ] || continue`). The test stub's `kanban show` now fails when given no task id, and `tests/test_migrate.sh` has two empty-board migrations (no rows, and `[]`).
- **Context** — `while read ... <<< "$rows"` reads one empty line when `rows` is empty. Task 8 added `task_add_project` to that loop, so an empty board ran `show "" --json`, which the real CLI cannot read, and stopped the migration.
- **Options considered** — Guard the loop with `[ -n "$rows" ]`; or skip empty ids inside the loop; or change `<<<` to a pipe or process substitution.
- **Reasoning** — The in-loop guard is one line, keeps the existing structure and also covers a malformed row with no id. The stub had to reject an empty id, because the old stub accepted it and the bug could not show in a test.
- **Impact** — A legacy install with an empty board now migrates. No change for boards with tasks. The notification loop already ignores an empty line (`np` is not `pm`).
- **Next steps** — Reviewer re-reviews task 8.
