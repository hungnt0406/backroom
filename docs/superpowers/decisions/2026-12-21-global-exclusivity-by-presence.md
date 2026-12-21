# --global exclusivity checks which options were given, not their values

- **Decision** — `install.sh` sets `others=1` whenever `--project`, `--name` or `--target` is parsed, whatever its value, and `--global` stops with `--global takes no other option` when `others` or `migrate` is set. The `--migrate` check is left as it was.
- **Context** — Review found `--global --target ''` and `--global --project '' --name ''` passed the old check (`-z "$P_PATH$P_NAME$TARGET"`) and went on to install the global plugin, breaking story 1.3 / FR-001.
- **Options considered** — (a) a presence flag set in the parser; (b) separate "seen" flags per option; (c) rejecting empty values for every option.
- **Reasoning** — (a) is one variable and fixes the root cause where options are read. (b) adds state nothing else needs. (c) changes the behaviour of non-global modes, outside the finding.
- **Impact** — Any `--global` run with another option, empty or not, stops before any write. Four sandbox cases cover empty values in both argument orders.
- **Next steps** — None for `--global`. `--migrate --target ''` has the same value-based check; the reviewer asked to change nothing else, so it is left for the owner/reviewer to decide.
