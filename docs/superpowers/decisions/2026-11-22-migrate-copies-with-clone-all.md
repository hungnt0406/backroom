# Migration copies each profile with `--clone-all --clone-from`

- **Decision** — `install.sh --migrate` creates `pm-backroom`, `developer-backroom` and `reviewer-backroom` with `hermes profile create <new> --clone-all --clone-from <old> --no-alias`. The plan names `--clone-from` alone.
- **Context** — I ran `--help` and then each form in a throwaway `HERMES_HOME`. `--clone-from` alone copies `config.yaml`, `.env`, `SOUL.md` and skills, but not memories. The plan's story needs the old PM's memory in `pm-backroom` (story 3, scenario 1; SC-003).
- **Options considered** — (a) `--clone-from` only, as the plan says: memory is lost. (b) `--clone-all --clone-from`: memory, skills, config and `.env` (without Telegram settings) are copied. (c) `hermes profile export` then `import --name`: keeps chat history too, but leaves out `.env`, so other keys such as a GitHub login would be lost.
- **Reasoning** — (b) is Hermes' own full copy, keeps everything the spec lists except chat history, and still takes the `--clone-from` option the plan names. The bot token comes from the old pm's `.env` through `install_project`, as the plan says.
- **Impact** — Memory and `.env` keys carry over. Chat history does not (see the need-review record). The old profiles are untouched.
- **Next steps** — None. The owner decides about chat history in `docs/superpowers/need-review/2026-11-22-migrate-chat-history-not-copied.md`.
