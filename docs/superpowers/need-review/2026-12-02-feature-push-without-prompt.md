# Feature-branch pushes run without a prompt

- **Decision** — Chosen by the owner on 2026-12-02 ("skip it, agent should be
  able to push feature branch"). In a Backroom session the push guard gives
  no decision for the allowed forms (`git push -u origin <branch>`,
  `git push --set-upstream origin <branch>`, `git push origin <branch>`,
  `backroom-claude --open-pr <slug>`), so they run with no prompt in the
  launcher; in plain `claude` the owner's own permission settings decide.
  Every other push stays denied. When the final review approves, the PM runs
  `backroom-claude --open-pr <slug>` itself and sends the PR link. The
  interactive approval-prompt check (FR-015, part 1) is waived: there is no
  prompt left to check. Spec story 4, FR-005, FR-013, FR-015, SC-003; plan
  Task 11.
- **Context** — The owner's interactive check found the hook did not run from
  a plugin path with a space (fixed in Task 10). Rather than repeat the check,
  the owner chose to let agents push feature branches, as the Hermes reviewer
  already pushes and opens the PR after a final review.
- **Options considered** — (A) feature-branch pushes run with no prompt;
  (B) keep the approval prompt and redo the interactive check.
- **Reasoning** — Matches the Hermes flow, where agents push feature branches
  and the owner merges the PR. The deny side of the guard is unchanged, and
  Task 10's test runs the hook as Claude Code does, so a broken hook is caught.
- **Impact** — The owner is no longer asked before a feature branch is pushed
  or a PR opened from a session. Pushes to `main` and `dev` stay denied by the
  guard; GitHub branch protection on those branches (set by the owner) is the
  hard stop. Branch protection is on for backroom and typosucker `main` and
  `dev`, but "include administrators" is off, so a push with the owner's login
  could still bypass it.
- **Next steps** — Developer: Task 11. PM: then the final review.
- **Why this needs review** — Security: pushes reach GitHub with no human step.
- **Trade-off** — No interruptions versus a human check before each push.
- **Alternatives — pros & cons**
  - A: pros: hands-off, same as Hermes. Cons: a mistaken feature push is not
    caught by a human.
  - B: pros: a human sees each push. Cons: a prompt per push; the check still
    needs doing.
