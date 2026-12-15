# /backroom:pm runs its project check without asking

- **Decision** — Option A, chosen by the owner on 2026-12-02: the
  `/backroom:pm` command's frontmatter allows only the read-only
  `backroom-project` script to run without a prompt. Spec story 2 scenario 4
  and FR-004, and plan Tasks 1 and 4, are updated. The probe (task `t_19a84296`,
  record `docs/superpowers/decisions/2026-12-02-claude-plugin-probe.md`) found
  that the `/backroom:pm` command's inline project check runs in a default
  permission session only if the command's frontmatter allows it
  (`allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/bin/backroom-project:*)`). The
  probe record told Task 4 to add that line.
- **Context** — Spec story 2 scenario 4 says that under `/backroom:pm` Claude
  Code asks as it normally would, and nothing in the plugin turns permission
  prompts off. The reviewer blocked Task 1: the `allowed-tools` line is a new,
  narrow exception to that rule, not covered by the approved spec. The plan's
  own fallback, if inline shell does not run, is to have the PM run the script
  with the Bash tool, which asks the owner like any other command.
- **Options considered** — (A) allow only the read-only `backroom-project`
  script without a prompt, through `allowed-tools`; (B) no exception: the PM
  runs the script with the Bash tool, and the owner approves it once per
  session; (C) drop the check script and have the PM read the registry files
  itself (also asks, through the Read tool, for a path outside the repo).
- **Reasoning** — The script only reads Backroom's registry and targets files
  and prints a project name; it changes nothing. A keeps `/backroom:pm` to one
  step. B keeps the spec's rule exactly, at the cost of one extra prompt every
  time `/backroom:pm` starts.
- **Impact** — A: one more command that runs without a prompt, scoped to one
  read-only script inside the plugin. B: one prompt per session start. C: more
  instructions for the PM, and the same prompt as B.
- **Next steps** — The owner picks. The PM updates the spec (story 2 scenario 4)
  and the plan (Task 4 Step 3), archives tasks 1 to 6 and creates
  replacements; the new Task 1 also writes the full probe output into the
  record, as the reviewer asked.
- **Why this needs review** — Security: it changes which commands run without
  the owner's approval.
- **Trade-off** — One fewer prompt versus no exception at all to the owner's
  permission settings.
- **Alternatives — pros & cons**
  - A: pros: one step, no prompt; the exception is narrow and read-only.
    Cons: the spec's "nothing turns prompts off" gets an exception.
  - B: pros: no exception; the plan already has it as the fallback. Cons: one
    approval each time `/backroom:pm` starts.
  - C: pros: no script to allow. Cons: more PM instructions, the same prompt
    as B, and the check is easier for the model to get wrong.
