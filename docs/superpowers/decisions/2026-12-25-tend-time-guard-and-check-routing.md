# Tend: 2 hour guard before every wait, and --check routed before shipping

- **Decision** — In `tend.md`, (1) step 1 handles `--check` with no open PR
  before the shipping fallback: it reports the state and stops, with no ship
  step, push or PR. (2) Step 3 checks the 2 hour limit before every wait, not
  only before a fix round, and caps each wait at the seconds left
  (`--timeout 540`, or fewer). `TIMEOUT`, reruns, pushes and dismissal-only
  passes all return to step 3, so all pass through the guard. Waits still do
  not count as fix rounds.
- **Context** — A reviewer found that `--check` could push and open a PR
  (FR-017 forbids it), and that a PR pending forever looped on `TIMEOUT`
  beyond 2 hours (FR-014).
- **Options considered** — For the time limit: (1) guard at the top of step 3
  plus a capped timeout (chosen); (2) guard only, so a wait may overrun by up
  to 540 s; (3) a guard in every path that returns to step 3.
- **Reasoning** — Every path already goes back to step 3, so one guard there
  covers them all and cannot be forgotten by a new path. Capping the wait
  makes 2 hours a hard bound; the watcher already takes any `--timeout`.
  For `--check`, putting the rule above the fallback is the smallest change
  that keeps the read-only promise.
- **Impact** — A PR waiting past 2 hours stops with a report instead of
  looping. The dismissal-only decision's claim that 2 hours bounds that loop
  is now true. Tests in `tests/test_kit_files.sh` check the order of the
  `--check` rule and the guard, and the `TIMEOUT` row.
- **Next steps** — Reviewer re-checks steps 1 and 3 of `tend.md`.
