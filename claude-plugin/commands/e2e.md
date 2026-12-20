---
description: Set up, extend or maintain end-to-end tests (optional, Backroom kit)
argument-hint: "[<slug> | maintain]"
---
# /backroom:e2e

Arguments: $ARGUMENTS

Optional: nothing else in the kit needs e2e. Load the `e2e-creation` skill with
the Skill tool and follow it exactly, in the mode the arguments pick:

- No arguments: setup, once per repo. Ends by adding `e2e: <command>` under
  `## Tests` in `AGENTS.md`.
- `<slug>`: one e2e test per acceptance scenario of
  `docs/tasks/<slug>/spec.md`, each seen failing once. Needs setup first: if
  `AGENTS.md` has no `e2e:` line, say so and run setup first only if the owner
  agrees.
- `maintain`: drift pass. Fix drift in the e2e files only; a broken app is
  reported, never hidden.

Commit on the current branch. Never push.
