# The dirty-checkout check runs before step 1, and dev can start from origin/main

- **Decision** — `install_project` checks the project checkout before its first step: if it is not on `dev` and `git status --porcelain` is not empty, it stops with `uncommitted changes`. Step 6 then creates `dev` from `origin/dev`, else local `main`, else `origin/main`, and checks it out. Untracked files count as changes.
- **Context** — The plan puts the `dev` work in step 6, but FR-003 and the failure table want a stop before any change. A stop at step 6 would leave three profiles and the PM `.env` written. Task 1 accepts a repo whose `main` exists only on `origin`, and `git branch dev main` fails there.
- **Options considered** — (a) Stop at step 6 as the plan words it. (b) Check first, act in step 6. (c) Ignore untracked files in the check.
- **Reasoning** — (b) keeps "stop before any change" true for a dirty checkout. (c) would check out `dev` over files the owner has not saved, and the plan says the tree must be clean.
- **Impact** — A dirty checkout changes nothing. The same rule applies on rerun. An owner with untracked files on `main` must commit or stash them.
- **Next steps** — None. Task 3 gets the check through `install_project`.
