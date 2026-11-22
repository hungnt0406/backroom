# Developer hardening fixes

- **Decision** — Five changes to the developer, made in an owner session
  with Claude Code on `feature/developer-hardening`:
  1. The DONE check is `log <start>..HEAD`, where `<start>` is HEAD just
     before each run, instead of `<base>..HEAD`.
  2. `bin/run-opencode.sh` ignores `OUTCOME:` lines that still contain
     `<reason>`, and the prompt template is rewrapped so no line starts with
     `OUTCOME:`.
  3. The runner is always started with `background=true` and polled.
  4. The prompt file is named from the task id, falling back to the id
     `kanban_show()` printed.
  5. The retry after a failure tells opencode why the first run failed and
     that it may have left uncommitted changes.
- **Context** — The owner asked for the developer's caveats and for public
  developer skills to learn from. Findings:
  1. On a returned task, `<base>..HEAD` already holds the first attempt's
     commits, so a fix run that commits nothing still passed the check.
  2. The prompt line `OUTCOME: DEVIATION <reason> or OUTCOME: FAILED
     <reason>.` matches the runner's pattern (checked with `grep -E`). If it
     is echoed into the log and opencode ends without an outcome, that line
     becomes the result.
  3. The old text said "give the command a timeout that long" (two hours),
     but the Hermes terminal stops a foreground command after 180 s
     (`need-review/2026-11-15-fixes-from-first-live-run.md`).
  4. `$HERMES_KANBAN_TASK` was seen empty on `t_4b99f10f`
     (`decisions/2026-11-14-failure-run-results.md`). With two tasks running
     at once, both would write `backroom-prompt-.txt`.
  5. A retry got the same prompt and started on whatever the failed run
     left behind.
- **Options considered** — For 2: parse `--format json` and read only the
  final message; filter placeholder lines; leave it. For 3: keep "foreground
  or background"; always background. For 5: have the developer reset the
  worktree; tell opencode in the prompt.
- **Reasoning** — Each fix is a few lines and keeps the runner's interface.
  JSON parsing would be more robust but is a bigger change, so it is listed
  for the owner instead. Resetting the worktree would make the developer
  change files, which it never does. The background-and-poll pattern is the
  one Hermes' public `autonomous-ai-agents/opencode` skill documents.
- **Impact** — A returned task can no longer reach review without a new
  commit. The runner rejects a real outcome whose reason contains
  `<reason>`, which a real reason should never do. The developer's
  instructions are longer by about 20 lines. No plan file was written; the
  spec is `specs/2026-11-22-developer-hardening-design.md`.
- **Next steps** — Owner: review the branch, push it and open a pull
  request to `dev` if it is wanted, then promote and run `install.sh` so the
  live `developer-<project>` profiles get it.
