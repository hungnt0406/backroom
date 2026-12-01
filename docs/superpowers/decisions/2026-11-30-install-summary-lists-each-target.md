# The install summary lists each project by its target

- **Decision** — The final message prints, per project, the existing
  `<name>  board <name>  <path>` line for a `hermes` or `both` project, and
  `<name>  claude  <path>  start it with: backroom-claude <path>` for a `claude`
  or `both` project. The gateway note is printed only when the run had a Hermes
  part. The header reads `Projects, each Hermes project with its own bot and
  board:` when there is a Hermes part, else `Projects:`. The `claude` check for
  the superpowers fork (`.claude-plugin/plugin.json`) runs only when a Claude
  part is installed, as the `.opencode` check runs only for a Hermes part.

- **Context** — Task 9 asks for a list of each project with its target and gives
  one example line. It does not say what a `both` project prints, or the header
  when no project has a board. Existing tests match the Hermes line
  (`blog.*ablog`) and `Installed`.

- **Options considered** — (a) One line per project with a target column, which
  changes the Hermes line. (b) Keep the Hermes line and add the Claude line
  (chosen). (c) Print a Claude line only for claude-only projects.

- **Reasoning** — (b) keeps the output for Hermes-only installs the same except
  the words in the header and gateway note, and lets a `both` project show both
  ways in.

- **Impact** — Wording changed in two sentences of the final message for Hermes
  installs: "each Hermes project with its own bot and board" and "serves the
  Hermes projects". No test or doc quotes them.

- **Next steps** — Task 10 docs can quote the claude line.
