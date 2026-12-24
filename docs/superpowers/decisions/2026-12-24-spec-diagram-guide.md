# One diagram guide for every spec, with one accent colour

- **Decision** — The rules for spec diagrams live in
  `claude-plugin/skills/backroom-kit-design/diagrams.md`. The kit and the
  Telegram PM both follow it. Every spec has a concept picture, and spec
  diagrams use one accent colour for what is new.
- **Context** — `/backroom:design` never asked for diagrams, and the PM's
  rules began with architecture. The owner asked for visuals that make the
  concept easy to understand, and approved the accent colour.
- **Options considered** — the same rules written in each place; a guide in
  `templates/`; a guide inside the kit's design skill.
- **Reasoning** — The plugin ships whole skill folders but not `templates/`,
  and the PM can read any file in `$BACKROOM_HOME`, so the skill folder is the
  one place both can reach.
- **Impact** — Specs take a little longer to write. The docs diagrams in
  `docs/images/` stay greyscale. `claude-plugin/pm.md` is unchanged, because
  `feature/remove-claude-pm` deletes it; until then it still says greyscale.
- **Next steps** — The owner merges this branch and runs `install.sh`.
