# One diagram guide for every spec, with one accent colour

- **Decision** — The rules for spec diagrams are one shared skill,
  `profiles/shared/skills/creative/spec-diagrams/`. The kit, the Telegram PM
  and `/backroom:pm` follow it. Every spec has a concept picture, and spec
  diagrams use one accent colour for what is new.
- **Context** — `/backroom:design` never asked for diagrams, and the PM's
  rules began with architecture. The owner asked for visuals that make the
  concept easy to understand, and approved the accent colour.
- **Options considered** — the same rules written in each place; a guide in
  `templates/`; a guide inside the kit's design skill; a shared skill.
- **Reasoning** — `install.sh` copies shared skills into every profile and
  the plugin from the installed ref, so the guide always matches the prompt
  that names it. The first version, a file in the kit's skill that the PM read
  from `$BACKROOM_HOME`, could be missing when the checkout was older.
- **Impact** — Specs take a little longer to write. The docs diagrams in
  `docs/images/` stay greyscale. The developer, the reviewer and opencode get
  the skill too, and have no use for it. `claude-plugin/pm.md` changes here and
  `feature/remove-claude-pm` deletes it, so whichever merges second has one
  small conflict: delete the file.
- **Next steps** — The owner merges this branch and runs `install.sh`.
