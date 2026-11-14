# The developer is a Hermes profile that shells out to opencode

- **Decision** — `developer` is an ordinary Hermes profile whose only job is
  to run `opencode run` on a task and report the outcome to the board. The
  reviewer was first designed the same way and later moved into Hermes; see
  `2026-11-14-reviewer-in-hermes.md`.
- **Context** — Hermes has no built-in way to use an external coding CLI as a
  board worker. Its docs call this "not yet a paved path".
- **Options considered** — (1) A thin wrapper profile. (2) A Hermes plugin
  that replaces the dispatcher's spawn function so opencode is the worker
  directly. (3) Hermes talking to `opencode serve` or `opencode acp`.
- **Reasoning** — Option 1 needs no code beyond an instruction file and uses
  the board's existing claim, review and retry behaviour unchanged.
- **Impact** — Each task spends a few Hermes turns on the wrapper in addition
  to the opencode run. The handoff depends on opencode ending with a fixed
  outcome line; a missing line is treated as a failed run.
- **Next steps** — Trial the outcome-line handoff before building. Revisit
  option 2 if wrapper cost or flakiness becomes a problem.
- **Why this needs review** — Approved verbally during design; logged for
  re-review. It shapes the developer side and is costly to change later.
- **Trade-off** — Build effort and simplicity against per-task cost and a
  text-based handoff.
- **Alternatives — pros & cons**
  - *Thin wrapper* — Pros: no custom code, uses the board as designed. Cons:
    extra model turns per task, outcome parsed from text.
  - *Spawn-function plugin* — Pros: no wrapper cost, exit code maps straight
    to the board. Cons: custom Python against an internal interface that can
    change with Hermes updates.
  - *opencode server* — Pros: sessions that persist across turns. Cons: most
    plumbing, and Hermes acting as a client is unconfirmed.
