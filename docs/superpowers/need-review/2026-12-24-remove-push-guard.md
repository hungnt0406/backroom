# Remove the push guard with the Claude Code PM

- **Decision** — The plugin's push guard hook is deleted together with the PM session. Nothing in Backroom replaces it.
- **Context** — The Claude Code PM is being removed because the kit covers its work. The first design kept the guard; the owner asked for it to go too.
- **Options considered** — Keep the guard without its `--open-pr` form; delete it.
- **Reasoning** — The owner's choice. The guard also blocked harmless commands that only mention `push`, and was never a sandbox.
- **Impact** — Less code and no false blocks. Risk: in Claude Code, only the kit's written rules and GitHub branch protection stop a push to `main` or `dev`, or a force push. Headless Telegram runs still cannot push.
- **Next steps** — The owner checks that branch protection is on for `main` and `dev` in each project.
- **Why this needs review** — Security risk; approved verbally, logged for re-review.
- **Trade-off** — Simplicity against a safety net for agent mistakes.
- **Alternatives — pros & cons**
  - *Keep the guard*: pro, blocks most accidental bad pushes; con, more code and false blocks, and it can be bypassed.
  - *Delete it*: pro, simplest; con, a repo without branch protection has no hard stop.
