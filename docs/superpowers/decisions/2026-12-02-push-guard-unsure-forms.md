# Push guard: what counts as "cannot tell where the push goes"

- **Decision** — Beyond the plan's list, the guard also denies (reason names
  the plain `git push`): (1) `--git-dir x` and `--work-tree x` given with a
  space, and `-C "a b"`, found by a loose pattern (`git`, an option, any words,
  `push`) next to the exact one; (2) quotes are removed from the command before
  matching, so `git "-C" . push` is read as `-C`; (3) any `cd` or `pushd` in
  the command whose target is not a plain path that stays in the session's
  checkout (`$`, `~`, glob, `-`, no argument, a missing folder, or a folder
  whose git top level differs, such as another worktree); (4) `GIT_DIR=` or
  `GIT_WORK_TREE=` anywhere in the command, not only on the push part.
- **Context** — Task 3b says deny when the guard cannot place a push. The
  plan's list covers `-C` and the like, but `cd <worktree on main> && git push
  origin` and `git --git-dir .git push` (space form) are the same class: the
  guard would read the push against the session's folder and only ask.
- **Options considered** — Only the plan's list (leaves these open for the next
  review round); resolve each form exactly (open-ended, what the owner chose
  against).
- **Reasoning** — The owner's decision is to close the class, not the last
  instance. These forms are cheap to detect with sed and grep and the PM only
  uses plain pushes.
- **Impact** — A few harmless commands are denied too: `git -C x commit -m
  "fix push"`, and a command that runs `cd` elsewhere after a plain push. The
  reason tells the owner the plain form to use. No interface changes.
- **Next steps** — The reviewer checks the extra forms; the owner can drop
  any of them if they cost too much.
