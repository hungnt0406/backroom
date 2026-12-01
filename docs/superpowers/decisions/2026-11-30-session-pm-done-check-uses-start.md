# Session PM: the DONE check uses a per-run start, not the task base

- **Decision** — In `claude-plugin/pm.md` step 5 the PM keeps two notes per
  task: `base:` (set once, used for reviewer diffs) and `start:` (set to the
  worktree's `HEAD` before every developer run, including retries after
  FAILED or CHANGES, replacing the previous value). A DONE answer is checked
  with `git log <start>..HEAD`.

- **Context** — The reviewer found that checking `<base>..HEAD` accepts a
  no-op retry: the first attempt's commit is still in the range, so the retry
  goes to review instead of `FAILED work was not committed`. Plan task 5 says
  `git log <start>..HEAD`.

- **Options considered** — Keep one `base:` and compare commit counts before
  and after each run; or add a second note `start:`.

- **Reasoning** — A second note follows the plan's wording and is the
  smallest change. The base stays fixed so `Base: <base>` in the reviewer
  prompt still covers the whole task.

- **Impact** — Prompt text only. Steps 2 to 4 are renumbered to 3 to 5.
  `tests/test_repo.sh` checks the `start:` note and that `<base>..HEAD` is
  no longer used for the DONE check.

- **Next steps** — None.
