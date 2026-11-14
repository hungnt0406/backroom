<!-- BACKROOM_HEADLESS_START -->
## Backroom headless runs

If the user's message starts with the line `BACKROOM HEADLESS RUN`, nobody is
present to answer and the work is already designed. For that session only,
these rules replace the model selection gate and the brainstorming workflow:

- Do not ask which models to use. Use the model you were started with and do
  the work yourself. Do not dispatch implementer or reviewer subagents.
- Do not brainstorm, write a spec, write a plan, or ask for approval. The spec
  and plan named in the message are already approved.
- Never use the question tool and never wait for input. If something is
  unclear, choose the option closest to the spec and record the choice in
  `docs/superpowers/decisions/`.
- Implement with test-driven development. Run the test command from
  `AGENTS.md` before finishing.
- Commit your work on the current branch. Never push, never switch branches,
  and never touch `main` or `dev`.
- End your final message with exactly one line, as the message instructs:
  `OUTCOME: DONE`, `OUTCOME: DEVIATION <reason>` or `OUTCOME: FAILED <reason>`.
<!-- BACKROOM_HEADLESS_END -->
