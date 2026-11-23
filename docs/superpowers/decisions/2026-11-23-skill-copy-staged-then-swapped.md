# Skill copies are staged, marked, then swapped in

- **Decision** — `put_skill` in `install.sh` extracts the skill and writes
  `.installed-by-backroom` in a staging folder `<parent>/.<name>.backroom-new`
  next to the target, then removes the target and moves the staging folder in.
  A failed extraction removes the staging folder and stops the install. A
  staging folder left by a killed run is removed at the start of the next copy.
  Unmarked target folders are still left alone.
- **Context** — The reviewer found that with "copy, then write the mark last",
  a failed copy left an unmarked folder. The next install took it for the
  owner's folder, said "left alone" and never repaired it. That contradicts the
  Failure handling row "A copy fails midway".
- **Options considered** — (1) Write the mark first, then copy: a half copy is
  marked and replaced next time, but a missing or older target is wiped before
  the copy is known to work. (2) Stage next to the target and swap (chosen).
  (3) Stage in a temp folder elsewhere: may be on another filesystem, so the
  swap would not be a rename.
- **Reasoning** — Staging keeps the rule that the mark follows a complete copy,
  never leaves an unmarked Backroom folder, and leaves an older marked copy
  working if the new copy fails. The staging folder starts with a dot and is
  removed on failure, so no half skill sits where Hermes or opencode look.
- **Impact** — One extra rename per skill. If the process is killed between the
  `rm` and the `mv`, the target is missing and the next run installs it. The
  spec's Failure handling row says "because the mark is written last"; the
  behaviour it promises (a rerun repairs a failed copy) now holds for the
  reason above. The spec text was not edited in this fix.
- **Next steps** — Reviewer re-checks. Owner may reword the spec row when
  convenient.
