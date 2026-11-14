# The reviewer runs in Hermes with sdlc-review, not in opencode

- **Decision** — The `reviewer` profile reviews work itself, inside Hermes,
  following the bundled `sdlc-review` skill on `gpt-6.1-sol`. It does not
  start opencode. Its instructions add a bar for what counts as a finding
  (from the OpenAI Codex review rubric) and two rules restated from
  BMAD-METHOD's code review.
- **Context** — The owner asked whether the reviewer was good enough and
  whether a better public one existed. The first design had the reviewer
  start opencode and report through a `VERDICT:` line, using a 12-line policy.
- **Options considered** — (1) Reviewer in Hermes with `sdlc-review`.
  (2) Reviewer in opencode with the same rules copied into its prompt.
  Sources compared on 2026-11-14: Hermes `sdlc-review`, the Codex rubric,
  BMAD `bmad-code-review`, superpowers `code-reviewer`, and wshobson's
  `code-reviewer`. Claude Code's `code-review` plugin was not read.
- **Reasoning** — `sdlc-review` was written for the board's review column and
  uses its approve, request-changes and block actions directly, so option 1
  removes a wrapper and the text parsing. No public reviewer was better taken
  whole; the gain comes from combining three sets of rules.
- **Impact** — Review quality now depends on Hermes' own tools, not
  opencode's. The reviewer's instructions combine three sources and will not
  pick up their upstream changes. The stricter bar for findings means fewer
  rejections, and so a higher chance that a minor problem reaches `dev`.
- **Next steps** — Confirm Hermes can run the profile on `gpt-6.1-sol`. Run
  the planted-bug test in the spec. Fall back to option 2 if either fails.
- **Why this needs review** — Approved verbally during design; logged for
  re-review. The comparison was made by reading files, not by running each
  reviewer on real changes.
- **Trade-off** — Fewer parts and native board actions against keeping all
  code-facing work inside opencode.
- **Alternatives — pros & cons**
  - *Reviewer in Hermes* — Pros: no wrapper, no verdict parsing, built for the
    board. Cons: a second agent runtime touches the code; untested on this
    model.
  - *Reviewer in opencode* — Pros: same tools and config as the developer.
    Cons: extra layer, verdict read from text, `sdlc-review` rules have to be
    re-expressed for a different tool set.
