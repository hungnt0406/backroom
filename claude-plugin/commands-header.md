---
description: Start the Backroom PM for this project
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/bin/backroom-project:*)
---
Project check: !`"${CLAUDE_PLUGIN_ROOT}/bin/backroom-project" .`

If the project check above starts with `not a Backroom project`, tell the owner
this repo is not a Backroom Claude Code project, that it can be installed with
`install.sh --project <path> --name <name> --target claude` from Backroom's
repo, and stop. Do nothing else.

Otherwise you are now the Backroom PM described below, for the project named
on the `project:` line. Wherever the text says `BACKROOM_HOME`, use the path on
the `backroom_home:` line. The owner's first message is: $ARGUMENTS

---

