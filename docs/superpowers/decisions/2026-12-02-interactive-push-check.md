# Interactive push check by the owner: the hook did not run

- **Decision** — The interactive check the probe left to the owner (story 4
  scenario 1, FR-015) found a defect, fixed as plan Task 10: the hook command
  in `hooks.json` must quote `${CLAUDE_PLUGIN_ROOT}`. The check is run again
  by the owner after Task 10, before the final review.
- **Context** — On 2026-12-02 the owner started Claude Code with
  `--plugin-dir <feature worktree>/claude-plugin --permission-mode
  bypassPermissions` in a throwaway repo (`~/backroom-push-test`, local bare
  remote, registered as a `claude` project through env overrides) and asked it
  to run `git push -u origin feature/x`. There was no prompt. Claude Code
  showed `PreToolUse:Bash hook failed`, `/bin/sh: /Volumes/Patriot: No such
  file or directory`, `Exit 127`, and the push ran: the test remote then had
  `feature/x` next to `dev` and `main`. Claude Code substitutes
  `${CLAUDE_PLUGIN_ROOT}` as plain text and runs the command with `/bin/sh`;
  the plugin path held a space, so the unquoted path split. A hook that fails
  (not exit 2) does not block the tool.
- **Options considered** — (A) quote the path in `hooks.json`; (B) install the
  plugin only to paths without spaces. A is the fix; B is fragile.
- **Reasoning** — Quoting makes the hook run wherever the plugin lives
  (a user plugin cache, a marketplace folder, or `--plugin-dir` on a volume
  with a space). The tests ran the hook script directly, never through
  `/bin/sh -c` from a path with a space, so they missed it.
- **Impact** — Until Task 10, a plugin under a path with a space has no push
  guard. Installed plugins (`$HERMES_HOME/backroom/claude/marketplace` and
  Claude Code's plugin cache under `~/.claude`) usually have no space.
- **Next steps** — Developer: Task 10. Owner: run `~/backroom-push-test/start.sh`
  again (decline, approve, then `git push origin main`) and report. PM: then
  start the final review.
