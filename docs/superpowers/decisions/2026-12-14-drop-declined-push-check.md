# Drop the "the command does not run" check from test_repo.sh

- **Decision** — Removed the `has claude-plugin/pm.md 'the command does not run'`
  line from `tests/test_repo.sh`. Task 11 did not list it, but it cannot stay.
- **Context** — That line checked the PM text that told the PM what to do when
  the owner declines the push approval prompt. Task 11 removes the prompt and
  the PM text about it (owner decision
  `docs/superpowers/need-review/2026-12-02-feature-push-without-prompt.md`), so
  the check asserted text that must no longer exist.
- **Options considered** — Keep the sentence in `pm.md` only to satisfy the
  check; or drop the check.
- **Reasoning** — A declined prompt cannot happen any more. Keeping dead text
  would contradict the new flow ("no question to the owner"). The surviving
  `as one plain command, by itself` check still pins the part that matters.
- **Impact** — One fewer static check. No behaviour change.
- **Next steps** — None.
