# The local checkout stays on dev, and install.sh reads from main

- **Decision** — The repo's working checkout stays on `dev`. Task branches
  start from `dev` and the reviewer merges into it there. `install.sh` reads
  every file it installs from the `main` branch with `git show`, not from the
  working tree.
- **Context** — The reviewer needs a checkout of `dev` to merge into, and task
  branches need to contain the spec and plan the PM committed. Backroom's
  first project is Backroom itself, so agents will edit the same instruction
  files that control them.
- **Options considered** — (1) Checkout on `dev`, install from `main`.
  (2) Checkout on `main` with a separate `dev` worktree for merges, install
  from the working tree. (3) Checkout on `dev`, install from the working tree.
- **Reasoning** — Option 1 needs no extra worktree, and it means a change the
  agents make to their own instructions cannot go live until the owner
  promotes `dev` to `main` and runs `install.sh` again. Option 3 would let an
  agent's edit go live on the next install without the owner having promoted
  it.
- **Impact** — The owner never checks out `main` locally; promotion is
  `git fetch . dev:main` followed by a push. While building version 1, files
  must be committed to `main` before `install.sh` can see them.
- **Next steps** — None. `BACKROOM_REF` overrides the branch for testing.
