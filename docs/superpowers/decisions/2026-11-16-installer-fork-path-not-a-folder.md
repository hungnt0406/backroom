# Fork path that exists but is not a folder

- **Decision** — `install.sh` clones the fork only when `SUPERPOWERS_DIR` does
  not exist at all (`-e` and `-L` both false). If the path exists and is a
  folder (or a link to one), it is used as is. If it exists and is not a folder
  (a regular file, or a dangling link), the installer stops with
  `install.sh: <path> exists and is not a folder. Move it aside or point
  SUPERPOWERS_DIR at the superpowers fork, then run install.sh again.` and
  touches nothing. The `rm -rf` after a failed clone stays, since it now runs
  only on a path that did not exist before the clone.
- **Context** — A reviewer found that the `! -d` test treated a file or a
  dangling link as missing. The clone then failed because the destination
  existed, and the failure handler deleted the user's file or link.
- **Options considered** — Test `-e` only (still treats a dangling link as
  missing). Remove only what the clone created by cloning into a temp folder and
  moving it. Stop on any non-folder path.
- **Reasoning** — Stopping before the clone is the smallest change that keeps
  FR-014's "an existing path is used unchanged" and makes the cleanup safe by
  construction. `-L` is needed because `-e` is false for a dangling link.
- **Impact** — A file or dangling link at `SUPERPOWERS_DIR` now stops the
  install with an actionable line instead of being deleted. No change for a
  missing path or an existing folder.
- **Next steps** — None for the owner. Tests cover both cases.
