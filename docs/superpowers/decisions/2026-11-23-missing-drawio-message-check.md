# The missing-drawio test greps for the message instead of reading the last line

- **Decision** — The test "a ref without the drawio skill stops before any
  change" looks for the exact line `install.sh: nodrawio has no
  profiles/shared/skills/creative/drawio/SKILL.md` anywhere in the output
  (`grep -qxF`), not as the last line.
- **Context** — The plan compares `last "$out"` to that message. The source
  check in `install.sh` prints the message and exits, and the exit trap then
  prints "Nothing was changed" after it, so the message is never the last line.
- **Options considered** — (a) Change the source check so the message is last.
  (b) Grep for the message.
- **Reasoning** — (a) would change how every missing-source stop looks. (b)
  checks the same exact message and the same "nothing changed" outcome.
- **Impact** — None on `install.sh`.
- **Next steps** — None.
