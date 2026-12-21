# Ship's "nothing committed after review" check

- **Decision** — Owner chose A on 2026-12-21: `/backroom:ship` passes the
  check when `git diff --name-only <Reviewed>..HEAD` lists nothing or only
  `docs/tasks/<slug>/review.md`.
- **Context** — Spec story 7.1 says the review's `Reviewed:` commit must be
  `HEAD`. Review records `Reviewed:` and then commits the report, so `HEAD`
  is always one commit later and the literal rule can never pass. The
  developer replaced it with the path rule above and logged it in
  `docs/superpowers/decisions/2026-12-21-ship-reviewed-commit-allows-report.md`.
  The reviewer blocked: the approved spec does not allow that change.
- **Options considered** — (A) the path rule as built; (B) only the single
  commit right after `Reviewed:` may exist, and it may touch only
  `review.md`; (C) review does not commit the report, so `Reviewed:` equals
  `HEAD` literally (the report stays uncommitted until ship commits it).
- **Reasoning** — A states the real intent (no code changed after review),
  survives a re-committed report, and is already built and tested.
- **Impact** — A: no rework. B: small code change, stricter. C: changes
  review and ship, and leaves an uncommitted file between commands.
- **Next steps** — Spec and ship rules updated; plan Task 6 adds a test for
  the rule; the blocked task is replaced.
- **Why this needs review** — The approved spec's rule cannot work; any fix
  changes an agreed public workflow.
- **Trade-off** — Simple and already built (A) against strictest (B).
- **Alternatives — pros & cons** — A: pro no rework, con allows several
  report-only commits. B: pro strict, con rework and breaks if the report is
  committed twice. C: pro literal spec, con an uncommitted file across
  commands.
