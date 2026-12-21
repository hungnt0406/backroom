# What install.sh prints after a global install

- **Decision** — After `--global`, the summary is `✓ Installed.` with no project list. Any run that does the Claude Code part while the marker exists (`--global`, no flags, or a `claude`/`both` project) adds the line `Claude Code plugin installed for every repo (/backroom:init to start)`.
- **Context** — The plan asks for `Installed` and that line for `--global`; it does not say what other runs print.
- **Options considered** — print the line only for `--global`; print it whenever the global plugin was refreshed; list registered projects after `--global` too.
- **Reasoning** — `--global` registers nothing, so a project list there would be noise. Every run that refreshes the global plugin should say it serves every repo, so the owner sees why a project got no repo install.
- **Impact** — A no-flags run on a global machine prints one extra line. No behaviour change.
- **Next steps** — None.
