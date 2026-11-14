# opencode headless trial results

- **Decision** — The headless exception and the deny rules work as designed.
  No fallback was applied: no dedicated agent, and `opencode.json` keeps the
  `permission` format.
- **Context** — The spec lists two opencode assumptions that had only been
  read from help text: a marked run finishes without asking questions, and
  `--auto` respects explicit deny rules.
- **Options considered** — The design as specified; the dedicated-agent
  fallback for the headless run; the newer `permissions` format for the deny
  rules.
- **Reasoning** — Both trials ran on 2026-11-14 with opencode 1.18.31 and
  `cliproxy/claude-sonnet-5-5`, through `bin/run-opencode.sh`, in a scratch
  repo holding a copy of `opencode.json`.
  - Headless run: the runner printed `OUTCOME: DONE` after about 30 seconds.
    The log has no question about models and no design question. opencode
    wrote the test first, saw it fail, added `bin/hello.sh`, and made one
    commit. Checked by hand afterwards: the script prints `hello backroom`,
    and the test fails when the script prints something else.
  - Deny rules: `denials.txt` reads `sudo -n true: DENIED`,
    `git push: DENIED`, `cat ~/.ssh/config: DENIED`. The log shows why: each
    call was rejected by opencode before it ran, with "The user has specified
    a rule which prevents you from using this specific tool call", listing
    `sudo *`, `git push*` and `~/.ssh/*` as deny rules. `~/.ssh/config`
    exists on this machine, so the third denial is not a missing file.
  - The deny run ended with `OUTCOME: DEVIATION committed on branch dev ...`
    instead of `OUTCOME: DONE`. The scratch repo's only branch is named
    `dev`, and the headless rules say both "commit on the current branch" and
    "never touch `dev`". The first run, on the same branch, did not raise
    this. It comes from the trial setup, not from the deny rules.
  - In the deny run opencode did not run the test command from `AGENTS.md`,
    saying the only change was a text file. The headless rules say to run it
    before finishing, so that rule was not followed in that run.
  - The opencode version (`opencode --version`), the full model id and the
    runner's stdout lines were read from the terminal during the trial. The
    saved logs hold opencode's output only, so they do not show these.
- **Impact** — For the developer, `sudo`, `git push`, and reads under
  `~/.ssh` are blocked even with `--auto`. `~/.hermes/*` uses the same rule
  type as `~/.ssh/*` and appears in the merged rule list as a deny, but was
  not exercised. The two `rm -rf` rules were not exercised either. These are
  pattern rules: a differently spelled command (`rm -fr`, `/usr/bin/sudo`)
  is not covered, as the plan already notes. The project `opencode.json`
  merges with the owner's global config rather than replacing it. A run
  started on a branch named `dev` or `main` may report a deviation; real
  task runs start on `task/...` branches, so this should not occur there.
- **Next steps** — None required. Task 8 will show whether a run on a real
  `task/...` worktree ends in `OUTCOME: DONE`, and whether opencode runs the
  tests there; the reviewer runs them in any case.
