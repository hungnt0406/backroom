# INSTALL.md stop table lists the installer's messages as they are

- **Decision** — The stop table in `INSTALL.md` has one row per message the
  installer can end with, including the two `set TELEGRAM_...` messages from
  `${VAR:?}` and the `exists and is not a folder` stop added in Task 3. It
  also tells the agent never to edit `opencode.json` and to run `loginctl
  enable-linger` never itself. The `check_install.sh` "only one file" check
  counts the distinct files among `$INSTR`, `$OC/AGENTS.md` and
  `$OC/instructions.md` that hold the section.
- **Context** — The plan lists seven stop kinds. The installer, as built in
  Tasks 2-4, has a few more, and the two Telegram messages do not use the
  `install.sh: <cause>. <action>.` form.
- **Options considered** — (a) only the plan's seven rows, (b) one row per real
  message.
- **Reasoning** — An agent that meets an unlisted message has no instruction;
  (b) costs a few lines. The `check_install.sh` file count is robust when
  `OPENCODE_INSTRUCTIONS` points at a third file.
- **Impact** — `INSTALL.md` must be updated when a stop message changes.
- **Next steps** — Reviewer checks the table against `install.sh`.
