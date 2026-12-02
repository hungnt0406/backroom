# The push guard is an allowlist of exact safe push forms

- **Decision** — Option A, chosen by the owner on 2026-12-02. In a Backroom
  session the push guard asks only for a command that is exactly one of:
  `git push -u origin <branch>`, `git push --set-upstream origin <branch>`,
  `git push origin <branch>` (plain branch name, not `main`, `dev` or `HEAD`,
  no `remote.origin.push` setting), `git push` (on a feature branch whose
  upstream is unset or the same name on origin, with `push.default` unset,
  `simple` or `current`), or `backroom-claude --open-pr <slug>`. Every other
  command holding a push is denied. Spec story 4 scenario 2c and FR-005;
  plan Task 7.
- **Context** — The final review (`t_0cf63d3a`) found two more pushes of `main`
  the guard only asked about: a variable as the target
  (`b=main; git push origin "$b"`) and a branch switch before the push
  (`git checkout main && git push origin`). It was the fifth finding of this
  kind (after a comment, `--repo=`, a line continuation and `git -C`). A deny
  list of risky shapes cannot be complete for shell text.
- **Options considered** — (A) allowlist of exact safe forms; (B) add the two
  new shapes to the deny list; (C) block every push in sessions and ship the
  guard later.
- **Reasoning** — A turns an open-ended list into a closed one, so a new way of
  writing a push is denied by default. The PM and `--open-pr` only need the
  allowed forms.
- **Impact** — Pushes written any other way, even harmless ones, are denied in
  a Backroom session; the reason lists the allowed forms. One more developer
  and reviewer round, then a new final review.
- **Next steps** — Task 7, then a new final review replaces `t_0cf63d3a`.
- **Why this needs review** — Security: it decides which pushes can reach
  GitHub from a session.
- **Trade-off** — A guard that is easy to trust versus freedom in how a push
  is written.
- **Alternatives — pros & cons**
  - A: pros: closed list, simple to test and review. Cons: some legitimate
    forms must be rewritten.
  - B: pros: smallest change. Cons: likely more findings and rounds.
  - C: pros: nothing to get wrong. Cons: no push approval in this feature.
