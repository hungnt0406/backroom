# Ship's after-review test reads only that rule

- **Decision** — `tests/test_kit_files.sh` cuts the numbered rule that starts
  "Nothing was committed after the review" out of `ship.md` (up to the next
  numbered item, joined into one line) and checks that this text holds
  `git diff --name-only`, `docs/tasks/<slug>/review.md` and
  `/backroom:review <slug>`.
- **Context** — Plan task 6 asks for these strings "on" that rule. The rule
  spans four lines, and `/backroom:review` or `review.md` also appear
  elsewhere in the kit, so a whole-file grep would pass even if the rule lost
  them.
- **Options considered** — Grep the whole of `ship.md`; grep a single line;
  extract the rule's paragraph with `awk`.
- **Reasoning** — Only the paragraph check fails when the rule itself loses
  a piece, and it survives re-wrapping of the lines.
- **Impact** — Re-numbering or re-wording the rule's first sentence makes the
  test fail until the test is updated; that is intended.
- **Next steps** — None. The reviewer checks it with task 6.
