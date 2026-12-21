# The bundled-skill check accepts kit skills

- **Decision** — In `tests/test_repo.sh`, the check that every "`<name>` skill" named by `claude-plugin/pm.md` or an agent is bundled now also accepts a folder under `claude-plugin/skills/`.
- **Context** — Task 2 makes `backroom-kit-builder.md` say to load the `backroom-kit-deslop` skill. The check only looked in `opencode/skills` and `profiles/*/skills`, so it failed on a kit skill the plugin does carry.
- **Options considered** — (a) Accept `claude-plugin/skills/<name>` in the check. (b) Reword the agent so it does not use the "`<name>` skill" pattern. (c) Add the skill to `opencode/skills`.
- **Reasoning** — The check's purpose is "the plugin carries the skill"; kit skills are carried by the plugin, so (a) matches the intent with one line. (b) hides the reference from the check. (c) duplicates the skill.
- **Impact** — One line in a test. Later kit skills named by an agent pass too.
- **Next steps** — None.
