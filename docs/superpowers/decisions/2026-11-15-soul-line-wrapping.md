# Keep checked phrases on one line in the PM SOUL.md

- **Decision** — In the `## Promoting dev to main` section of
  `profiles/pm/SOUL.md`, line breaks are placed so that the phrases the tests
  check (`A turn the board woke you for is never approval`,
  `One approval allows one promotion`) each sit on a single line. The wording
  is the plan's, word for word.
- **Context** — `tests/test_repo.sh` checks with `grep -qF`, which matches one
  line at a time. The plan's paragraph wrapped both phrases across lines, so
  its own tests could not pass as written.
- **Options considered** — (a) rewrap the SOUL.md text, (b) change the tests to
  search across lines, (c) reword the phrases.
- **Reasoning** — (a) changes layout only: no wording, no test semantics.
- **Impact** — A few SOUL.md lines are shorter or longer than the others.
  Markdown renders the same. A later reflow of the file could break the checks;
  the tests would then say so.
- **Next steps** — None.
