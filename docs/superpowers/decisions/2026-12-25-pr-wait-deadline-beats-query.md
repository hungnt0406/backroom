# PR watcher: an exhausted deadline wins over `BLOCKER query`

- **Decision** — In `backroom-kit-pr-wait`, on every `gh` failure the watcher
  first checks the time left. At 0 or less it emits `TIMEOUT` (exit 5), even
  if this is the third failure in a row. Otherwise the third failure is
  `BLOCKER query`. The back-off sleep is capped at the time left, and the
  deadline is checked again after the sleep, before the next read.
- **Context** — The final review showed the retries ran past `--timeout`
  (`--timeout 1` returned after 3.24 s). The plan says `TIMEOUT` when the
  budget is exhausted and `BLOCKER query` when three failures happen within
  budget; it does not say which wins when both hold at once.
- **Options considered** — (1) Deadline first (chosen). (2) `query` first, then
  the deadline.
- **Reasoning** — "Within budget" reads as: a failure that arrives after the
  deadline is not within it. `TIMEOUT` makes `tend` wait again, which retries
  `gh`, and the 2 hour limit still bounds that loop.
- **Impact** — A run that fails 3 times only after the deadline reports
  `TIMEOUT`, not `query`. The next wait reports `query` if `gh` is still down.
- **Next steps** — Reviewer checks the failure path in the watcher's main loop.
- **Also** — Ship's handoff goes to tend's step 1, and tend's Start now says it
  sets the start time, rounds and the per-head check history, and reuses an
  open PR. This follows the plan's Task 7 step 4 exactly; no choice was made.
