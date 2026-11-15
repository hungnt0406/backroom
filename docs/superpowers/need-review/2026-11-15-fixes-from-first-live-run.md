# Fixes from the first live run

- **Decision** — Four changes, approved by the owner on 2026-11-15:
  1. After creating the tasks the PM sends one line ("Started: 1 task,
     single mode.") instead of `[SILENT]`, and uses `[SILENT]` only in
     turns the board starts. The spec's FR-040 and SC-002 now allow that
     line.
  2. `install.sh` sets `terminal.env_passthrough` on `pm` to
     `[BACKROOM_REPO, BACKROOM_OWNER_CHAT_ID]`, and the PM is told never to
     read or source its `.env`.
  3. `install.sh` sets `auxiliary.background_review.enabled false` on
     `pm`, `developer` and `reviewer` (new FR-054).
  4. The PM text gains two things it worked out for itself on the run: the
     mode question offers one choice ("Go as proposed"), and a file is
     drafted outside the repo and committed under the lock in one command.
     The PM's wait for the lock is cut to 4 tries per command, because its
     terminal stops a command after 180 seconds
     (`tools/terminal_tool.py:854`).
- **Context** — The first run through the live team (task `t_d59e0c22`)
  showed:
  - Hermes rejects `[SILENT]` when the owner's message started the turn and
    sends "The model returned only a silence marker..." instead
    (`gateway/run_turn.py:90-92`).
  - The gateway serves several profiles, so the PM's `.env` never enters
    the process environment and `BACKROOM_REPO` was empty in its shell. The
    PM worked around this by loading its whole `.env`, which also exposes
    the bot token to every command it runs. Hermes's own mechanism for
    this is a per-profile list of names to forward
    (`tools/env_passthrough.py:162-180`).
  - After the turn, Hermes's self-improvement review patched the installed
    `writing-plans` skill and created a skill
    `devops/backroom-pm-board-ops` in the PM's profile, and told the owner
    so in a message.
- **Options considered** — For the silence: a confirmation line; leaving
  the warning. For the variables: the forwarding list; letting the PM read
  `.env`; writing the two values into the PM text at install time. For
  self-improvement: off; on.
- **Reasoning** — A line the PM chooses is better than a warning the owner
  cannot act on. The forwarding list passes two names and keeps the token
  out of the shell. With self-improvement on, the live profiles stop
  matching what `main` installs, which is the rule the installer exists to
  keep (FR-052), and each change costs the owner a message.
- **Impact** — The owner gets one more message per feature. The PM's shell
  can see the repo path and the owner's user ID, not the token. The agents
  no longer learn from their runs by themselves; useful lessons have to be
  written into the repo. Left as they are:
  - The skill `devops/backroom-pm-board-ops` that Hermes created is still
    in the PM's profile and still tells it to source `.env`. The installer
    does not remove it. The patch to `writing-plans` is overwritten by the
    next install.
  - Finished task worktrees are not removed.
  - A PM or reviewer command that is killed after taking the lock leaves
    the lock behind; the next writer then reports the stuck lock's path.
  - Hermes's curator may archive the created skill after 30 unused days.
    It does not touch the two copied skills.
  - Developer and reviewer may have the same empty-variable problem for
    names of their own; they use only `HERMES_KANBAN_*`, which Hermes sets.
- **Next steps** — Owner: delete the created skill
  (`rm -r ~/.hermes/profiles/pm/skills/devops/backroom-pm-board-ops`),
  promote, reinstall, restart the gateway, and repeat a small run.
- **Why this needs review** — Approved verbally, logged for re-review. It
  changes a success criterion and switches off a Hermes feature, and the
  forwarding list is read from source, not yet seen working.
- **Trade-off** — A predictable team that changes only through the repo,
  against one that improves itself between runs.
- **Alternatives — pros & cons**
  - *Self-improvement off (chosen)* — Pros: live profiles match `main`; no
    extra messages. Cons: lessons must be moved into the repo by hand.
  - *Self-improvement on* — Pros: the PM's recipes were sensible. Cons:
    unreviewed changes to instructions; this one exposed the token.
  - *Forwarding list (chosen)* — Pros: two names only. Cons: untested live.
  - *PM reads `.env`* — Pros: already works. Cons: token in reach of every
    command.
