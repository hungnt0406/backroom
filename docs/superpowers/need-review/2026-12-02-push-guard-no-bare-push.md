# The push guard denies a bare `git push`

- **Decision** — Option A, chosen by the owner on 2026-12-02. A bare
  `git push` is removed from the push guard's allowed forms and denied. The
  guard asks only for `git push -u origin <branch>`,
  `git push --set-upstream origin <branch>`, `git push origin <branch>` (plain
  branch name, not `main`, `dev` or `HEAD`; no `remote.origin.push` or
  `remote.origin.mirror` setting) and `backroom-claude --open-pr <slug>`. Spec
  story 4 scenario 2c; plan Task 8.
- **Context** — The final review (`t_201057b3`) reproduced, against two local
  bare remotes, a bare `git push` on `feature/x` that the guard asked about and
  that pushed `HEAD -> main` to another remote, through
  `branch.feature/x.pushRemote=other` and `remote.other.push=HEAD:main`. The
  guard only looked at `origin`'s settings.
- **Options considered** — (A) deny a bare push; (B) keep it and read every
  git setting that can redirect it; (C) block every push in sessions.
- **Reasoning** — With the remote and branch written out, the remote is fixed
  and only `origin`'s own settings can change the target branch, which the
  guard checks. Neither the PM nor `--open-pr` uses a bare push. B is open
  ended again.
- **Impact** — The owner names the branch when pushing from a session. One
  more developer and reviewer round, then a new final review.
- **Next steps** — Task 8, then a new final review replaces `t_201057b3`.
- **Why this needs review** — Security: it decides which pushes can reach
  GitHub from a session.
- **Trade-off** — A short, checkable allowlist versus the convenience of a bare
  `git push`.
- **Alternatives — pros & cons**
  - A: pros: closes the redirect class; tiny change. Cons: bare `git push` is
    refused.
  - B: pros: bare push still works. Cons: many git settings to model; more
    rounds.
  - C: pros: nothing to get wrong. Cons: no push approval in this feature.
