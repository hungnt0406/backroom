# The push guard denies a push when it cannot be sure where it goes

- **Decision** — Option A, chosen by the owner on 2026-12-02. The push guard
  denies any push whose repo, folder or branch it cannot read for certain:
  a push with `git -C`, `--git-dir`, `--work-tree`, `GIT_DIR=` or
  `GIT_WORK_TREE=`, and any command holding `git push` with `$(`, a backtick,
  `eval`, `bash -c`, `sh -c` or `xargs`. A plain `git push` or `git push -u
  origin feature/<slug>` from the session's folder still asks. Added as spec
  story 4 scenario 2b and plan Task 3b.
- **Context** — Task 3 (`t_5ce11380`) was rejected three times, each time for
  a new way to write a push to `main` that the guard only asked about: a push
  hidden behind a comment or `--repo=`, a line continuation, and last
  `git -C <worktree on main> push origin`, read against the session's own
  branch. The guard reads shell text, and shell text has many such forms.
- **Options considered** — (A) deny whenever unsure; (B) resolve `-C` and the
  like exactly, case by case; (C) turn push approval off and block every
  push in sessions, shipping the guard later.
- **Reasoning** — A closes the whole class of findings rather than the last
  one, and costs nothing in the PM's flow: the PM and `--open-pr` only use
  plain pushes. B risks more review rounds. C drops a feature the owner
  asked for.
- **Impact** — A few unusual but legitimate push forms are denied in a
  Backroom session; the reason tells the owner the plain form to use. One
  more developer and reviewer round.
- **Next steps** — Task 3 (`t_5ce11380`) and tasks 4 to 6 are replaced: a new
  Task 3b builds on Task 3's commits, then tasks 4 to 6 run as planned.
- **Why this needs review** — Security: it decides which pushes can reach
  GitHub from a session.
- **Trade-off** — A guard that is easy to trust versus one that asks about
  every legitimate push form.
- **Alternatives — pros & cons**
  - A: pros: closes the whole class, simple to test. Cons: unusual push forms
    must be rewritten plainly.
  - B: pros: no legitimate form denied. Cons: open-ended, more rounds.
  - C: pros: nothing to get wrong now. Cons: no push approval in this feature.
