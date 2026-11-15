# A dangling link at the plugin path counts as already loaded

- **Decision** — Step 8 of `install.sh` treats `$OC/plugins/superpowers.js` as
  present when `[ -e ]` or `[ -L ]` is true, so a dangling symlink there means
  "already loaded" and the installer creates no link and removes nothing.
- **Context** — The plan's rule is `[ -e "$OC/plugins/superpowers.js" ]`,
  which is false for a dangling link. Then `ln -s` would fail with "File
  exists", and the run would stop at step 8 with a bare `ln` error.
- **Options considered** — (a) `-e` only, as in the plan. (b) `-e` or `-L`.
  (c) Replace a dangling link with a fresh one.
- **Reasoning** — (b) is the same "a file or link at that path" the spec's
  US 2 scenario 3 names, and it never overwrites something the person put
  there. (c) would remove a path the installer does not own. (a) gives an
  unhelpful failure.
- **Impact** — A person whose link points to a deleted fork keeps a broken
  plugin until they remove the link by hand. `tests/check_install.sh` in Task 5
  uses the plan's `-e` rule and would flag that case, which is the right
  signal. No change to the spec's interfaces.
- **Next steps** — Task 5 may keep `-e` in `check_install.sh` so a dangling
  link is reported there. The reviewer may move this to `need-review/` if the
  owner wants the installer to repair such links.
