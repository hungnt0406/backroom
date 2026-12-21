# backroom-kit-review runs opencode without --auto

- **Decision** — `backroom-kit-review` runs exactly
  `opencode run --dir <worktree> -m <model> "<prompt>"`, without the `--auto`
  flag that `bin/run-opencode.sh` passes to the developer.
- **Context** — FR-005 and the plan's Task 2 interface name the command
  without `--auto`. The developer runner uses it so headless edits are not
  held up by permission prompts.
- **Options considered** — follow the spec as written; add `--auto` like the
  developer runner.
- **Reasoning** — The reviewer must not edit code, so it has less need to
  auto-approve tools, and the spec names the command exactly. Adding a flag
  would change the documented interface.
- **Impact** — If the owner's opencode asks permission for `bash` in
  `opencode run`, a Break-it reviewer may be unable to run commands and
  return no verdict, which the script turns into `VERDICT: FAILED`. The
  review then is not PASS, so nothing ships by mistake.
- **Next steps** — The owner's e2e run with a real opencode shows whether
  `--auto` is needed; if so, add it in a follow-up change.
