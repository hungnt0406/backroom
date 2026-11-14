# Which gateway serves the PM and runs the board

- **Decision** — None yet. Task 7 Step 8 (running `install.sh` for real) is
  on hold until the owner chooses. `install.sh` still sets the board limits
  on the `pm` profile and still prints `hermes -p pm gateway install &&
  hermes -p pm gateway start`, exactly as the plan has them, and both are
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
- **Reasoning** — Not chosen. Every option either changes the `default`
  profile, which the spec says is left alone (FR-001), or relies on a path
  Hermes marks as temporary.
- **Impact** — Until this is settled, running the installer gives a PM that
  may not start as instructed, a board with no limit of 2 running tasks
  (FR-053), and automatic task decomposition left on. Nothing in Tasks 1 to
  6 depends on the choice.
- **Next steps** — Owner: choose an option. Then: change the settings lines
  and the final message in `install.sh`, point `tests/check_install.sh` at
  the profile that really dispatches, update the spec's FR-001 if `default`
  is touched, and rewrite Task 8 Step 1 to match.
- **Why this needs review** — Hard to reverse once the live profiles exist,
  it changes a stated rule of the spec, and it rests on reading source, not
  on a live run.
- **Trade-off** — Leaving the owner's existing `default` profile untouched
  against using Hermes the way this version is built to be used.
- **Alternatives — pros & cons**
  - *Default gateway serves `pm`; set the three board settings on
    `default`* — Pros: the supported arrangement; one gateway; limits
    really apply. Cons: changes `default` (three `kanban.*` keys), and the
    limits then apply to every board on this machine, not only `backroom`.
    How the default gateway picks up the PM's bot token must be confirmed.
  - *`pm` as a standalone gateway (`gateway.standalone: true`), and
    `kanban.dispatch_in_gateway false` on `default` so that `pm`
    dispatches* — Pros: closest to the plan; board settings live on `pm`.
    Cons: still changes `default` (one key); uses a path Hermes calls
    temporary; other boards on this machine stop being dispatched by
    `default`.
  - *Force it (`gateway install --force`) and leave `default` alone* —
    Pros: no change to `default`. Cons: bypasses a guard; the default
    gateway still holds the dispatcher, so the limits still do not apply.
