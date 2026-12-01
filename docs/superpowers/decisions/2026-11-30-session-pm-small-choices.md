# Session PM: small choices in claude-plugin/pm.md

- **Decision** — Three details of `claude-plugin/pm.md` that the plan left open:
  (1) `repo` comes from `git rev-parse --show-toplevel`, and the PM stops and
  tells the owner if the answer holds `/.worktrees/` (the session was started
  inside a worktree). (2) The PM says to write each path out in full in every
  command. (3) Deviation handling is its own section, "Deviations", that
  step 5 and step 6 point to.

- **Context** — The plan says `repo` is the top folder of the main checkout and
  never a worktree, but gives no way to tell. The Hermes PM got its paths from
  environment variables; a session has no such variables, only the launcher's
  `BACKROOM_HOME`.

- **Options considered** — Derive `repo` from `git rev-parse --git-common-dir`
  (always the main checkout, even from a worktree); or `--show-toplevel` plus a
  check. Put the deviation text inline in step 5; or in its own section.

- **Reasoning** — The plan names `--show-toplevel`, so the check keeps to it
  and still stops the one wrong case. The launcher always starts in the main
  checkout, so the stop should never fire. Shell variables do not carry over
  between commands, so full paths avoid a silent empty `$repo`. One
  "Deviations" section avoids repeating the text for the developer, the
  reviewer and the final review.

- **Impact** — Low. Prompt text only. If the owner starts Claude Code inside a
  worktree by hand, the PM refuses instead of guessing.

- **Next steps** — Task 6 builds `backroom-claude`, which starts the session in
  the main checkout. Revisit if sessions turn out to start elsewhere.
