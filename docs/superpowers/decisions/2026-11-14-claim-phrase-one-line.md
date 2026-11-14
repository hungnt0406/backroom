# "A claim is not evidence" kept on one line

- **Decision** — In `profiles/reviewer/SOUL.md`, the sentence containing
  "A claim is not evidence" is wrapped differently from the plan so that the
  phrase sits on one line. No word was changed.
- **Context** — The plan's reviewer text breaks the line between "A claim
  is" and "not evidence". The plan's own check,
  `has profiles/reviewer/SOUL.md 'A claim is not evidence'`, matches within
  a single line, so it failed against the plan's own text.
- **Options considered** — Rewrap the sentence; change the check to a
  shorter phrase.
- **Reasoning** — Rewrapping keeps both the wording and the check exactly
  as the plan gives them.
- **Impact** — None on behaviour. The first Task 5 commit (`0938f0b`) went
  in with this check failing, because the commit was chained after a filter
  instead of the test's exit status; `2aaf74a` fixed it.
- **Next steps** — None.
