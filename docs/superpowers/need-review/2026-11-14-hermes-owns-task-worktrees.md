# Hermes creates and reuses task worktrees

- **Decision** — Two things, both approved by the owner on 2026-11-14 while
  the v1 plan was being built:
  1. After a deviation is settled, the PM does not unblock the blocked task.
     It archives that task and every unfinished task that depends on it,
     and creates replacements on new branches (`-r2`, `-r3`). This replaces
     one sentence of the plan's PM text (section 6).
  2. Step 3 of the developer text (create the worktree from `dev`) is kept
     as written in the plan, although it never runs.
- **Context** — The plan assumed the developer creates each task worktree.
  The review of Task 4 read the installed Hermes source (v0.23.1) and found
  otherwise. Hermes creates the worktree itself before it starts the worker,
  with `git worktree add -b <branch> <path> HEAD`
  (`hermes_cli/kanban_db_workspace.py:696-699`), and reuses an existing
  worktree unchanged when a task runs again (`:754-757`). So:
  - The task branch starts from whatever the repo checkout has checked out,
    not from `dev` by name.
  - A task that is unblocked after the PM updated the spec and plan on `dev`
    runs again in a worktree that still holds the old spec and plan, and
    would report the same deviation again.
- **Options considered** — For the resume: replace the task; keep the plan's
  unblock and record the gap; have the developer merge `dev` into the task
  branch on resume. For the worktree step: leave it; have the PM create the
  branch from `dev` before creating the task (the spec's fallback).
- **Reasoning** — Replacement tasks get new branches cut from the updated
  `dev`, so they see the settled spec and plan with no merge, and the
  developer keeps its "never merge" rule. The developer's step 3 is harmless
  as a fallback, and the branch base is right as long as the checkout is on
  `dev`: the installer checks out `dev`, and the reviewer refuses to merge
  when the checkout is not a clean `dev`.
- **Impact** — A settled deviation costs a fresh run instead of resuming the
  old branch; work already committed on the blocked branch is not carried
  over. Dependants are archived before the blocked task, because Hermes
  treats an archived parent as finished and would otherwise start them
  (`hermes_cli/kanban_db.py:2062-2067`). If the checkout is
  ever moved off `dev`, new task branches start from the wrong commit until
  it is moved back; the reviewer then blocks at merge time, after the
  developer run has been spent.
- **Next steps** — Owner: Task 8 Step 5 checks the worktree location and
  base on a live run; confirm it there. Task 9 Step 4 ends with "drop the
  task", so the replacement path is not exercised by the plan; answer with a
  real decision once to see it work.
- **Why this needs review** — Approved verbally, logged for re-review. Both
  points rest on reading Hermes source, not on a live run.
- **Trade-off** — Simplicity and a fresh, correct base, against throwing
  away partial work on the blocked branch.
- **Alternatives — pros & cons**
  - *Replace the task (chosen)* — Pros: always sees the settled spec; one
    short list of PM steps. Cons: reruns from scratch; the PM must get the
    archive order and the new parent ids right.
  - *Unblock as the plan says* — Pros: matches the plan. Cons: the developer
    reruns against the old spec and plan.
  - *Developer merges `dev` on resume* — Pros: keeps partial work; also
    helps after a merge conflict. Cons: breaks "never merge"; the merge can
    conflict with nobody there to resolve it.
  - *PM creates the branch from `dev`* — Pros: base is right whatever is
    checked out. Cons: one more command for the PM to get right on every
    task, for a case the reviewer already catches.
