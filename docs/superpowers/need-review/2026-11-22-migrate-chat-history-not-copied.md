# Migration does not copy the old PM's chat history

- **Decision** — `install.sh --migrate` copies the old profiles with `hermes profile create --clone-all --clone-from`. That copies memory, skills, config and `.env`, but Hermes leaves each profile's session history behind. `pm-backroom` starts with no past conversations. The old `pm` keeps them.
- **Context** — FR-023 says the copy includes "memories, sessions and skills". Hermes' own copy excludes "per-profile history" (the `sessions` folder is created empty in the copy; checked in a throwaway `HERMES_HOME`). The acceptance scenario and SC-003 name the memory, bot token, owner id and models, not chat history.
- **Options considered** — (a) `--clone-all`: no history, keeps `.env`. (b) `hermes profile export` and `import --name`: keeps history, but the archive has no `.env`, so provider and GitHub keys on the old profiles would be lost. (c) `--clone-all`, then copy the `sessions` folder by hand: sessions may be indexed by a database outside that folder, and copying it is a guess about Hermes internals.
- **Reasoning** — (a) keeps what the acceptance scenarios need, uses only Hermes' own commands and leaves nothing half-copied. (b) and (c) risk worse breakage than a shorter chat context.
- **Impact** — After migration the PM remembers what it saved to memory, but not the text of earlier chats. The old pm stays as a backup and still holds them.
- **Next steps** — Owner: say if chat history must move. If so, the owner or PM decides between (b) and (c), and Task 4's copy step changes.
- **Why this needs review** — The spec text (FR-023) names sessions; the implementation does not meet that word, because Hermes' copy cannot.
- **Trade-off** — Keeping the whole chat history against keeping `.env` keys and relying only on Hermes' supported commands.
- **Alternatives — pros & cons**
  - `--clone-all` (chosen) — Pros: supported, keeps `.env` and memory, simple. Cons: no chat history.
  - Export and import — Pros: keeps history. Cons: drops `.env`; the old profile's keys must be copied by hand.
  - `--clone-all` plus copying `sessions` — Pros: may keep history. Cons: guesses at Hermes internals; can leave a broken session index.
