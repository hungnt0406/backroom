# Which gateway serves the PM and runs the board

- **Decision** — The default profile's gateway serves `pm` and runs the
  board. `install.sh` sets `kanban.auto_decompose false`,
  `kanban.max_in_progress 2` and `kanban.failure_limit 2` on `default`
  instead of `pm`, and its final message says to restart the default
  gateway. The owner chose this on 2026-11-14. The plan had the limits on
  `pm` and told the owner to run `hermes -p pm gateway install`; both were
  wrong for this Hermes version.
- **Context** — The plan assumes the `pm` profile runs its own gateway and
  that board settings on `pm` govern the board. The review of Task 7 read
  the installed Hermes source (v0.23.1) and looked at this machine:
  - `hermes -p pm gateway install` (and `start`, `run`) is refused for a
    profile under `profiles/` unless it is forced or the profile sets
    `gateway.standalone: true`, which Hermes labels a temporary
    compatibility path (`hermes_cli/gateway.py:4195-4267`). The default
    profile's gateway is meant to serve named profiles too.
  - One dispatcher works every board on the machine. The first gateway to
    take `~/.hermes/kanban/.dispatcher.lock` gets it, and it reads
    `kanban.*` from its own profile's config
    (`gateway/kanban_watchers.py:226-255`). The default gateway is running
    (PID 41223 on 2026-11-14) and holds that lock.
  - So `kanban.max_in_progress 2`, `kanban.auto_decompose false` and
    `kanban.failure_limit 2` set on `pm` have no effect. The default
    profile has no concurrency cap set and `auto_decompose` defaults to
    true. `tests/check_install.sh` reads the `pm` values and would say
    `INSTALL OK` anyway. `kanban.auto_subscribe_on_create` and
    `agent.clarify_timeout` are read by the PM's own session, so those two
    are right where they are.
- **Options considered** — See the alternatives below.
- **Reasoning** — It is the arrangement this Hermes version is built for:
  one gateway, and limits that really apply. The other two options either
  rely on a path Hermes marks as temporary or leave the limits without
  effect.
- **Impact** — The `default` profile's config gains three `kanban.*` keys,
  and they apply to every board on this machine, not only `backroom`:
  at most 2 tasks running at once, a task blocked after 2 failed runs, no
  automatic decomposition. Hermes may also write
  `gateway.multiplex_profiles: true` to `default` by itself when it starts
  serving `pm` (`hermes_cli/gateway_multiplex_mode.py:194-219`). The PM's
  bot token and allow-list stay in `profiles/pm/.env`; the gateway reads
  them from there (`gateway/run_adapters.py:1073-1098`) and picks up a new
  profile within about 30 seconds
  (`gateway/run_profile_reconcile.py:112-126`). The spec's FR-001 and
  FR-053, the plan's Task 8 Step 1 and `tests/check_install.sh` were
  changed to match. Restarting the default gateway interrupts the default
  profile's own bots for a moment.
- **Next steps** — Owner: run `install.sh`, then
  `hermes -p default gateway restart` (naming `default`, because a bare
  `hermes gateway restart` acts on whichever profile is active),
  then Task 8 Step 2 (say hello to the bot). If the PM does not answer,
  read the gateway log before anything else.
- **Why this needs review** — Approved verbally, logged for re-review. It
  changes a stated rule of the spec and settings on the owner's existing
  profile, and it rests on reading source, not on a live run.
- **Trade-off** — Leaving the owner's existing `default` profile untouched
  against using Hermes the way this version is built to be used.
- **Alternatives — pros & cons**
  - *Default gateway serves `pm`; set the three board settings on
    `default` (chosen)* — Pros: the supported arrangement; one gateway; limits
    really apply. Cons: changes `default` (three `kanban.*` keys), and the
    limits then apply to every board on this machine, not only `backroom`.
  - *`pm` as a standalone gateway (`gateway.standalone: true`), and
    `kanban.dispatch_in_gateway false` on `default` so that `pm`
    dispatches* — Pros: closest to the plan; board settings live on `pm`.
    Cons: still changes `default` (one key); uses a path Hermes calls
    temporary; other boards on this machine stop being dispatched by
    `default`.
  - *Force it (`gateway install --force`) and leave `default` alone* —
    Pros: no change to `default`. Cons: bypasses a guard; the default
    gateway still holds the dispatcher, so the limits still do not apply.
