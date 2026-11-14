# The PM uses superpowers, with spec-kit's spec format and question rules

- **Decision** — The PM follows superpowers `brainstorming` and
  `writing-plans`. Its spec format and its question rules are adapted from
  GitHub's spec-kit, with the question limit raised to 10. The task-count
  target (10 or fewer per plan) is from ccpm.
- **Context** — The owner asked for the best public PM agent skill to be
  chosen and adopted.
- **Options considered** — superpowers, spec-kit, OpenSpec, BMAD-METHOD's PM
  agent, ccpm, and deanpeters/Product-Manager-Skills. Each one's PM files were
  read on 2026-11-14.
- **Reasoning** — superpowers is the only one that fits without replacing
  something already in place: it is installed for opencode, ships a Hermes
  tool mapping, and uses the `docs/superpowers/` layout. spec-kit has the
  strongest spec format and question discipline, and both are plain text that
  can be copied. The others need their own scripts, CLI or tracker.
- **Impact** — The PM's instructions combine three sources, so upstream
  updates to spec-kit or ccpm are not picked up automatically.
- **Next steps** — Copy the two skills from the superpowers fork into the
  `pm` profile and confirm they load. Revisit the 10-question limit after the first few features.
- **Why this needs review** — Approved verbally during design; logged for
  re-review. The comparison was made by reading files, not by running each
  system.
- **Trade-off** — Fit with the existing setup against adopting one system
  whole.
- **Alternatives — pros & cons**
  - *spec-kit whole* — Pros: most rigorous specs, widely used. Cons: its
    scripts, branch numbering and commands overlap with the Hermes board.
  - *ccpm whole* — Pros: closest in shape (plan, tasks, parallel agents in
    worktrees). Cons: tracks work in GitHub Issues, duplicating the board.
  - *BMAD PM agent* — Pros: complete method with many document templates.
    Cons: cannot run without BMAD's scripts and other agents.
  - *OpenSpec* — Pros: good for changes to existing code. Cons: needs its own
    CLI and folder structure.
