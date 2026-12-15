# The exclude file is found with `git rev-parse --git-path`

- **Decision** — When `.claude/settings.local.json` is not ignored, the
  installer appends it to the file printed by
  `git -C <repo> rev-parse --path-format=absolute --git-path info/exclude`, and
  creates its folder if missing.
- **Context** — The plan says "append to `<repo>/.git/info/exclude`". A repo's
  `.git` can be a file (linked worktree, submodule), and `info/` can be absent.
- **Options considered** — (a) the literal `<repo>/.git/info/exclude`; (b)
  `--git-path`.
- **Reasoning** — (b) gives the same file in a normal repo and the right one
  otherwise. `--path-format=absolute` is already used by `bin/backroom-claude`.
- **Impact** — None for normal repos.
- **Next steps** — None.
