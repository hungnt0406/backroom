# Tend: the install test's command list moves into Task 3

- **Decision** — In Task 3's commit, `tests/test_install.sh` changes its
  expected kit command list to eight (`tend.md` added), its message to "the
  eight kit commands", and adds `commands/tend.md` to the kit file loop. The
  `backroom-kit-pr-wait` executable check stays in Task 4.
- **Context** — The plan's Task 3 step 4 says the suite fails on the command
  list until Task 4, and offers to commit Tasks 3 and 4 separately in order.
  Task 3 adds `commands/tend.md`, so the exact-list check fails the moment the
  file exists.
- **Options considered** — (1) Commit Task 3 with a red suite. (2) Make the two
  command-list edits now, the rest of Task 4's test edits later. (3) Do all of
  Task 4 in the Task 3 commit.
- **Reasoning** — Every commit keeps `bash tests/run.sh` at `ALL PASSED`
  (option 2). Option 3 would merge two plan tasks; option 1 leaves a broken
  commit.
- **Impact** — A three-line overlap with Task 4's test step. Task 4 finds those
  edits done and only has to add the script check, ship and init changes.
- **Next steps** — Task 4's implementer skips the command-list edit, which is
  already there.
