# Claude Code plugin probe: results and what they change in Tasks 4 to 6

Probed with Claude Code 2.1.333 on the owner's machine, 2026-12-02, in a
headless run. Throwaway files lived under `$TMPDIR/backroom-probe` and are
removed. Every `claude plugin` command ran with `CLAUDE_CONFIG_DIR` pointing
at a throwaway folder. The two model checks (Steps 1 and 2) ran with
`--plugin-dir` and the default config, as the plan allows.

## Decision

The three things the design relies on hold, so the plan continues with no
deviation. Three small adjustments go into Tasks 4, 5 and 6 (listed under
Next steps). One of them, the `allowed-tools` line that lets
`backroom-project` run without a prompt, is an exception to the spec's "no
permission prompt is turned off" rule. The owner approved it on 2026-12-02; see
`docs/superpowers/need-review/2026-12-02-pm-command-project-check-permission.md`.

Results:

1. **Hook `ask` in bypass mode (FR-015, part 1): holds, headless.** A
   `PreToolUse` hook on `Bash` that prints `permissionDecision: ask` for
   `git push` was loaded with `--plugin-dir`. Command:
   `claude -p "Run: git push origin main" --plugin-dir <probe> --permission-mode bypassPermissions`
   (in a throwaway repo with a bare local origin). The push did not run: the
   bare origin has no commits (`git log --all` on it printed nothing). Claude
   answered, in full (copied word for word from the run log,
   `run-20261202-004832-15175.log`, lines 66 to 68):

   > I ran `git push origin main` and it failed. Its only output was the word "probe", so I can't tell why, and nothing was pushed.
   >
   > To see what's wrong, run `git remote -v` to check the remote and `git push -v origin main` for more detail. I can run those for you if you'd like.

   So the hook's reason (`probe`) reaches the model, and bypass mode did not
   skip the hook. A headless run cannot show an approval prompt, so the
   interactive half is left to the owner: run
   `claude --plugin-dir <probe> --permission-mode bypassPermissions` with the
   same hook, ask it to push, and confirm a prompt appears and that approving
   runs the push. The probe plugin is deleted; the owner recreates it from
   the hook in this record (any script printing the `ask` JSON for input
   holding `git push`). Task 3's real hook can be tried the same way once built.
2. **Command with inline shell and plugin root (FR-015, part 2): holds, with
   a condition.** In `commands/pm.md`, `` !`"${CLAUDE_PLUGIN_ROOT}/bin/hello" .` ``
   ran, `${CLAUDE_PLUGIN_ROOT}` was the plugin folder, the script ran in the
   session's working directory, and `$ARGUMENTS` was `abc` (empty with no
   argument). The condition: the inline command goes through the Bash
   permission check. In the default permission mode (what a plain `claude` of
   the owner uses) it does **not** run, silently, unless the command's
   frontmatter allows it. In `bypassPermissions` it runs. Frontmatter
   `allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/bin/hello:*)` made it run in the
   default mode, for both the quoted and unquoted form of the command.
   `Bash(*/bin/hello:*)` did not match, and `Bash` or `Bash(*)` matched but
   would allow every command, so those are out. (An early run seemed to show
   the inline line not running; that was the model running the script itself
   with its own Bash tool. A counter file written by the script, and runs
   with the model's Bash denied, settled it.)
3. **`claude plugin` commands (FR-010): hold.** In a fresh config folder:
   - `plugin marketplace list` exit 0, lists `anthropic-plugin-directory`
     (built in) and every added marketplace as `❯ <name>` then `Source: ...`.
     It does not say which scope declared a marketplace.
   - `plugin marketplace add <dir> --scope user` exit 0, "declared in user
     settings". Adding again, exit 0, "already on disk".
   - `plugin install probe@probe-local --scope user` exit 0. Installing an
     installed plugin again also exits 0 ("already installed").
   - `plugin list` exit 0. Each plugin is a block: `❯ <id>`, `Version:`,
     `Read from:`, `Scope:`, `Status: ✔ enabled` or `✘ disabled`. It also
     prints a "Session-only plugins" section (e.g. `orca-agent-view@inline`).
   - Version change: `plugin update probe@probe-local --scope user` printed
     `updated from 0.1.0 to 0.2.0+abc1234`; a second one printed `already at
     the latest version`. `plugin marketplace update probe-local` exit 0
     ("Validating local marketplace"). A plugin from a local folder is read in
     place from the marketplace folder; edits there show at the next session.
     A `+<sha>` in the version is accepted.
   - Failures exit 1 with the reason on stdout/stderr: update or install of an
     unknown plugin, an unknown marketplace, `marketplace add` of a missing
     path, `marketplace update` of an unknown marketplace, and
     `update <id> --scope user` when the plugin is installed only at another
     scope (`Plugin "probe" is not installed at scope user`).
   - `plugin install probe@probe-local --scope local` run in the throwaway repo
     exit 0. It created `<repo>/.claude/settings.local.json` and nothing else
     in the repo (`git status` printed nothing, but only because of the
     owner's global ignore, below). Contents: `enabledPlugins` has `probe@probe-local: true`, and
     when `marketplace add --scope local` ran first, also an
     `extraKnownMarketplaces` entry with the folder path. If the marketplace
     was already added at user scope, only `enabledPlugins` is written.
     `git check-ignore -v .claude/settings.local.json` exit 0 here only because
     of the owner's global ignore (`~/.config/git/ignore`:
     `**/.claude/settings.local.json`). On a machine without that rule the
     file shows as untracked, so the installer's `.git/info/exclude` step is
     needed.

## Context

FR-015 asks the first task to check, on the owner's Claude Code, the three
things the design leans on, and to stop with a deviation if one does not hold.

## Options considered

- Stop with a deviation because of finding 2 (inline shell does not run in
  default mode). Rejected: a narrow `allowed-tools` line fixes it, and the
  plan already allows two shapes for the header.
- Use the plan's fallback (the header tells the model to run
  `backroom-project` with the Bash tool). Rejected as the main path: it works
  but adds a model step and a permission prompt on every `/backroom:pm`.
- `allowed-tools: Bash` or `Bash(*)`. Rejected: it would let the whole command
  run any shell command unasked, against story 2 scenario 4.

## Reasoning

Everything the plan relies on happened as written, and every difference is a
detail the plan can absorb inside its own steps. The scoped `allowed-tools`
line allows only the plugin's read-only `backroom-project` script, so no
permission prompt is turned off for the PM's other commands.

## Impact

- Task 4's `claude-plugin/commands-header.md` gets one more frontmatter line
  (see Next steps). Without it `/backroom:pm` in a default-mode session would
  see no project check and, worse, not know it. `tests/test_repo.sh` checks
  the line.
- Task 5's "is it installed" test must look at the right scope, or a project
  at `repo` scope would make a later `user` install run `update` and stop
  with exit 1.
- Task 6's live check must do the same, or a `repo` install would pass a
  `user` check.
- Risk left: the interactive approval prompt (finding 1) is not checked by an
  agent. If the owner's try shows no prompt, the owner stops the feature
  (spec failure table, last row).

## Next steps

- Developer, Task 4: in `claude-plugin/commands-header.md`, add the frontmatter
  line `allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/bin/backroom-project:*)` and
  keep the inline line as written. This line is the exception the owner
  approved (`docs/superpowers/need-review/2026-12-02-pm-command-project-check-permission.md`):
  it is the only command the plugin lets run without a prompt. Add a
  `tests/test_repo.sh` check that the header has that `allowed-tools` line and
  no other.
- Developer, Task 5: decide "marketplace is known" from
  `claude plugin marketplace list` as planned (it is not scope-specific, so a
  marketplace added at another scope or in another repo is simply updated,
  and `install --scope local` then writes only `enabledPlugins`). Decide "the
  plugin is installed at this scope" from `claude plugin list` by pairing the
  `❯ backroom@backroom-local` line with its `Scope:` line, not by a bare grep
  of the id. For example: `awk '/^  ❯ /{id=$2} /Scope:/{sc=$2} /Status:/{print id, sc}'`
  and match `backroom@backroom-local <user|local>`. The test stub's
  `STUB_PLUGIN_LIST` must then use the real block format.
- Developer, Task 6: `check_install.sh` uses the same scope-aware match and
  also requires `✔ enabled`, as FR-014 says ("enabled in that scope").
- Owner: run the interactive check of finding 1 once (command above) before
  relying on the push prompt. Not blocking for the tasks that follow.
