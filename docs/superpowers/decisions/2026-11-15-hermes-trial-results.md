# Hermes trial results

- **Decision** — The Hermes side works end to end, with four corrections
  made afterwards (see
  `docs/superpowers/need-review/2026-11-15-fixes-from-first-live-run.md`).
  One row is still untested: the 180-second timeout.
- **Context** — The spec lists Hermes assumptions that had only been read
  from source and help text. On 2026-11-15 the owner asked the PM on
  Telegram for `bin/version.sh` printing `backroom 1.0`, with a test. This
  records what each assumption did on that run (task `t_d59e0c22`).
- **Options considered** — For each row, the design as specified or the
  fallback in the spec's "to confirm" table.
- **Reasoning** — One line per row with what was observed:
  - Telegram without a public address: works, in polling mode. The PM
    answered the owner. A first attempt answered "Unauthorized" because the
    gateway had been started from a shell that still exported
    `TELEGRAM_BOT_TOKEN`; Hermes took that as the default profile's token
    and refused the PM's as a duplicate. Restarting from a clean shell
    fixed it. A second Telegram account was not tried.
  - 180-second timeout: not tested. The owner tapped "Go as proposed" on
    the mode question, so the PM started at once.
  - Wake without messaging the owner: works. The "handed off for review"
    event at 14:45:10 woke the PM, its `[SILENT]` reply was suppressed, and
    the completion event at 14:47:20 produced the one summary. Between the
    mode question and the summary the owner still received 2 messages that
    were not intended: a Hermes warning at 14:43:38, because the PM replied
    `[SILENT]` in a turn the owner's message had started, and a
    "Self-improvement review" note at 14:44.
  - Worktree location and starting branch:
    `.worktrees/task/version-script` on branch `task/version-script`, cut
    from `d576369`, the `dev` commit holding the spec and plan. Hermes
    created it, not the developer. It is still there after the task
    finished.
  - One dispatcher: one developer run and one review run, no diagnostics.
    The default profile's gateway holds the dispatcher and logged
    `max_in_progress=2`.
  - Reviewer on `gpt-6.1-sol`: works. The review took about a minute,
    approved, and listed evidence for each requirement.
  - PM changing the reviewer model by command: the model was
    `gpt-6.1-sol` before and after, so this run does not show a change.
  - Not in the table, seen on this run: the developer's opencode ran under
    Hermes and used the owner's `test-driven-development` skill (other
    plugins were not checked), wrote the test first,
    asked nothing, and ended with `OUTCOME: DONE` in about a minute.
    `BACKROOM_REPO` was empty in the PM's shell.
- **Impact** — The feature is merged into `dev` as `69eabdf`;
  `bash bin/version.sh` prints `backroom 1.0`; `bash tests/run.sh` prints
  `ALL PASSED`; `main` did not move (SC-004). SC-001 held on this run, with the owner
  tapping a button on the model question rather than leaving it. SC-002 was not
  met on this run (2 extra messages) and has been reworded to allow one
  confirmation line.
- **Next steps** — Owner: promote `dev` to `main`, run `install.sh`, restart
  the default gateway, then ask for another tiny feature and leave the mode
  question unanswered, to measure the timeout and count the messages.
