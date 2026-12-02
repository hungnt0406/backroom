# `--claude-scope none` is saved as a line

- **Decision** — `install.sh --claude-scope none` writes `<name> none` to
  `claude-scopes`, like any other scope. With no `--claude-scope`, the file is
  not touched. The "Claude Code plugin" step prints and runs only when a
  project of the run has `user` or `repo`.
- **Context** — The plan says `cs_set` runs "if `CSCOPE` is given" and that a
  project with no line is `none`. It does not say whether an explicit `none`
  writes a line.
- **Options considered** — (a) write the line for `none`; (b) delete the line
  for `none`.
- **Reasoning** — (a) is the plan's literal reading and the same as `tgt_set`.
  A `none` line and no line mean the same thing, so reading is unaffected.
- **Impact** — The file can hold `<name> none` lines. `none` still removes
  nothing from Claude Code, as the spec says.
- **Next steps** — None.
