# A lock around every write to the dev checkout

- **Decision** — The reviewer takes a lock, the directory
  `<repo>/.git/backroom-merge.lock`, before its clean check and holds it
  through merge, tests and rollback. The PM takes the same lock while it
  writes and commits files. Before rolling back a failed merge the reviewer
  checks that `HEAD` is still its own merge commit, and blocks instead of
  resetting if it is not. This adds steps to the plan's reviewer text and a
  section to the plan's PM text. Approved by the owner on 2026-11-14.
- **Context** — The plan lets 2 tasks run at once, so two reviews can
  overlap. The review of Task 5 reproduced this in a throwaway repo:
  reviewer A merges, reviewer B merges while A's tests run, A's tests fail,
  A runs `git reset --hard ORIG_HEAD`. B's merge had overwritten
  `ORIG_HEAD`, so A's failed merge stayed on `dev` and B's approved merge
  was dropped. A re-review of the lock then showed the same rollback could
  still drop a PM commit made on `dev` during the merge, because the PM did
  not take the lock.
- **Options considered** — A Hermes per-profile cap of 1
  (`kanban.max_in_progress_per_profile`); the lock; leaving the plan as it
  was and recording the risk.
- **Reasoning** — The owner wants independent tasks to keep running in
  parallel. The cap is one number for every profile, so it would also limit
  the developer to one run at a time. The lock makes only the short merge
  section wait. `mkdir` either creates the directory or fails, so two
  holders cannot both succeed, and a directory inside `.git` is not tracked,
  not a ref, and does not show in `git status` (checked).
- **Impact** — Reviews of different tasks still overlap; their merges queue.
  A review waits up to 10 minutes for the lock, then blocks. Known limits:
  - A reviewer or PM run that is killed while holding the lock leaves it
    behind. The next review blocks with the lock's path in the reason, and
    the owner must check no run is still merging and then `rmdir` it.
  - The lock is an instruction to a model, not something enforced. A run
    that skips it brings the original race back.
  - If the post-merge tests fail and leave untracked files in the repo,
    `reset --hard` does not remove them. The next review blocks with "repo
    checkout is not a clean dev". The owner chose to record this and not
    add a cleanup step. Backroom's own tests write only to `$TMPDIR`.
  - The reviewer text says to retry an `index.lock` error 3 times but not
    what to do after the third. This was already so in the plan.
- **Next steps** — Owner: watch the first split-mode run (Task 9 Step 1)
  for two reviews finishing close together and check `dev` holds both
  merges. If stale locks turn out to be common, revisit.
- **Why this needs review** — Approved verbally, logged for re-review. It
  guards against losing merged work, and it is instruction text that has
  not yet run on the live board.
- **Trade-off** — Keeping parallel work against the extra steps a model
  must follow exactly.
- **Alternatives — pros & cons**
  - *Lock (chosen)* — Pros: parallel development and review kept; closes
    the reproduced race. Cons: more steps to follow; a stale lock needs the
    owner.
  - *Per-profile cap of 1* — Pros: one installer line, enforced by Hermes.
    Cons: developer runs no longer overlap; does not cover PM commits.
  - *Leave as planned* — Pros: no change. Cons: in split mode an approved
    task can be marked done while missing from `dev`.
