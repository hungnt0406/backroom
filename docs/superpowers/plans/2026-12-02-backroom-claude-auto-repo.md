Mode: split
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# Backroom in Plain Claude Code Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `backroom-claude` with no path uses the repo you are in; the Backroom plugin gets `/backroom:pm` and a push guard hook, and `install.sh --claude-scope user|repo` installs it into Claude Code through `claude plugin` commands.

**Architecture:** `install.sh` builds the plugin as a local marketplace (`$HERMES_HOME/backroom/claude/marketplace/`), with a generated `commands/pm.md` (header + `claude-plugin/pm.md`), the subagents, bundled skills, a `backroom-project` script and a `PreToolUse` push guard. The launcher loads that plugin with `--plugin-dir` and a new session settings file without the `git push` deny. With a scope, `install.sh` also runs `claude plugin marketplace add|update` and `claude plugin install|update` for that scope.

**Tech Stack:** bash 3.2 (macOS), git, sed, grep, Claude Code plugin format (`.claude-plugin/plugin.json`, `marketplace.json`, `commands/`, `hooks/hooks.json`), `claude plugin` CLI.

**Spec:** `docs/superpowers/specs/2026-12-02-backroom-claude-auto-repo-design.md`

## Global Constraints

- Test command: `bash tests/run.sh` from the repo root must print `ALL PASSED`.
- Shell: bash, `set -u` and `pipefail`, must run on macOS bash 3.2. No `jq`, no `python` in shipped scripts (tests may not need them either). No new dependencies.
- Never write into `~/.claude` or a repo's `.claude/` by hand. Only `claude plugin ...` commands may change Claude Code's settings.
- Tests use a fake `claude` (logs its arguments); no test runs the real `claude`. Do not run `install.sh` for real.
- `claude/settings.json` and `bin/run-claude.sh` stay unchanged: headless runs still deny every `git push`.
- Marketplace name `backroom-local`, plugin name `backroom`, plugin id `backroom@backroom-local`.
- Scopes file: `$HERMES_HOME/backroom/claude-scopes`, one `<name> <scope>` line; no line means `none`.
- The guard's deny list, exactly: `--force`, `-f` (also inside combined short flags like `-fu`), `--force-with-lease`, `--force-if-includes`, `--mirror`, `--all`, `--delete`, `-d`, a refspec starting with `+` or `:`, a refspec `main`, `dev`, `<x>:main`, `<x>:dev`, `refs/heads/main`, `refs/heads/dev`, or no refspec while the current branch of `cwd` is `main` or `dev`. Also denied, because the guard cannot be sure where they go: a push that sets the git directory (`git -C`, `--git-dir`, `--work-tree`, `GIT_DIR=`, `GIT_WORK_TREE=`), and any command holding `git push` together with `$(`, a backtick, `eval`, `bash -c`, `sh -c` or `xargs`. Any other `git push` is `ask`.

## File Structure

```
bin/backroom-claude                       no-path repo; session settings; plugin path (Tasks 2, 4)
claude/session-settings.json              deny list minus git push (Task 2)
claude-plugin/bin/backroom-project        is this a Backroom project? (Task 3)
claude-plugin/hooks/push-guard            PreToolUse guard (Task 3)
claude-plugin/hooks/hooks.json            registers the guard (Task 3)
claude-plugin/commands-header.md          header of the generated /backroom:pm (Task 4)
claude-plugin/pm.md                       --open-pr offer (Task 6)
install.sh                                plugin build, marketplace, scopes (Tasks 4, 5)
tests/test_backroom_claude.sh             launcher (Task 2)
tests/test_push_guard.sh                  guard and backroom-project (Task 3)
tests/test_install.sh                     plugin build and scopes (Tasks 4, 5)
tests/test_repo.sh                        static checks (Tasks 2, 4, 6)
tests/check_install.sh, tests/test_check_install.sh   live checks (Task 6)
docs/usage.md, docs/setup.md, CHANGELOG.md            docs (Task 6)
docs/superpowers/decisions/2026-12-02-claude-plugin-probe.md   probe results (Task 1)
```

Tasks run in order. Task 4 needs Task 3's files; Task 5 needs Task 4's build.

---

### Task 1: Complete the probe record

The probe already ran (commit `7525e77`, `docs/superpowers/decisions/2026-12-02-claude-plugin-probe.md`). The review asked for one fix, and the owner decided the open question. Do not run the probe again.

**Files:**
- Modify: `docs/superpowers/decisions/2026-12-02-claude-plugin-probe.md`

- [ ] **Step 1: Exact output.** In result 1, replace the shortened quote (`I ran git push origin main and it failed. Its only output was the word "probe"...`) with Claude's complete response, copied word for word from the run log `/var/folders/m8/hs_hzlfn7bjf_v56pl9yjsf00000gn/T/backroom-logs/run-20261202-004832-15175.log` (the probe transcript around its lines 60 to 70). If the log is gone, say so in the record instead and keep the shortened quote marked as shortened.
- [ ] **Step 2: Owner decision.** In Decision and Next steps, say the `allowed-tools` line for `backroom-project` is an exception the owner approved, and link `docs/superpowers/need-review/2026-12-02-pm-command-project-check-permission.md`. Remove the sentence that says the adjustments "fit the spec as written".
- [ ] **Step 3: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.
- [ ] **Step 4: Commit** `git add docs/superpowers/decisions && git commit -m "docs: probe record: full output and the owner's allowed-tools decision"`

---

### Task 2: Launcher without a path, and the session settings

**Files:**
- Modify: `bin/backroom-claude`
- Create: `claude/session-settings.json`
- Modify: `install.sh` (`install_claude_shared`), `tests/test_backroom_claude.sh`, `tests/test_repo.sh`, `tests/test_install.sh`

- [ ] **Step 1: Failing tests.** In `tests/test_backroom_claude.sh`, replace the check `no argument is a usage error` with:

```bash
echo '{}' > "$ch/session-settings.json"
rm -f "$tmp/args"; mkdir -p "$tmp/proj/sub"
(cd "$tmp/proj/sub" && bash "$OLDPWD/bin/backroom-claude"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$tmp/args.cwd")" = "$(cd "$tmp/proj" && pwd)" ]; then ok "no path: the repo you are in"; else bad "no path: the repo you are in"; fi
git -C "$tmp/proj" worktree add -q "$tmp/proj/.worktrees/feature/w" -b feature/w dev
rm -f "$tmp/args"
(cd "$tmp/proj/.worktrees/feature/w" && bash "$OLDPWD/bin/backroom-claude"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$tmp/args.cwd")" = "$(cd "$tmp/proj" && pwd)" ]; then ok "no path in a worktree: the main checkout"; else bad "no path in a worktree: the main checkout"; fi
rm -f "$tmp/args"; mkdir -p "$tmp/norepo"
out=$(cd "$tmp/norepo" && bash "$OLDPWD/bin/backroom-claude" 2>&1); rc=$?
if [ "$rc" -eq 1 ] && [ ! -e "$tmp/args" ] && printf '%s' "$out" | grep -Fq 'backroom-claude <repo>'; then ok "no path outside a repo stops"; else bad "no path outside a repo stops"; fi
```

(`$OLDPWD` is the Backroom repo, because the test `cd`s to it at the top; if `$tmp` is on another filesystem than `/`, `git` may stop at the boundary — set `GIT_CEILING_DIRECTORIES="$tmp"` for the outside-repo case.) Also add `echo '{}' > "$ch/session-settings.json"` next to the other fixture files at the top, and change `pair --settings "$ch/settings.json"` to `pair --settings "$ch/session-settings.json"`. Add to the missing-install loop expectation nothing else.

In `tests/test_repo.sh` append:

```bash
# backroom-claude-auto-repo: session settings are the deny list minus git push
if python3 - <<'EOF' 2>/dev/null
import json
a = json.load(open("claude/settings.json"))["permissions"]["deny"]
b = json.load(open("claude/session-settings.json"))["permissions"]["deny"]
assert "Bash(git push*)" not in b and sorted(b) == sorted(x for x in a if x != "Bash(git push*)")
EOF
then echo "ok   claude/session-settings.json is the deny list without git push"
else echo "FAIL claude/session-settings.json is the deny list without git push"; fail=1; fi
```

(`test_repo.sh` already uses `python3` for the existing deny-parity check; this is the same.) In `tests/test_install.sh`, add `session-settings.json` to the `for f in settings.json pm.md ...` list of claude home files.

- [ ] **Step 2: Run** `bash tests/run.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: `claude/session-settings.json`** — copy `claude/settings.json` and remove the `"Bash(git push*)",` line.

- [ ] **Step 4: `bin/backroom-claude`.** Change the dispatch so no argument starts a session in the current repo:

```bash
repo_here() { # the main checkout of the repo the shell is in
  local common
  common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) \
    || die "not in a git repo. Run it inside the project, or give the path: backroom-claude <repo>"
  dirname "$common"
}
case "${1:-}" in
  '') [ $# -eq 0 ] || usage; start_session "$(repo_here)" ;;
  --open-pr) [ $# -eq 2 ] || usage; open_pr "$2" ;;
  -*) usage ;;
  *) [ $# -eq 1 ] || usage; start_session "$1" ;;
esac
```

In `start_session`, add `session-settings.json` to the `for f in ...` list of required files and pass `--settings "$CH/session-settings.json"`. Update the usage line to `usage: backroom-claude [repo] | backroom-claude --open-pr <slug>`.

- [ ] **Step 5: `install.sh`.** In `install_claude_shared`, after the `settings.json` line: `from_ref claude/session-settings.json > "$c/session-settings.json"`. Add `claude/session-settings.json` to the claude source files checked before any change (the list holding `claude-plugin/pm.md`).

- [ ] **Step 6: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 7: Commit** `git add bin/backroom-claude claude/session-settings.json install.sh tests && git commit -m "feat: backroom-claude with no path uses the repo you are in"`

---

### Task 3: `backroom-project` and the push guard

**Files:**
- Create: `claude-plugin/bin/backroom-project`, `claude-plugin/hooks/push-guard`, `claude-plugin/hooks/hooks.json`, `tests/test_push_guard.sh`

**Interfaces:**
- Produces: `backroom-project [dir]` (default `.`): reads `$(dirname "$0")/../backroom.conf` (lines `registry=<path>`, `targets=<path>`, `backroom_home=<path>`; the env vars `BACKROOM_REGISTRY`, `BACKROOM_TARGETS`, `BACKROOM_HOME` override, for tests). Exit 0 and prints `project: <name>` and `backroom_home: <path>`; or exit 1 and prints `not a Backroom project: <reason>`. Task 4 writes `backroom.conf`.
- Produces: `push-guard` reads the hook JSON on stdin, prints nothing (allow normal rules) or one JSON object `{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"|"ask","permissionDecisionReason":"<text>"}}`, exit 0.

- [ ] **Step 1: Failing tests.** Create `tests/test_push_guard.sh`:

```bash
#!/usr/bin/env bash
# Tests for the plugin's backroom-project script and push guard hook.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
git_as() { git -c user.name=t -c user.email=t@example.invalid "$@"; }
for r in proj other hproj; do
  git init -q -b main "$tmp/$r"; echo x > "$tmp/$r/f"; git -C "$tmp/$r" add -A; git_as -C "$tmp/$r" commit -qm i
  git -C "$tmp/$r" branch dev; git -C "$tmp/$r" checkout -q -b feature/x
done
printf 'proj %s\nhproj %s\n' "$tmp/proj" "$tmp/hproj" > "$tmp/projects"
printf 'proj claude\nhproj hermes\n' > "$tmp/targets"
export BACKROOM_REGISTRY="$tmp/projects" BACKROOM_TARGETS="$tmp/targets" BACKROOM_HOME="$tmp/bh"
bp=claude-plugin/bin/backroom-project; g=claude-plugin/hooks/push-guard

out=$(bash "$bp" "$tmp/proj"); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -Fxq 'project: proj' && printf '%s\n' "$out" | grep -Fxq "backroom_home: $tmp/bh"; then ok "a claude project is found"; else bad "a claude project is found: $out"; fi
mkdir -p "$tmp/proj/sub"; bash "$bp" "$tmp/proj/sub" >/dev/null && ok "a subfolder is found" || bad "a subfolder is found"
git -C "$tmp/proj" worktree add -q "$tmp/proj/.worktrees/feature/w" -b feature/w dev
bash "$bp" "$tmp/proj/.worktrees/feature/w" >/dev/null && ok "a worktree is found" || bad "a worktree is found"
out=$(bash "$bp" "$tmp/other"); rc=$?
[ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q '^not a Backroom project' && ok "an unregistered repo is not a project" || bad "an unregistered repo is not a project"
bash "$bp" "$tmp/hproj" >/dev/null && bad "a hermes-only project is not a claude project" || ok "a hermes-only project is not a claude project"

guard() { # guard <cwd> <command>: the guard's decision, or "none"
  local o
  o=$(printf '{"hook_event_name":"PreToolUse","tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$1" "$2" | bash "$g")
  case "$o" in *'"deny"'*) echo deny ;; *'"ask"'*) echo ask ;; '') echo none ;; *) echo "bad:$o" ;; esac
}
expect() { # expect <decision> <cwd> <command>
  local d; d=$(guard "$2" "$3")
  [ "$d" = "$1" ] && ok "$1: $3" || bad "$1: $3 (got $d)"
}
expect ask  "$tmp/proj" "git push -u origin feature/x"
expect ask  "$tmp/proj" "git push"
expect ask  "$tmp/proj" "cd sub && git push origin feature/x"
expect none "$tmp/proj" "git status"
expect none "$tmp/other" "git push --force origin main"
expect none "$tmp/hproj" "git push origin main"
for c in "git push --force origin feature/x" "git push -f origin feature/x" "git push -fu origin feature/x" \
  "git push --force-with-lease origin feature/x" "git push --force-if-includes origin feature/x" \
  "git push --mirror origin" "git push --all origin" "git push --delete origin feature/x" "git push -d origin feature/x" \
  "git push origin +feature/x" "git push origin :feature/x" "git push origin main" "git push origin dev" \
  "git push origin feature/x:main" "git push origin HEAD:refs/heads/dev" "git push origin refs/heads/main"; do
  expect deny "$tmp/proj" "$c"
done
git -C "$tmp/proj" checkout -q main
expect deny "$tmp/proj" "git push"
expect deny "$tmp/proj" "git push origin"
git -C "$tmp/proj" checkout -q feature/x
out=$(printf 'not json' | bash "$g"); [ -z "$out" ] && ok "unreadable input without git push: nothing" || bad "unreadable input without git push: nothing"
out=$(printf 'garbage git push garbage' | bash "$g"); case "$out" in *'"ask"'*) ok "unreadable input with git push: ask" ;; *) bad "unreadable input with git push: ask" ;; esac
if grep -q '"PreToolUse"' claude-plugin/hooks/hooks.json && grep -Fq '${CLAUDE_PLUGIN_ROOT}/hooks/push-guard' claude-plugin/hooks/hooks.json; then ok "hooks.json registers the guard"; else bad "hooks.json registers the guard"; fi
if [ "$fail" -eq 0 ]; then echo "push guard tests passed"; else exit 1; fi
```

- [ ] **Step 2: Run** `bash tests/test_push_guard.sh`. Expected: FAIL (files missing).

- [ ] **Step 3: `claude-plugin/bin/backroom-project`.** bash, `set -uo pipefail`. Read `backroom.conf` from `"$(cd "$(dirname "$0")/.." && pwd)/backroom.conf"` with `sed -n 's/^registry=//p'` etc., letting the env vars win. Resolve the main checkout with `git -C "$dir" rev-parse --path-format=absolute --git-common-dir` then `dirname`, and `cd ... && pwd -P` both it and each registry path before comparing (so `/var` vs `/private/var` match). Find the registry line whose path matches; its target from the targets file (no line = `hermes`). Print as in Interfaces. Reasons: `not in a git repo`, `<repo> is not registered`, `<name> is a hermes project`.

- [ ] **Step 4: `claude-plugin/hooks/push-guard`.** bash, `set -uo pipefail`, sed and grep only.
  - Read stdin into `in`. Extract `cwd` and `command` with sed on the JSON (`"cwd"[[:space:]]*:[[:space:]]*"..."`, unescaping `\"` and `\\`). If the command cannot be extracted: if `in` contains `git push`, print the `ask` object with reason `Backroom: could not read the command; check this push`; else print nothing. Exit 0.
  - If the command has no `git push`: print nothing, exit 0.
  - Run `"$(dirname "$0")/../bin/backroom-project" "$cwd"`; if it fails, print nothing, exit 0.
  - Split the command on `&&`, `||`, `;` and `|`; for each part holding `git push`, take the words after `push`. Deny (reason `Backroom: <what> is blocked; pushes to main and dev only happen by merged pull requests`) if any word is one of the Global Constraints' flags (for `-x` short flag groups, deny when the group holds `f` or `d`), or a refspec (a word not starting with `-` after the remote) starts with `+` or `:`, or equals or ends with `main`, `dev`, `:main`, `:dev`, `refs/heads/main`, `refs/heads/dev` — compare the part after the last `:` for `src:dst` refspecs. If no refspec is given, deny when `git -C "$cwd" rev-parse --abbrev-ref HEAD` is `main` or `dev`.
  - Otherwise print the `ask` object with reason `Backroom: push needs your OK`.
  - Print JSON with `printf '%s\n'` and escape `"` in the reason.

- [ ] **Step 5: `claude-plugin/hooks/hooks.json`:**

```json
{
  "hooks": {
    "PreToolUse": [
      { "matcher": "Bash", "hooks": [ { "type": "command", "command": "${CLAUDE_PLUGIN_ROOT}/hooks/push-guard" } ] }
    ]
  }
}
```

`chmod +x` both scripts.

- [ ] **Step 6: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 7: Commit** `git add claude-plugin/bin claude-plugin/hooks tests/test_push_guard.sh && git commit -m "feat: push guard and backroom-project for the Claude Code plugin"`

---

### Task 3b: The push guard denies when it cannot be sure

Added 2026-12-02 after Task 3 was rejected three times (task `t_5ce11380`): the guard read `git -C <dir> push origin` against the session's folder, so a push of `main` from another worktree only asked. Owner decision: `docs/superpowers/need-review/2026-12-02-push-guard-deny-when-unsure.md` (deny when unsure). Task 3's commits (`cffc50a`, `8380d1f`, `b889075`) stay; this task builds on them.

**Files:**
- Modify: `claude-plugin/hooks/push-guard`, `tests/test_push_guard.sh`
- Create: a decision record in `docs/superpowers/decisions/` if you make a choice the plan does not

- [ ] **Step 1: Failing tests.** In `tests/test_push_guard.sh`, after the existing cases, add (feed valid hook JSON, as the existing continuation tests do):
  - deny: `git -C <tmp>/proj/.worktrees/feature/m push origin` where that worktree is on `main` and `cwd` is `<tmp>/proj` on `feature/x` (make a linked worktree on `main`; check it out with `git worktree add ... main` after moving the main checkout off `main`).
  - deny: `git -C . push -u origin feature/x`, `git --git-dir=.git push origin feature/x`, `git --work-tree=. push origin feature/x`, `GIT_DIR=.git git push origin feature/x`, `env GIT_WORK_TREE=. git push origin feature/x`.
  - deny: `git push origin $(git branch --show-current)`, `` git push origin `echo main` ``, `eval "git push origin feature/x"`, `bash -c "git push origin feature/x"`, `sh -c 'git push origin feature/x'`, `echo feature/x | xargs git push origin`.
  - each deny reason above contains `plain git push`.
  - still ask: `git push`, `git push -u origin feature/x`, `git push origin HEAD` (cwd on `feature/x`), `cd sub && git push origin feature/x`, and a continued `git push origin \<newline>feature/x`.
  - still none: `git -C . status`, `echo $(date)` with no push.

- [ ] **Step 2: Run** `bash tests/test_push_guard.sh`. Expected: the new deny lines FAIL.

- [ ] **Step 3: Change `push-guard`.** Before the per-push checks, for each command part that holds `git push`: if the part (or the whole command) holds `$(`, a backtick, `eval`, `bash -c`, `sh -c` or `xargs`, or the git options before `push` include `-C`, `--git-dir`, `--work-tree`, `-c core.worktree`, or the part sets `GIT_DIR=` or `GIT_WORK_TREE=` (directly or through `env`), return deny with reason `Backroom: cannot tell where this push goes; run a plain git push from the project folder`. Keep every existing check. Keep bash 3.2, sed and grep only.

- [ ] **Step 4: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 5: Commit** `git add claude-plugin/hooks/push-guard tests/test_push_guard.sh docs/superpowers/decisions && git commit -m "fix: push guard denies pushes it cannot place"`

---

### Task 4: Build the plugin as a local marketplace, with `/backroom:pm`

**Files:**
- Create: `claude-plugin/commands-header.md`
- Modify: `install.sh` (`assemble_plugin`, `install_claude_shared`), `bin/backroom-claude` (plugin path), `tests/test_install.sh`, `tests/test_backroom_claude.sh`, `tests/test_repo.sh`

**Interfaces:**
- Consumes: Task 3's `bin/backroom-project`, `hooks/`.
- Produces: `$H/backroom/claude/marketplace/.claude-plugin/marketplace.json` (name `backroom-local`, one plugin `backroom`, `"source": "./backroom"`) and the plugin in `$H/backroom/claude/marketplace/backroom/`. Task 5 installs from that folder.

- [ ] **Step 1: Failing tests.** In `tests/test_install.sh`, after the existing claude-home checks, add (adjusting `$c` paths):

```bash
m="$c/marketplace"; pl="$m/backroom"
for f in .claude-plugin/marketplace.json backroom/.claude-plugin/plugin.json backroom/commands/pm.md \
  backroom/hooks/hooks.json backroom/hooks/push-guard backroom/bin/backroom-project backroom/backroom.conf \
  backroom/agents/backroom-developer.md backroom/skills/drawio/SKILL.md \
  backroom/skills/brainstorming/SKILL.md backroom/skills/writing-plans/SKILL.md; do
  if [ -s "$m/$f" ]; then ok "plugin has $f"; else bad "plugin has $f"; fi
done
grep -q '"name": *"backroom-local"' "$m/.claude-plugin/marketplace.json" && ok "marketplace is backroom-local" || bad "marketplace is backroom-local"
[ -x "$pl/hooks/push-guard" ] && [ -x "$pl/bin/backroom-project" ] && ok "plugin scripts are executable" || bad "plugin scripts are executable"
grep -Fxq "registry=$tmp/hc/backroom/projects" "$pl/backroom.conf" && grep -Fxq "backroom_home=$tmp/repo" "$pl/backroom.conf" && ok "backroom.conf names the registry and home" || bad "backroom.conf names the registry and home"
tail -n +2 "$pl/commands/pm.md" | grep -Fq "$(sed -n 1p claude-plugin/pm.md)" && ok "/backroom:pm holds the PM instructions" || bad "/backroom:pm holds the PM instructions"
grep -Fq 'backroom-project' "$pl/commands/pm.md" && grep -Fq '$ARGUMENTS' "$pl/commands/pm.md" && ok "/backroom:pm checks the project first" || bad "/backroom:pm checks the project first"
v=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$pl/.claude-plugin/plugin.json")
case "$v" in *+*) ok "plugin version names the install commit ($v)" ;; *) bad "plugin version names the install commit ($v)" ;; esac
[ ! -e "$c/plugin" ] && ok "the old plugin folder is gone" || bad "the old plugin folder is gone"
```

The sandbox superpowers fork (`$tmp/sp`) already has `skills/brainstorming` and `skills/writing-plans`. In `tests/test_backroom_claude.sh`, change the fixture `mkdir -p "$ch/plugin/.claude-plugin"` to `mkdir -p "$ch/marketplace/backroom/.claude-plugin"` and the `loads both plugins` check to `$ch/marketplace/backroom`. In `tests/test_repo.sh`, add `has claude-plugin/commands-header.md 'backroom-project'` and `has claude-plugin/commands-header.md '$ARGUMENTS'`, and a check that every skill named as `` `<name>` skill `` in `claude-plugin/pm.md` and `claude-plugin/agents/*.md` is either in `opencode/skills/`, in `profiles/*/skills/` or one of `brainstorming writing-plans` (the superpowers skills install.sh bundles).

- [ ] **Step 2: Run** `bash tests/run.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: `claude-plugin/commands-header.md`** (frontmatter plus header). The probe (`docs/superpowers/decisions/2026-12-02-claude-plugin-probe.md`) showed the inline line runs in the default permission mode only with the `allowed-tools` line; the owner approved that one exception (`docs/superpowers/need-review/2026-12-02-pm-command-project-check-permission.md`). Add `has claude-plugin/commands-header.md 'allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/bin/backroom-project:*)'` to `tests/test_repo.sh`, and a check that the header has no other `allowed-tools` entry. Also follow the probe record's Next steps for Tasks 5 and 6 (scope-aware `claude plugin list` matching).

```markdown
---
description: Start the Backroom PM for this project
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/bin/backroom-project:*)
---
Project check: !`"${CLAUDE_PLUGIN_ROOT}/bin/backroom-project" .`

If the project check above starts with `not a Backroom project`, tell the owner
this repo is not a Backroom Claude Code project, that it can be installed with
`install.sh --project <path> --name <name> --target claude` from Backroom's
repo, and stop. Do nothing else.

Otherwise you are now the Backroom PM described below, for the project named
on the `project:` line. Wherever the text says `BACKROOM_HOME`, use the path on
the `backroom_home:` line. The owner's first message is: $ARGUMENTS

---

```

- [ ] **Step 4: `install.sh` builds the marketplace.** Replace `assemble_plugin <dest>` so it builds `$c/marketplace`:
  - `rm -rf "$c/plugin"` (the old folder) once.
  - Plugin dir `$m/backroom`: copy `claude-plugin/.claude-plugin`, `claude-plugin/agents`, `claude-plugin/hooks`, `claude-plugin/bin` from `$REF` with `git archive`; `chmod +x` the two scripts.
  - Rewrite `plugin.json`'s version to `<repo version>+<git rev-parse --short $REF>` with sed.
  - `commands/pm.md` = `from_ref claude-plugin/commands-header.md` followed by `from_ref claude-plugin/pm.md`.
  - Skills: as today (`oc_skills` → `put_skill`), plus `brainstorming` and `writing-plans` copied from `$SUPERPOWERS/skills/` (marked the same way).
  - `backroom.conf`: `registry=$REGISTRY`, `targets=$TARGETS`, `backroom_home=$HOME_REPO`.
  - `$m/.claude-plugin/marketplace.json`:
    `{"name":"backroom-local","owner":{"name":"Backroom"},"plugins":[{"name":"backroom","source":"./backroom","description":"Backroom PM, developer and reviewer"}]}`.
  Add `claude-plugin/commands-header.md`, `claude-plugin/hooks/hooks.json`, `claude-plugin/hooks/push-guard` and `claude-plugin/bin/backroom-project` to the claude source files checked before any change.

- [ ] **Step 5: `bin/backroom-claude`:** the required-file loop checks `marketplace/backroom/.claude-plugin` instead of `plugin/.claude-plugin`, and `--plugin-dir "$CH/marketplace/backroom"`. Leave the superpowers `--plugin-dir` as it is.

- [ ] **Step 6: Run** `bash tests/run.sh`. Expected: `ALL PASSED`. Update any existing test that still expects `$c/plugin`.

- [ ] **Step 7: Commit** `git add claude-plugin install.sh bin/backroom-claude tests && git commit -m "feat: build the Backroom plugin as a local marketplace with /backroom:pm"`

---

### Task 5: `--claude-scope` installs the plugin into Claude Code

**Files:**
- Modify: `install.sh` (option parsing, scopes file, a `claude_plugin_scope` step), `tests/test_install.sh`

**Interfaces:**
- Consumes: Task 4's marketplace folder.

- [ ] **Step 1: Failing tests.** Make the `cstub/claude` stub (both heredocs in `tests/test_install.sh`) also answer plugin commands: log every call, print `STUB_MKT_LIST` for `plugin marketplace list` and `STUB_PLUGIN_LIST` for `plugin list`, and exit `${STUB_PLUGIN_FAIL:-0}` for `plugin install`. Then write the tests with a helper `scope_out <home> <scope|''> [VAR=value...]` that installs `repo-c` as `cproj` with `--target claude` and, when given, `--claude-scope <scope>`. Cases:
  1. `user`: exit 0; `$tmp/clog` has `claude plugin marketplace add <home>/backroom/claude/marketplace --scope user` and `claude plugin install backroom@backroom-local --scope user`; `<home>/backroom/claude-scopes` has `cproj user`; `$tmp/chome/.claude` does not exist.
  2. Again with `STUB_MKT_LIST=backroom-local` and `STUB_PLUGIN_LIST=backroom@backroom-local`: the log has `plugin marketplace update backroom-local` and `plugin update backroom@backroom-local --scope user`, and no `marketplace add`.
  3. `repo`: the log has `--scope local` for both commands, and the stub was run with its working directory the repo (have the stub append `pwd` to a second log); `git -C repo-c check-ignore -q .claude/settings.local.json` succeeds (the stub writes that file; if the repo's ignore rules do not cover it, `.git/info/exclude` now does).
  4. No `--claude-scope`: no `claude plugin` line in the log; `claude-scopes` has no `cproj` line.
  5. `--claude-scope user` with `--target hermes`, and `--claude-scope everywhere`: non-zero exit before any change (no registry file).
  6. `STUB_PLUGIN_FAIL=3` with `user`: non-zero exit, output names `claude plugin install`.
  7. No flags after case 1: the log again has the `user` install or update; one `user` install per run even with two `user` projects (register a second claude project with `user` first).

- [ ] **Step 2: Run** `bash tests/test_install.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: Parse the option.** Add `--claude-scope)` next to `--target)` (needs a value; `CSCOPE=$2`). After the target checks: `--claude-scope` only with `MODE=one`; value must be `none|user|repo`; and the project's target (given or saved) must be `claude` or `both`, else stop with `--claude-scope needs --target claude or both`.

- [ ] **Step 4: Scopes file** `CSCOPES="$H/backroom/claude-scopes"` with `cs_get <name>` (default `none`) and `cs_set <name> <scope>`, written like `tgt_get`/`tgt_set`.

- [ ] **Step 5: Install into Claude Code.** After `install_claude_shared` (so the marketplace is built), run a new `install_claude_scopes`:

```bash
claude_plugin() { # claude_plugin <dir> <args...>: one claude plugin command, stop on failure
  local d=$1 o; shift
  o=$(cd "$d" && "${CLAUDE_BIN:-claude}" plugin "$@" 2>&1) || { printf '%s\n' "$o" >&2; stop "claude plugin $* failed" "Fix the error above, then run install.sh again"; }
}
plugin_into() { # plugin_into <user|local> <dir to run in>
  local s=$1 d=$2 m="$H/backroom/claude/marketplace"
  if (cd "$d" && "${CLAUDE_BIN:-claude}" plugin marketplace list 2>/dev/null) | grep -q 'backroom-local'; then
    claude_plugin "$d" marketplace update backroom-local
  else
    claude_plugin "$d" marketplace add "$m" --scope "$s"
  fi
  if (cd "$d" && "${CLAUDE_BIN:-claude}" plugin list 2>/dev/null) | grep -q 'backroom@backroom-local'; then
    claude_plugin "$d" update backroom@backroom-local --scope "$s"
  else
    claude_plugin "$d" install backroom@backroom-local --scope "$s"
  fi
  did "Claude Code plugin backroom ($s scope${3:+, $3})"
}
```

  For `MODE=one`: if `CSCOPE` is given, `cs_set "$P_NAME" "$CSCOPE"`. Then for the projects of this run (the one project, or every registered `claude`/`both` project in `all` mode): collect the scope with `cs_get`; if any is `user`, call `plugin_into user "$HOME"` once; for each `repo` project, call `plugin_into local "<repo>" "<name>"` and then, if `git -C <repo> check-ignore -q .claude/settings.local.json` fails, append `.claude/settings.local.json` to `<repo>/.git/info/exclude`.

- [ ] **Step 6: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 7: Commit** `git add install.sh tests/test_install.sh && git commit -m "feat: install.sh --claude-scope installs the Backroom plugin into Claude Code"`

---

### Task 6: The PM offers `--open-pr`; live checks and docs

**Files:**
- Modify: `claude-plugin/pm.md`, `tests/test_repo.sh`, `tests/check_install.sh`, `tests/test_check_install.sh`, `docs/usage.md`, `docs/setup.md`, `CHANGELOG.md`

- [ ] **Step 1: Failing checks.** `tests/test_repo.sh`: `has claude-plugin/pm.md 'backroom-claude --open-pr <slug>'` stays; add `has claude-plugin/pm.md 'asks the owner to approve the push'` and `lacks claude-plugin/pm.md 'You do not push and you do'`. `tests/test_check_install.sh`: a project `cp1` with target `claude` and scope `user`, a fake `claude` whose `plugin list` prints `STUB_PLUGIN_LIST`; expect FAIL `cp1: Claude Code plugin is installed (user)` with an empty list, ok with `backroom@backroom-local` in it. `tests/test_docs.sh`: `mentions docs/usage.md '/backroom:pm'`, `mentions docs/setup.md '--claude-scope'`.

- [ ] **Step 2: Run** `bash tests/run.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: `claude-plugin/pm.md`.** In the final-review step, replace the paragraph from "Then wait. Do not promote until the owner says so. You do not push and you do not open the pull request: the owner runs that command." with:

```markdown
Then ask the owner whether to open the pull request now. On yes, run
`backroom-claude --open-pr <slug>` from the repo. Backroom's hook asks the owner to approve the push;
if the owner declines, say the command to run later and stop. Print the PR link.
Then wait. Do not promote until the owner says so. You never push in any
other way, never force push, and never push `main` or `dev`.
```

Also change "Never push." in the Never list and the promotion section to "Never push, except `backroom-claude --open-pr` when the owner says yes."

- [ ] **Step 4: `tests/check_install.sh`.** In `claude_project`, read the scope (`sed -n "s/^$n //p" "$H/backroom/claude-scopes"`, default `none`); for `user` or `repo`, `check "$n: Claude Code plugin is installed ($scope)" sh -c '(cd "$1" && "${CLAUDE_BIN:-claude}" plugin list 2>/dev/null) | grep -q "backroom@backroom-local"' _ "<dir>"` with dir `$HOME` for user and the repo for repo.

- [ ] **Step 5: Docs.**
  - `docs/usage.md`, Claude Code session section: `backroom-claude` with no path (inside the repo or a worktree); `/backroom:pm [first request]` in plain `claude` when installed with a scope, and that plain `claude` keeps your permission prompts; pushes ask you, and what stays blocked (the list from Global Constraints, in plain words); the PM offers to run `--open-pr`.
  - `docs/setup.md`, Claude target section: `--claude-scope none|user|repo`, what each does (`claude plugin` commands, never hand-written files; `repo` uses `.claude/settings.local.json`, kept out of git); saved in `backroom/claude-scopes`; `install.sh` with no flags updates it; to remove: `claude plugin uninstall backroom@backroom-local --scope user` (or `--scope local` in the repo).
  - `CHANGELOG.md` Unreleased, `### Added`: one line each for the three changes.

- [ ] **Step 6: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 7: Commit** `git add claude-plugin/pm.md tests docs CHANGELOG.md && git commit -m "docs: /backroom:pm, --claude-scope and push approval"`

---

### Task 7: The push guard asks only for exact safe forms

Added 2026-12-02 after the final review (`t_0cf63d3a`) found two more pushes of `main` that the guard only asked about: `b=main; git push origin "$b"` and `git checkout main && git push origin`. Owner decision: `docs/superpowers/need-review/2026-12-02-push-guard-allowlist.md`. The guard becomes an allowlist (spec story 4 scenario 2c, FR-005).

**Files:**
- Modify: `claude-plugin/hooks/push-guard`, `tests/test_push_guard.sh`
- Create: a decision record in `docs/superpowers/decisions/` for any choice the plan does not make

- [ ] **Step 1: Failing tests.** In `tests/test_push_guard.sh`, using valid hook JSON as the existing tests do, with the project checkout on `feature/x` (no upstream) unless a case says otherwise:
  - ask: `git push -u origin feature/x`, `git push --set-upstream origin feature/x`, `git push origin feature/x`, `git push origin fix-1.2_b`, `git push` (on `feature/x`, no upstream), `git push` (on `feature/x` with upstream `origin/feature/x`), `backroom-claude --open-pr my-feature`.
  - deny, each with a reason that contains `git push -u origin <branch>`: `b=main; git push origin "$b"`, `b=dev; git push origin "$b"`, `git push origin $b`, `git checkout main && git push origin`, `git switch dev && git push origin`, `git push origin "feature/x"`, `git push origin feature/x; echo hi`, `git push origin feature/x && echo hi`, `echo hi && git push origin feature/x`, `git push origin main`, `git push origin dev`, `git push origin HEAD`, `git push origin refs/heads/feature/x`, `git push origin feature/x:main`, `git push upstream feature/x`, `git push -f origin feature/x`, `git push --no-verify origin feature/x`, `git push origin feature/x feature/y`, `git push origin \\<newline>feature/x`, `git -c push.default=matching push`, `backroom-claude --open-pr main`, `backroom-claude --open-pr x; git push origin main`, `GIT_DIR=.git git push origin feature/x`.
  - deny `git push` when: the checkout is on `main`; on `dev`; detached; on `feature/x` with upstream `origin/main`; with `push.default` set to `matching` or `upstream`.
  - deny `git push origin feature/x` when the repo has `remote.origin.push` set.
  - deny for unreadable input holding `push`; nothing for unreadable input without it.
  - none: `git stash push -m x`, `git status`, `echo push`, and any push in an unregistered or Hermes-only repo.
  Remove or rewrite the existing tests that expect `ask` for forms that are now denied (for example `cd sub && git push origin feature/x` and continued feature pushes).

- [ ] **Step 2: Run** `bash tests/test_push_guard.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: Rewrite the decision part of `push-guard`.** Keep the input reading, `backroom-project` check and JSON output. Replace the parsing and deny lists with:
  - A command is a push if, after removing every `stash push`, it matches `(^|[^[:alnum:]_-])push([^[:alnum:]_-]|$)` and holds `git`, or it holds `--open-pr`. Not a push: print nothing.
  - Trim leading and trailing spaces and squeeze runs of spaces to one. Ask only if the whole command then matches one of these anchored regexes; anything else is denied:
    - `^git push (-u |--set-upstream )?origin ([A-Za-z0-9][A-Za-z0-9._/-]*)$` with the branch not `main`, `dev`, `HEAD`, not starting with `refs/`, and `git -C "$cwd" config --get-all remote.origin.push` empty;
    - `^git push$` with the checks of story 4 scenario 2c (`git -C "$cwd" symbolic-ref -q --short HEAD`, `git -C "$cwd" rev-parse --abbrev-ref --symbolic-full-name @{u}`, `git -C "$cwd" config push.default`);
    - `^backroom-claude --open-pr ([a-z0-9][a-z0-9-]*)$` with the slug not `main` or `dev`.
  - Match: `ask`, reason `Backroom: push needs your OK`. No match: `deny`, reason `Backroom: only these pushes are allowed here: git push -u origin <branch>, git push origin <branch>, git push (on a feature branch), backroom-claude --open-pr <slug>. Run one of them by itself from the project folder.`
  - Unreadable input holding `push`: `deny` with the same reason.
  - bash 3.2, sed and grep only.

- [ ] **Step 4: Docs.** In `docs/usage.md`, replace the list of blocked pushes with the list of allowed forms and the sentence that every other push is blocked.

- [ ] **Step 5: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 6: Commit** `git add claude-plugin/hooks/push-guard tests/test_push_guard.sh docs/usage.md docs/superpowers/decisions && git commit -m "fix: the push guard asks only for exact safe push forms"`

---

### Task 8: Bare `git push` is denied

Added 2026-12-02 after the final review (`t_201057b3`) reproduced a bare `git push` that the guard asked about but that pushed `HEAD -> main` to another remote (`branch.feature/x.pushRemote=other`, `remote.other.push=HEAD:main`). Owner decision: `docs/superpowers/need-review/2026-12-02-push-guard-no-bare-push.md`. Spec story 4 scenario 2c.

**Files:**
- Modify: `claude-plugin/hooks/push-guard`, `tests/test_push_guard.sh`, `docs/usage.md`, `claude-plugin/pm.md` (only if it tells anyone to run a bare `git push`)

- [ ] **Step 1: Failing tests.** In `tests/test_push_guard.sh`:
  - Change every case that expects `ask` for a bare `git push` to expect `deny`, with a reason that contains `git push -u origin <branch>`.
  - Add an executable regression with two local bare remotes (`origin` and `other`) and the project checkout on `feature/x`: set `push.default=current`, `branch.feature/x.pushRemote=other`, `remote.other.push=HEAD:main`; feed the hook valid JSON for `git push`; expect `deny`. Do not run that push.
  - Add: `git push origin feature/x` is denied when `remote.origin.mirror` is `true`, and still asks when neither `remote.origin.push` nor `remote.origin.mirror` is set, even with `branch.feature/x.pushRemote=other` and `remote.pushDefault=other` set (an explicit `origin` wins). Then run that exact `git push origin feature/x` against the local bare remotes and check that `other` has no `refs/heads/main` and `origin` has only `refs/heads/feature/x`.
  - Keep every other existing case.

- [ ] **Step 2: Run** `bash tests/test_push_guard.sh`. Expected: the new and changed lines FAIL.

- [ ] **Step 3: `push-guard`.** Remove the `^git push$` allowed form and its checks. Add `remote.origin.mirror` to the checks of the `git push [-u|--set-upstream] origin <branch>` form (deny when `git -C "$cwd" config --get remote.origin.mirror` is `true`). Change the deny reason's list to: `git push -u origin <branch>, git push origin <branch>, backroom-claude --open-pr <slug>`.

- [ ] **Step 4: Docs.** `docs/usage.md`: remove bare `git push` from the allowed forms and say why in one sentence. Check that `claude-plugin/pm.md` and the two agent files do not tell anyone to run a bare `git push`.

- [ ] **Step 5: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 6: Commit** `git add claude-plugin tests/test_push_guard.sh docs/usage.md && git commit -m "fix: the push guard denies a bare git push"`

---

### Task 9: Quoted spellings count as pushes; branch protection in the docs

Added 2026-12-02 after the final review (`t_eaf5e9e2`) found that `git pu""sh origin HEAD:main` and `git p'u'sh origin HEAD:dev` got no decision from the guard (bash removes the quotes; the guard looked for the plain word `push`). Owner decision: `docs/superpowers/need-review/2026-12-02-push-guard-scope-and-branch-protection.md`. Spec story 4 scenario 2d, SC-003, Assumptions.

**Files:**
- Modify: `claude-plugin/hooks/push-guard`, `tests/test_push_guard.sh`, `docs/setup.md`, `docs/usage.md`

- [ ] **Step 1: Failing tests.** In `tests/test_push_guard.sh`, with valid hook JSON in a registered project on `feature/x`:
  - deny (not "no decision"), with the allowed-forms reason: `git pu""sh origin HEAD:main`, `git p'u'sh origin HEAD:dev`, `git pu""sh origin feature/x`, `g""it push origin feature/x`, `"git" push origin feature/x`, `git "push" origin feature/x`, `g\\it push origin main` (a backslash inside `git`), `git pu\\sh origin main`, `GIT=git; $GIT push origin main`, `git $(echo push) origin main`.
  - deny: `grep -n push README.md`, `echo push`, `git log --grep=push`.
  - still ask: `git push -u origin feature/x`, `git push origin feature/x`, `backroom-claude --open-pr my-feature`.
  - still none: `git status`, `ls`, `echo hi`, and any of the deny cases above in an unregistered repo.
  - An executable check against two disposable local bare remotes: for each deny case above that git would run as a push, confirm the hook denies it and that, without running it, the remotes have no `main` or `dev`.

- [ ] **Step 2: Run** `bash tests/test_push_guard.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: `push-guard`.** Detection works on a copy of the command with every `'`, `"` and `\` removed (`tr -d`). The command counts as a push if that copy holds the word `push` (as the current regex `P` matches) or `--open-pr`; also if the original command holds `$` or a backtick and the copy holds `push` anywhere. Drop the requirement that the word `git` also appear, and drop the `stash push` exception only if keeping it lets a quoted push through; if you keep it, make it match only the exact unquoted `git stash push`. The allowlist still reads the original command, unquoted forms only, as now. Keep bash 3.2, sed, grep and tr only.

- [ ] **Step 4: Docs.**
  - `docs/setup.md`, Claude target section: a short "Protect main and dev on GitHub" part. The push guard is a safety net, not a sandbox; turn on branch protection for `main` and `dev` on the project's GitHub repo (Settings → Branches → Add rule: require a pull request before merging, block force pushes, do not allow deletions). Private repos need GitHub Pro (or make the repo public).
  - `docs/usage.md`: one sentence that the guard also blocks any shell command that mentions `push` other than the allowed forms, so agents use Grep and Read for searching.

- [ ] **Step 5: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 6: Commit** `git add claude-plugin/hooks/push-guard tests/test_push_guard.sh docs/setup.md docs/usage.md && git commit -m "fix: quoted spellings of push count as pushes; document branch protection"`

---

### Task 10: The hook command works from a path with a space

Added 2026-12-02 after the owner's interactive check (record `docs/superpowers/decisions/2026-12-02-interactive-push-check.md`): with the plugin loaded from `/Volumes/Patriot 1TB/...`, Claude Code ran the hook command `${CLAUDE_PLUGIN_ROOT}/hooks/push-guard` through `/bin/sh` unquoted, so it failed with `/bin/sh: /Volumes/Patriot: No such file or directory` (exit 127). Claude Code treats a failed hook as non-blocking, so `git push -u origin feature/x` ran with no prompt. Spec story 4 scenario 1, FR-005.

**Files:**
- Modify: `claude-plugin/hooks/hooks.json`, `tests/test_push_guard.sh`, `tests/test_install.sh` (if it builds the plugin into a path you can choose)

- [ ] **Step 1: Failing test.** In `tests/test_push_guard.sh`, copy `claude-plugin/` to a temporary folder whose path holds a space (for example `"$tmp/plug in/claude-plugin"`). Read the hook's `command` string from the copied `hooks.json`, replace `${CLAUDE_PLUGIN_ROOT}` with the copied plugin folder exactly as Claude Code does (plain text substitution, no quoting), and run the result with `/bin/sh -c`, feeding valid hook JSON for `git push origin main` in a registered project. Expected: exit 0 and a `deny` decision. Also run it for `git push -u origin feature/x` and expect `ask`. Add a static check that every `command` in `hooks.json` that uses `${CLAUDE_PLUGIN_ROOT}` has it inside double quotes.

- [ ] **Step 2: Run** `bash tests/test_push_guard.sh`. Expected: the new lines FAIL with exit 127.

- [ ] **Step 3: Fix** `claude-plugin/hooks/hooks.json`: the command becomes `"\"${CLAUDE_PLUGIN_ROOT}/hooks/push-guard\""` (the path in double quotes inside the JSON string). Check `claude-plugin/commands-header.md` keeps its inline line quoted (it already is) and that nothing else runs a plugin path unquoted (`grep -rn 'CLAUDE_PLUGIN_ROOT' claude-plugin install.sh bin`).

- [ ] **Step 4: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 5: Commit** `git add claude-plugin/hooks/hooks.json tests && git commit -m "fix: quote the plugin root in the hook command"`

---

### Task 11: Allowed feature-branch pushes run without a prompt

Added 2026-12-02. The owner skipped the interactive approval check and decided that agents push feature branches without asking (`docs/superpowers/need-review/2026-12-02-feature-push-without-prompt.md`). Spec story 4 scenarios 1, 2c and 2d, FR-005, FR-013, SC-003.

**Files:**
- Modify: `claude-plugin/hooks/push-guard`, `tests/test_push_guard.sh`, `claude-plugin/pm.md`, `tests/test_repo.sh`, `docs/usage.md`, `CHANGELOG.md`

- [ ] **Step 1: Failing tests.**
  - `tests/test_push_guard.sh`: every case that expects `ask` now expects no output (exit 0), including the allowed forms through `/bin/sh` from the space-in-path copy. Every `deny` case stays `deny`. Add a check that the guard's source has no `say ask` and no `"ask"` left.
  - `tests/test_repo.sh`: `has claude-plugin/pm.md 'runs \`backroom-claude --open-pr <slug>\` itself'`; `lacks claude-plugin/pm.md 'asks the owner to approve the push'`; `lacks claude-plugin/pm.md 'when the owner says yes'`; and that `claude-plugin/agents/backroom-developer.md` and `backroom-reviewer.md` still say they never push.

- [ ] **Step 2: Run** `bash tests/run.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: `push-guard`.** Where it now prints `ask` for an allowed form (the `git push [-u|--set-upstream] origin <branch>` form and `backroom-claude --open-pr <slug>`), exit 0 with no output instead. Change nothing else: every deny stays. Update the header comment.

- [ ] **Step 4: `claude-plugin/pm.md`.** In the final-review step: on `APPROVED`, write the PR file, then run `backroom-claude --open-pr <slug>` from the repo yourself (no question to the owner) and send the summary with the PR link, ending with "Merge the PR on GitHub, then say `promote`." If the command fails, send the owner its output and stop. In the Never list and the promotion section: "Never push, except `backroom-claude --open-pr <slug>` after the final review approves."

- [ ] **Step 5: Docs.** `docs/usage.md`, Pushes section: the allowed forms run with no prompt in the launcher (in plain `claude` your own permission settings decide); every other push is blocked; after the final review the PM opens the PR itself. Recommend GitHub branch protection for `main` and `dev` (link the setup section). `CHANGELOG.md`: change the push line to say feature-branch pushes in the allowed forms run and the PM opens the PR.

- [ ] **Step 6: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 7: Commit** `git add claude-plugin tests docs CHANGELOG.md && git commit -m "feat: allowed feature-branch pushes run without a prompt; PM opens the PR"`
