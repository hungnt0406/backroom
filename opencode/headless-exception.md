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
- Hold the quality floor from the `constraint-driven-development` skill: load
  it, and apply only its Floor and its "Guard the bar itself" checks to every
  line you add or remove. To get to green, never add a suppression comment,
  never skip, delete or weaken a test, never leave a stub or an empty catch,
  and never commit a secret. Do not run that skill's interview, and do not
  create `CONSTRAINTS.md` or edit `AGENTS.md` unless the plan says to. If the
  repo has a `CONSTRAINTS.md`, follow it and never weaken it.
- If the tests can pass only by breaking that floor, or they fail for a
  reason the plan does not cover, do not work around it. Write a need-review
  record and end with `OUTCOME: DEVIATION <the failing check and why>`.
- Commit your work on the current branch. Never push, never switch branches,
  and never touch `main` or `dev`.
- End your final message with exactly one line, as the message instructs:
  `OUTCOME: DONE`, `OUTCOME: DEVIATION <reason>` or `OUTCOME: FAILED <reason>`.
<!-- BACKROOM_HEADLESS_END -->
