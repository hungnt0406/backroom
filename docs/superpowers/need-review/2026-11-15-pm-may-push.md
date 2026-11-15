# The PM may promote dev to main and push, on the owner's approval

- **Decision** — The PM may fast-forward `main` to `dev`, push `main` and
  `dev`, run `install.sh` and schedule a gateway restart, once per explicit
  owner approval. The developer and reviewer still never push.
- **Context** — The owner asked for agents to do git operations once
  approved, and chose: PM only, promotion only, approval for each push, and
  the PM running the install and a scheduled restart.
- **Options considered** — Who pushes: the PM, the reviewer, or any agent.
  What is allowed: promotion only, promotion plus a `dev` push, or any named
  git operation. Approval: per push, standing, or given at spec time. Install:
  the owner or the PM. Restart: the owner, a scheduled restart, or an
  immediate restart.
- **Reasoning** — The PM is the only agent the owner talks to. A fixed command
  set can be tested, and approval per push keeps the owner looking at each
  promotion.
- **Impact** — Removes the "agents never push" guardrail for the PM, which is
  enforced by instruction only. An agent can now install its own changed
  instructions, once the owner approves. If a scheduled restart fails, the bot
  goes quiet.
- **Next steps** — The owner watches the first live promotion and confirms the
  restart came back.
- **Why this needs review** — Status: approved verbally, logged for re-review.
  The change is security-relevant and loosens a guardrail named in the v1 risk
  record.
- **Trade-off** — Convenience against a human in the loop at the terminal.
- **Alternatives — pros & cons**
  - *The reviewer pushes* — Pros: it already holds the merge. Cons: it works
    unattended, so nobody's approval is in the turn.
  - *Any agent pushes* — Pros: no hand-off. Cons: the widest loosening, and
    task text could trigger a push.
  - *Promotion only (chosen)* — Pros: two fixed commands, easy to test. Cons:
    other git work still needs the owner.
  - *Promotion plus a `dev` push* — Pros: the remote has `dev` between
    promotions. Cons: one more push path to guard.
  - *Any named git operation* — Pros: most flexible. Cons: cannot be checked
    by a fixed test, and it includes destructive operations.
  - *Approval per push (chosen)* — Pros: the owner sees each promotion. Cons:
    one message each time.
  - *Standing approval* — Pros: no interruptions. Cons: pushes happen without
    the owner looking, and a board event could start one.
  - *Approval at spec time* — Pros: one decision up front. Cons: it covers
    code that does not exist yet.
  - *The owner installs* — Pros: the owner reviews before instructions go
    live. Cons: needs a terminal; the owner must remember.
  - *The PM installs (chosen)* — Pros: one message does everything. Cons: an
    agent installs its own changed instructions.
  - *The owner restarts* — Pros: no detached job. Cons: needs a terminal.
  - *A scheduled restart (chosen)* — Pros: the result message goes out first,
    and the owner does nothing. Cons: if it fails the bot goes quiet.
  - *An immediate restart* — Pros: simple. Cons: it kills the PM's own turn
    before the result message is sent.
