# Remove the PM from Claude Code Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The `/backroom:*` kit is the only Backroom flow in Claude Code: the PM session, its two subagents, its launcher and the push guard are gone, and an upgrade cleans them up.

**Architecture:** `install.sh` builds the Claude Code plugin from `claude-plugin/`. It stops adding the PM, the hook and `backroom.conf`, and a new function `remove_old_pm` deletes what older installs left. The live check is changed first, because it reads files that the second task deletes.

**Tech Stack:** bash 3.2, Markdown, git. Tests are plain bash scripts.

**Spec:** `docs/superpowers/specs/2026-12-24-remove-claude-pm-design.md`

## Global Constraints

- `bash tests/run.sh` from the repo root must print `ALL PASSED`. It takes several minutes: allow 10.
- Shell scripts are bash, use `set -u` and `pipefail`, and must run on the bash 3.2 that ships with macOS. No new dependencies.
- Work in `.worktrees/feature/remove-claude-pm` on `feature/remove-claude-pm`. Never push, never merge, never commit to `dev` or `main`.
- Do not read or write `~/.hermes` or `~/.ssh`. Never run `install.sh` or `tests/check_install.sh` for real: the tests run them in a sandbox.
- Do not change `profiles/`, `bin/run-claude.sh`, `bin/run-opencode.sh`, `claude/settings.json`, or the kit's own commands, skills, subagents and scripts.
- Old specs, plans and decisions stay as they are.

## How to use the diffs

Each edit is a unified diff that was tried on this branch, and the whole suite passed with all of them. Apply one by saving the block to a file outside the repo and running `git apply <file>`, or make the same edit by hand. If a hunk does not apply because the branch moved on, make the edit by hand; do not force it.

## File Structure

| File | Change | Task |
|---|---|---|
| `tests/check_install.sh`, `tests/test_check_install.sh` | The live check looks at the kit, and that the old PM is gone | 1 |
| `install.sh` | No PM, launcher, hook or `backroom.conf`; new `remove_old_pm` | 2 |
| `claude-plugin/.claude-plugin/plugin.json` | New description | 2 |
| `tests/test_install.sh`, `tests/test_repo.sh` | Checks for the new plugin, the upgrade and the deleted files | 2 |
| `claude-plugin/pm.md`, `commands-header.md`, `hooks/`, `bin/backroom-project`, `agents/backroom-developer.md`, `agents/backroom-reviewer.md` | Deleted | 2 |
| `bin/backroom-claude`, `claude/session-settings.json` | Deleted | 2 |
| `tests/test_backroom_claude.sh`, `tests/test_push_guard.sh` | Deleted | 2 |
| `README.md`, `INSTALL.md`, `CHANGELOG.md`, `docs/*.md`, `tests/test_docs.sh` | The kit is the only Claude Code flow | 3 |

---

### Task 1: The live check looks at the kit

**Files:**
- Modify: `tests/check_install.sh`
- Test: `tests/test_check_install.sh`

**Interfaces:**
- Consumes: `check <label> <command...>` and `same_as_ref <repo path> <installed file>`, already in `tests/check_install.sh`.
- Produces: `claude_shared <label>`, which prints `<label>: claude kit matches <ref>` and `<label>: the old Claude Code PM is gone`.

- [ ] **Step 1: Change the test**

~~~~diff
diff --git a/tests/test_check_install.sh b/tests/test_check_install.sh
index b63c38c..38a45a2 100644
--- a/tests/test_check_install.sh
+++ b/tests/test_check_install.sh
@@ -87,25 +87,26 @@ cp bin/run-claude.sh "$H/profiles/developer-shop/bin/run-claude.sh"
 mkrepo_on_dev "$tmp/cs"
 printf 'cs %s\n' "$tmp/cs" >> "$H/backroom/projects"
 echo 'cs claude' >> "$H/backroom/targets"
-mkdir -p "$H/backroom/claude/plugin/.claude-plugin" "$tmp/home/.local/bin"
-cp claude/settings.json "$H/backroom/claude/settings.json"
-cp claude-plugin/pm.md "$H/backroom/claude/pm.md"
-cp claude-plugin/.claude-plugin/plugin.json "$H/backroom/claude/plugin/.claude-plugin/plugin.json"
-echo "$tmp/sp" > "$H/backroom/claude/superpowers-dir"
-echo "$PWD" > "$H/backroom/claude/backroom-home"
-cp bin/backroom-claude "$tmp/home/.local/bin/backroom-claude"
+kit="$H/backroom/claude/marketplace/backroom/commands"
+mkdir -p "$kit"
+cp claude-plugin/commands/init.md "$kit/init.md"
 out=$(run_check)
 expect ok   "shop: claude runner matches HEAD"
-expect ok   "cs: claude pm.md matches HEAD"
-expect ok   "cs: claude settings match HEAD"
-expect ok   "cs: backroom-claude matches HEAD"
+expect ok   "cs: claude kit matches HEAD"
+expect ok   "cs: the old Claude Code PM is gone"
 expect ok   "cs: dev branch exists"
 if grep -Fq 'cs: pm has a Telegram token' <<<"$out"; then bad "a claude project has no Hermes checks"; else ok "a claude project has no Hermes checks"; fi
-if grep -Fq 'shop: claude pm.md' <<<"$out"; then bad "a hermes project has no Claude Code checks"; else ok "a hermes project has no Claude Code checks"; fi
-echo '# edited' >> "$H/backroom/claude/pm.md"
+if grep -Fq 'shop: claude kit' <<<"$out"; then bad "a hermes project has no Claude Code checks"; else ok "a hermes project has no Claude Code checks"; fi
+echo '# edited' >> "$kit/init.md"
 out=$(run_check)
-expect FAIL "cs: claude pm.md matches HEAD"
-cp claude-plugin/pm.md "$H/backroom/claude/pm.md"
+expect FAIL "cs: claude kit matches HEAD"
+cp claude-plugin/commands/init.md "$kit/init.md"
+for f in "$kit/pm.md" "$H/backroom/claude/pm.md"; do
+  echo '# old' > "$f"
+  out=$(run_check)
+  expect FAIL "cs: the old Claude Code PM is gone"
+  rm "$f"
+done
 out=$(run_check)
 expect ok   "shop: developer runner matches HEAD"
 expect ok   "shop: developer runner is executable"
@@ -191,9 +192,8 @@ echo user > "$H/backroom/claude-global"
 export STUB_PLUGIN_LIST="$(pblock user '✔ enabled')"
 out=$(run_check)
 expect ok   "global: Claude Code plugin is installed (user)"
-expect ok   "global: claude pm.md matches HEAD"
-expect ok   "global: claude settings match HEAD"
-expect ok   "global: backroom-claude matches HEAD"
+expect ok   "global: claude kit matches HEAD"
+expect ok   "global: the old Claude Code PM is gone"
 if grep -Fq 'cp1: Claude Code plugin' <<<"$out"; then bad "a global install has no per-repo plugin check"; else ok "a global install has no per-repo plugin check"; fi
 if [ "$(sort -u "$tmp/plugin-pwd")" = "$tmp/home" ]; then ok "the global plugin is checked in the home folder"; else bad "the global plugin is checked in the home folder"; fi
 export STUB_PLUGIN_LIST="$(pblock local '✔ enabled')"
@@ -212,9 +212,8 @@ rm -f "$H/backroom/projects"
 out=$(run_check)
 case "$out" in *"INSTALL OK"*) ok "a global install with no registry is OK" ;; *) bad "a global install with no registry is OK: $out" ;; esac
 if grep -Fq 'No such file' <<<"$out"; then bad "a missing registry prints no error"; else ok "a missing registry prints no error"; fi
-echo 'claude-plugin edited' >> "$H/backroom/claude/settings.json"
+echo '# edited' >> "$kit/init.md"
 out=$(run_check)
-expect FAIL "global: claude settings match HEAD"
-cp claude/settings.json "$H/backroom/claude/settings.json"
+expect FAIL "global: claude kit matches HEAD"
 
 if [ "$fail" -eq 0 ]; then echo "check_install tests passed"; else exit 1; fi
~~~~

- [ ] **Step 2: Run it and see it fail**

Run: `bash tests/test_check_install.sh | grep '^FAIL'`
Expected: `FAIL` lines for `cs: claude kit matches HEAD` and `cs: the old Claude Code PM is gone`, because the check does not print them yet.

- [ ] **Step 3: Change the check**

~~~~diff
diff --git a/tests/check_install.sh b/tests/check_install.sh
index ad4a222..5475c1e 100644
--- a/tests/check_install.sh
+++ b/tests/check_install.sh
@@ -112,13 +112,17 @@ hermes_project() { # hermes_project <name> <repo path>
   check "$n: checkout is on dev" test "$(git -C "$path" rev-parse --abbrev-ref HEAD 2>/dev/null)" = dev
 }
 
+# The files every Claude Code install shares: the kit from $REF, and nothing left of the old PM.
+claude_shared() { # claude_shared <label>
+  local c="$H/backroom/claude"
+  check "$1: claude kit matches $REF" same_as_ref claude-plugin/commands/init.md "$c/marketplace/backroom/commands/init.md"
+  check "$1: the old Claude Code PM is gone" test ! -e "$c/pm.md" -a ! -e "$c/marketplace/backroom/commands/pm.md"
+}
 # One project's Claude Code files. The files are shared; the dev branch is also
 # checked here only when no Hermes part checks it.
 claude_project() { # claude_project <name> <repo path> <target>
   local n=$1 path=$2
-  check "$n: claude pm.md matches $REF" same_as_ref claude-plugin/pm.md "$H/backroom/claude/pm.md"
-  check "$n: claude settings match $REF" same_as_ref claude/settings.json "$H/backroom/claude/settings.json"
-  check "$n: backroom-claude matches $REF" same_as_ref bin/backroom-claude "$HOME/.local/bin/backroom-claude"
+  claude_shared "$n"
   if ! has_hermes "$3"; then check "$n: dev branch exists" git -C "$path" show-ref --verify --quiet refs/heads/dev; fi
   # Without a global install (install.sh's marker), the plugin is in the repo, enabled at local scope.
   [ -f "$GLOBAL" ] || check "$n: Claude Code plugin is installed (repo)" plugin_enabled "$path" local
@@ -143,9 +147,7 @@ done 3< <(cat "$REG" 2>/dev/null)
 
 # The global install: the shared Claude Code files and the plugin at user scope, run from the home folder.
 if [ -f "$GLOBAL" ]; then
-  check "global: claude pm.md matches $REF" same_as_ref claude-plugin/pm.md "$H/backroom/claude/pm.md"
-  check "global: claude settings match $REF" same_as_ref claude/settings.json "$H/backroom/claude/settings.json"
-  check "global: backroom-claude matches $REF" same_as_ref bin/backroom-claude "$HOME/.local/bin/backroom-claude"
+  claude_shared global
   check "global: Claude Code plugin is installed (user)" plugin_enabled "$HOME" user
 fi
 
@@ -169,8 +171,7 @@ fi
 if [ "${1:-}" = "--rerun" ]; then
   # install.sh with no flags updates every project and keeps each one's token.
   snapshot() {
-    for f in "$INSTR" "$OC/AGENTS.md" "$OC/instructions.md" "$H/config.yaml" "$REG" "$H/backroom/targets" \
-      "$H/backroom/claude"/{settings.json,pm.md,superpowers-dir,backroom-home} "$HOME/.local/bin/backroom-claude"; do
+    for f in "$INSTR" "$OC/AGENTS.md" "$OC/instructions.md" "$H/config.yaml" "$REG" "$H/backroom/targets"; do
       [ -f "$f" ] && shasum "$f"
     done
     find "$H/backroom/claude/marketplace" -type f -exec shasum {} + 2>/dev/null | sort
~~~~

- [ ] **Step 4: Run it and see it pass**

Run: `bash tests/test_check_install.sh | tail -1`
Expected: `check_install tests passed`

- [ ] **Step 5: Commit**

```bash
git add tests/check_install.sh tests/test_check_install.sh
git commit -m "test: the live check looks at the Claude kit, not the PM" -m "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 2: Remove the PM and clean up on upgrade

**Files:**
- Modify: `install.sh`, `claude-plugin/.claude-plugin/plugin.json`
- Delete: the ten files listed in step 4, and `tests/test_backroom_claude.sh`, `tests/test_push_guard.sh`
- Test: `tests/test_install.sh`, `tests/test_repo.sh`

**Interfaces:**
- Consumes: `did <message>`, `assemble_marketplace <dir>` and `from_ref <path>`, already in `install.sh`.
- Produces: `remove_old_pm <claude home>`. The summary line of a `claude` project ends with `run /backroom:init in Claude Code to start`.

- [ ] **Step 1: Delete the old tests and change the others**

```bash
git rm -q tests/test_backroom_claude.sh tests/test_push_guard.sh
```

~~~~diff
diff --git a/tests/test_install.sh b/tests/test_install.sh
index 34c7930..d75181f 100644
--- a/tests/test_install.sh
+++ b/tests/test_install.sh
@@ -957,8 +957,7 @@ if [ -f "$d/claude-plugin/.claude-plugin/plugin.json" ] && [ -f "$d/claude-plugi
   && [ -f "$d/claude-plugin/skills/constraint-driven-development/SKILL.md" ]; then
   ok "developer claude-plugin has the manifest and Backroom's skills"
 else bad "developer claude-plugin has the manifest and Backroom's skills"; fi
-if [ ! -e "$d/claude-plugin/pm.md" ]; then ok "developer claude-plugin has no pm.md"; else bad "developer claude-plugin has no pm.md"; fi
-# Headless runs keep the plugin they had: no command, no hook, no project check.
+# Headless runs keep the plugin they had: no command, no script.
 if [ ! -e "$d/claude-plugin/hooks" ] && [ ! -e "$d/claude-plugin/commands" ] && [ ! -e "$d/claude-plugin/bin" ]; then
   ok "developer claude-plugin has no hooks, commands or scripts"
 else bad "developer claude-plugin has no hooks, commands or scripts"; fi
@@ -1000,7 +999,7 @@ chmod +x "$tmp/stub/claude"
 raw_out -- --project "$tmp/repo-proj" --name backroom --target both >/dev/null
 if [ "$(grep '^backroom ' "$T")" = "backroom both" ]; then ok "--target both is saved"; else bad "--target both is saved"; fi
 if grep -Fxq 'TELEGRAM_BOT_TOKEN=fake-token' "$pm/.env"; then ok "both keeps the Hermes team"; else bad "both keeps the Hermes team"; fi
-if [ -s "$tmp/h/backroom/claude/pm.md" ] && [ -x "$tmp/home/.local/bin/backroom-claude" ]; then ok "both adds the Claude Code side"; else bad "both adds the Claude Code side"; fi
+if [ -s "$tmp/h/backroom/claude/marketplace/backroom/commands/init.md" ]; then ok "both adds the Claude Code side"; else bad "both adds the Claude Code side"; fi
 raw_out -- >/dev/null
 if [ "$(grep '^backroom ' "$T")" = "backroom both" ]; then ok "install.sh with no flags keeps each target"; else bad "install.sh with no flags keeps each target"; fi
 raw_out -- --project "$tmp/repo-proj" --name backroom >/dev/null
@@ -1048,33 +1047,33 @@ c="$tmp/hc/backroom/claude"
 if [ "$rc" -eq 0 ]; then ok "claude target installs with no Hermes, token or owner id"; else bad "claude target installs with no Hermes, token or owner id: $out"; fi
 if [ ! -d "$tmp/hc/profiles" ]; then ok "claude target creates no Hermes profiles"; else bad "claude target creates no Hermes profiles"; fi
 if [ ! -e "$tmp/instr-c.md" ]; then ok "claude target leaves opencode alone"; else bad "claude target leaves opencode alone"; fi
-for f in settings.json session-settings.json pm.md superpowers-dir backroom-home \
-  marketplace/backroom/.claude-plugin/plugin.json marketplace/backroom/agents/backroom-developer.md marketplace/backroom/agents/backroom-reviewer.md \
-  marketplace/backroom/skills/drawio/SKILL.md marketplace/backroom/skills/constraint-driven-development/SKILL.md; do
+for f in marketplace/backroom/.claude-plugin/plugin.json marketplace/backroom/skills/drawio/SKILL.md marketplace/backroom/skills/constraint-driven-development/SKILL.md; do
   if [ -s "$c/$f" ]; then ok "claude home has $f"; else bad "claude home has $f"; fi
 done
-if [ "$(cat "$c/backroom-home")" = "$tmp/repo" ]; then ok "backroom-home names the Backroom repo"; else bad "backroom-home names the Backroom repo"; fi
-if [ ! -e "$c/marketplace/backroom/pm.md" ]; then ok "the plugin has no pm.md"; else bad "the plugin has no pm.md"; fi
 m="$c/marketplace"; pl="$m/backroom"
-for f in .claude-plugin/marketplace.json backroom/.claude-plugin/plugin.json backroom/commands/pm.md \
-  backroom/hooks/hooks.json backroom/hooks/push-guard backroom/bin/backroom-project backroom/backroom.conf \
-  backroom/agents/backroom-developer.md backroom/skills/drawio/SKILL.md \
+for f in .claude-plugin/marketplace.json backroom/.claude-plugin/plugin.json backroom/skills/drawio/SKILL.md \
   backroom/skills/brainstorming/SKILL.md backroom/skills/writing-plans/SKILL.md; do
   if [ -s "$m/$f" ]; then ok "plugin has $f"; else bad "plugin has $f"; fi
 done
 grep -q '"name": *"backroom-local"' "$m/.claude-plugin/marketplace.json" && ok "marketplace is backroom-local" || bad "marketplace is backroom-local"
 grep -Fq '"source":"./backroom"' "$m/.claude-plugin/marketplace.json" && ok "marketplace points at the plugin folder" || bad "marketplace points at the plugin folder"
-[ -x "$pl/hooks/push-guard" ] && [ -x "$pl/bin/backroom-project" ] && ok "plugin scripts are executable" || bad "plugin scripts are executable"
-grep -Fxq "registry=$tmp/hc/backroom/projects" "$pl/backroom.conf" && grep -Fxq "targets=$tmp/hc/backroom/targets" "$pl/backroom.conf" \
-  && grep -Fxq "backroom_home=$tmp/repo" "$pl/backroom.conf" && ok "backroom.conf names the registry, targets and home" || bad "backroom.conf names the registry, targets and home"
-head -n 1 "$pl/commands/pm.md" | grep -Fxq -- '---' && tail -n +2 "$pl/commands/pm.md" | grep -Fq "$(sed -n 1p claude-plugin/pm.md)" && ok "/backroom:pm holds the PM instructions" || bad "/backroom:pm holds the PM instructions"
-grep -Fq 'backroom-project' "$pl/commands/pm.md" && grep -Fq '$ARGUMENTS' "$pl/commands/pm.md" && ok "/backroom:pm checks the project first" || bad "/backroom:pm checks the project first"
+# remove-claude-pm: the kit is the only Claude Code flow. No PM, no launcher, no push guard.
+[ "$(ls "$pl/commands" | tr '\n' ' ')" = "build.md design.md e2e.md init.md plan.md review.md ship.md " ] \
+  && ok "the plugin has exactly the seven kit commands" || bad "the plugin has exactly the seven kit commands: $(ls "$pl/commands")"
+[ "$(ls "$pl/agents" | tr '\n' ' ')" = "backroom-kit-builder.md backroom-kit-reviewer.md " ] \
+  && ok "the plugin has exactly the two kit subagents" || bad "the plugin has exactly the two kit subagents: $(ls "$pl/agents")"
+for f in hooks bin/backroom-project backroom.conf; do
+  if [ ! -e "$pl/$f" ]; then ok "the plugin has no $f"; else bad "the plugin has no $f"; fi
+done
+if [ "$(ls "$c")" = marketplace ]; then ok "the claude home holds only the marketplace"; else bad "the claude home holds only the marketplace: $(ls "$c")"; fi
+if [ ! -e "$tmp/chome/.local/bin/backroom-claude" ]; then ok "no launcher is installed"; else bad "no launcher is installed"; fi
+if ! grep -Eqi 'PM|developer' "$m/.claude-plugin/marketplace.json" "$pl/.claude-plugin/plugin.json"; then ok "the plugin descriptions name the kit"; else bad "the plugin descriptions name the kit"; fi
 v=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$pl/.claude-plugin/plugin.json")
 case "$v" in 1.0.0+*) ok "plugin version names the install commit ($v)" ;; *) bad "plugin version names the install commit ($v)" ;; esac
 [ ! -e "$c/plugin" ] && ok "the old plugin folder is gone" || bad "the old plugin folder is gone"
 [ -f "$pl/skills/brainstorming/.installed-by-backroom" ] && ok "a bundled superpowers skill is marked" || bad "a bundled superpowers skill is marked"
 for f in commands/init.md commands/design.md commands/plan.md commands/build.md commands/review.md commands/e2e.md commands/ship.md \
-  commands/pm.md agents/backroom-kit-builder.md agents/backroom-kit-reviewer.md; do
+  agents/backroom-kit-builder.md agents/backroom-kit-reviewer.md; do
   if [ -s "$pl/$f" ]; then ok "plugin has kit file $f"; else bad "plugin has kit file $f"; fi
 done
 for s in backroom-kit-design backroom-kit-plan backroom-kit-review backroom-kit-deslop e2e-creation; do
@@ -1095,13 +1094,11 @@ kit_clash() { # kit_clash <ref> <path> <expected message>: a ref adding <path> s
 }
 kit_clash kitskill claude-plugin/skills/drawio/SKILL.md 'two skills would get the same plugin name, drawio'
 kit_clash kitsp claude-plugin/skills/brainstorming/SKILL.md 'two skills would get the same plugin name, brainstorming'
-kit_clash kitpm claude-plugin/commands/pm.md 'a kit command would replace /backroom:pm'
-if [ -x "$tmp/chome/.local/bin/backroom-claude" ] && cmp -s bin/backroom-claude "$tmp/chome/.local/bin/backroom-claude"; then ok "backroom-claude is on the PATH"; else bad "backroom-claude is on the PATH"; fi
 if grep -Fxq "cproj $tmp/repo-c" "$tmp/hc/backroom/projects" && grep -Fxq 'cproj claude' "$tmp/hc/backroom/targets"; then ok "the project is registered as claude"; else bad "the project is registered as claude"; fi
 if git -C "$tmp/repo-c" show-ref --verify --quiet refs/heads/dev; then ok "claude target creates dev"; else bad "claude target creates dev"; fi
 if [ "$(git -C "$tmp/repo-c" rev-parse --abbrev-ref HEAD)" = dev ]; then ok "claude target puts the checkout on dev"; else bad "claude target puts the checkout on dev"; fi
 if [ ! -e "$tmp/chome/.claude" ]; then ok "nothing is written to ~/.claude"; else bad "nothing is written to ~/.claude"; fi
-if printf '%s' "$out" | grep -Fq 'start it with: backroom-claude'; then ok "the summary says how to start a session"; else bad "the summary says how to start a session"; fi
+if printf '%s' "$out" | grep -Fq 'run /backroom:init in Claude Code to start'; then ok "the summary says how to start a session"; else bad "the summary says how to start a session"; fi
 if ! printf '%s' "$out" | grep -Fq 'gateway'; then ok "no gateway note for a claude-only install"; else bad "no gateway note for a claude-only install"; fi
 # No flags: the saved claude target is kept and still needs no Hermes.
 out=$(env -u BACKROOM_DEVELOPER_MODEL -u BACKROOM_REVIEWER_MODEL -u TELEGRAM_BOT_TOKEN -u TELEGRAM_OWNER_ID \
@@ -1305,4 +1302,34 @@ for s in repo none; do
   rm -rf "$tmp/repo-c/.claude"
 done
 
+# remove-claude-pm: an upgrade clears the old PM session's files, and only Backroom's own launcher
+old_pm() { # old_pm <home>: the files an install with the Claude Code PM left behind
+  local o="$1/backroom/claude" b="$tmp/chome/.local/bin"
+  mkdir -p "$o/marketplace/backroom/commands" "$o/marketplace/backroom/hooks" "$b"
+  for f in pm.md session-settings.json settings.json superpowers-dir backroom-home \
+    marketplace/backroom/commands/pm.md marketplace/backroom/hooks/push-guard marketplace/backroom/backroom.conf; do echo old > "$o/$f"; done
+  printf '#!/usr/bin/env bash\n# Starts a Backroom Claude Code session in a project repo, or (--open-pr)\n' > "$b/backroom-claude"
+}
+launcher="$tmp/chome/.local/bin/backroom-claude"
+clean_home() { # clean_home <home>: nothing of the PM is left, and the kit is there
+  [ "$(ls "$1/backroom/claude")" = marketplace ] && [ ! -e "$launcher" ] \
+    && [ ! -e "$1/backroom/claude/marketplace/backroom/commands/pm.md" ] && [ ! -e "$1/backroom/claude/marketplace/backroom/hooks" ] \
+    && [ ! -e "$1/backroom/claude/marketplace/backroom/backroom.conf" ] && [ -s "$1/backroom/claude/marketplace/backroom/commands/init.md" ]
+}
+old_pm "$tmp/hu1"
+out=$(global_out "$tmp/hu1"); rc=$?
+if [ "$rc" -eq 0 ] && clean_home "$tmp/hu1"; then ok "a global upgrade clears the old PM"; else bad "a global upgrade clears the old PM: $out"; fi
+out=$(global_out "$tmp/hu1"); rc=$?
+if [ "$rc" -eq 0 ] && clean_home "$tmp/hu1" && ! printf '%s' "$out" | grep -Fq 'removed'; then
+  ok "a second run has nothing left to clear"; else bad "a second run has nothing left to clear: $out"; fi
+old_pm "$tmp/hu2"
+out=$(proj_out "$tmp/hu2"); rc=$?
+if [ "$rc" -eq 0 ] && clean_home "$tmp/hu2"; then ok "a claude project's upgrade clears the old PM"; else bad "a claude project's upgrade clears the old PM: $out"; fi
+rm -rf "$tmp/repo-c/.claude"
+echo 'my own script' > "$launcher"
+out=$(global_out "$tmp/hu1"); rc=$?
+if [ "$rc" -eq 0 ] && [ "$(cat "$launcher")" = 'my own script' ] && printf '%s' "$out" | grep -Fq "left alone, $launcher is not Backroom's"; then
+  ok "a backroom-claude that is not Backroom's is left alone"; else bad "a backroom-claude that is not Backroom's is left alone: $out"; fi
+rm -f "$launcher"
+
 exit "$fail"
~~~~

~~~~diff
diff --git a/tests/test_repo.sh b/tests/test_repo.sh
index ffed91f..c2dd647 100644
--- a/tests/test_repo.sh
+++ b/tests/test_repo.sh
@@ -290,30 +290,9 @@ else echo "FAIL claude/settings.json denies all opencode.json denies"; fail=1
 fi
 has docs/superpowers/decisions/2026-11-29-claude-code-flags.md '**Decision**'
 
-# backroom-claude-auto-repo: session settings are the deny list minus git push
-if python3 - <<'EOF' 2>/dev/null
-import json
-a = json.load(open("claude/settings.json"))["permissions"]["deny"]
-b = json.load(open("claude/session-settings.json"))["permissions"]["deny"]
-assert "Bash(git push*)" not in b and sorted(b) == sorted(x for x in a if x != "Bash(git push*)")
-EOF
-then echo "ok   claude/session-settings.json is the deny list without git push"
-else echo "FAIL claude/session-settings.json is the deny list without git push"; fail=1; fi
-
-# backroom-claude-auto-repo: the /backroom:pm header
-h=claude-plugin/commands-header.md
-has $h 'backroom-project'
-has $h '$ARGUMENTS'
-has $h 'allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/bin/backroom-project:*)'
-# The one command allowed without a prompt (owner decision): no other allowed-tools entry.
-if [ -f $h ] && [ "$(grep -c 'allowed-tools' $h)" = 1 ] && [ "$(grep -c 'Bash(' $h)" = 1 ]; then
-  echo "ok   $h: no other allowed-tools entry"
-else
-  echo "FAIL $h: another allowed-tools entry"; fail=1
-fi
-# Every skill the PM or a subagent names as "`<name>` skill" is one the plugin carries:
+# Every skill a subagent names as "`<name>` skill" is one the plugin carries:
 # a Backroom skill, a kit skill in claude-plugin/skills, or one of the superpowers skills install.sh bundles.
-for f in claude-plugin/pm.md claude-plugin/agents/*.md; do
+for f in claude-plugin/agents/*.md; do
   for s in $(grep -o '`[a-z][a-z-]*` skill' "$f" | sed 's/^`\(.*\)` skill$/\1/'); do
     case "$s" in
       brainstorming|writing-plans) found=1 ;;
@@ -330,73 +309,10 @@ has profiles/developer/SOUL.md 'claude-code/'
 has profiles/developer/SOUL.md 'bash ~/.hermes/profiles/developer-<project>/bin/run-claude.sh'
 has profiles/developer/SOUL.md 'Never start `claude` yourself'
 
-# claude-code-support: session subagents
-a=claude-plugin/agents
-has $a/backroom-developer.md 'name: backroom-developer'
-has $a/backroom-developer.md 'BACKROOM SESSION TASK'
-has $a/backroom-developer.md 'constraint-driven-development'
-has $a/backroom-developer.md 'test-driven development'
-has $a/backroom-developer.md 'docs/superpowers/decisions/'
-has $a/backroom-developer.md 'docs/superpowers/need-review/'
-has $a/backroom-developer.md 'Never push'
-has $a/backroom-developer.md 'OUTCOME: DONE'
-has $a/backroom-developer.md 'OUTCOME: DEVIATION'
-has $a/backroom-developer.md 'OUTCOME: FAILED'
-has $a/backroom-reviewer.md 'name: backroom-reviewer'
-has $a/backroom-reviewer.md 'BACKROOM SESSION TASK'
-has $a/backroom-reviewer.md 'Round 1: read the diff before'
-has $a/backroom-reviewer.md 'Round 2: run the work'
-has $a/backroom-reviewer.md 'Round 3: audit strictly against the spec'
-has $a/backroom-reviewer.md 'It was introduced by this change'
-has $a/backroom-reviewer.md 'merge-tree --write-tree'
-has $a/backroom-reviewer.md 'OUTCOME: APPROVED'
-has $a/backroom-reviewer.md 'OUTCOME: CHANGES'
-has $a/backroom-reviewer.md 'OUTCOME: DEVIATION'
-has $a/backroom-reviewer.md 'Never edit the work under review'
-has $a/backroom-reviewer.md 'You change no remote.'
-lacks $a/backroom-reviewer.md 'git push'
-lacks $a/backroom-reviewer.md 'gh pr create'
-lacks $a/backroom-developer.md 'kanban_'
-lacks $a/backroom-reviewer.md 'kanban_'
-
-# claude-code-support: the session PM
-p=claude-plugin/pm.md
-has $p '# Backroom PM (Claude Code session)'
-has $p 'You never write code'
-has $p 'at most 10 questions per feature'
-has $p 'git -C "$repo" worktree add "$repo/.worktrees/feature/<slug>" -b feature/<slug> origin/dev'
-has $p 'templates/spec-template.md'
-has $p 'writing-plans'
-has $p 'Mode:'
-has $p 'Developer model:'
-has $p 'Reviewer model:'
-has $p 'backroom-developer'
-has $p 'backroom-reviewer'
-has $p 'BACKROOM SESSION TASK'
-has $p 'base: '
-has $p '`start: ` followed by'
-has $p 'Before every developer run, including a retry after FAILED or CHANGES'
-has $p 'log <start>..HEAD'
-lacks $p 'log <base>..HEAD'
-has $p 'A reviewer rejected the previous attempt'
-has $p 'A previous attempt failed'
-has $p 'docs/superpowers/need-review/'
-has $p 'backroom-pr-<slug>.md'
-has $p 'backroom-claude --open-pr <slug>'
-has $p 'runs `backroom-claude --open-pr <slug>` itself'
-lacks $p 'asks the owner to approve the push'
-lacks $p 'when the owner says yes'
-has $p 'as one plain command, by itself'
-lacks $p 'You do not push and you do'
-has $p 'Never push, except `backroom-claude --open-pr <slug>` after the final review approves.'
-has $p 'gh pr create --base main --head dev'
-has $p 'merge --ff-only origin/dev'
-has $p 'backroom-merge.lock'
-has $p 'Never push'
-lacks $p 'kanban'
-lacks $p 'Telegram'
-lacks $p '[SILENT]'
-lacks $p 'install.sh'
-lacks $p 'gateway'
+# remove-claude-pm: the kit is the only Claude Code flow
+for f in claude-plugin/pm.md claude-plugin/commands-header.md claude-plugin/hooks claude-plugin/bin/backroom-project \
+  claude-plugin/agents/backroom-developer.md claude-plugin/agents/backroom-reviewer.md bin/backroom-claude claude/session-settings.json; do
+  if [ -e "$f" ]; then echo "FAIL $f is gone"; fail=1; else echo "ok   $f is gone"; fi
+done
 
 exit "$fail"
~~~~

- [ ] **Step 2: Run them and see them fail**

Run: `bash tests/test_repo.sh | grep '^FAIL'`
Expected: eight lines, `FAIL <file> is gone`.

Run: `bash tests/test_install.sh 2>&1 | grep '^FAIL'` (about 2 minutes)
Expected: 13 failures, among them `the plugin has exactly the seven kit commands`, `no launcher is installed` and `a global upgrade clears the old PM`.

- [ ] **Step 3: Change the installer and the plugin description**

~~~~diff
diff --git a/claude-plugin/.claude-plugin/plugin.json b/claude-plugin/.claude-plugin/plugin.json
index ec389dd..e959be1 100644
--- a/claude-plugin/.claude-plugin/plugin.json
+++ b/claude-plugin/.claude-plugin/plugin.json
@@ -1,5 +1,5 @@
 {
   "name": "backroom",
-  "description": "Backroom's developer and reviewer subagents and skills",
+  "description": "The Backroom kit: design, plan, build, review and ship a feature",
   "version": "1.0.0"
 }
diff --git a/install.sh b/install.sh
index 8760f1f..7a29f97 100755
--- a/install.sh
+++ b/install.sh
@@ -173,7 +173,7 @@ creds() { # creds <name>: the bot token and owner id given now, else the project
   [ -n "$TELEGRAM_OWNER_ID" ] || stop "no owner id" "Find your numeric Telegram user ID, set TELEGRAM_OWNER_ID to it, then run install.sh again"
 }
 # Which parts this run sets up: Hermes (profiles, board, opencode, gateway) and
-# Claude Code (the session launcher). Each is 1 if any project being worked on has it.
+# Claude Code (the kit). Each is 1 if any project being worked on has it.
 NEED_HERMES=0; NEED_CLAUDE=0
 need() { # need <target>
   if has_hermes "$1"; then NEED_HERMES=1; fi
@@ -272,27 +272,22 @@ assemble_plugin() {
   oc_skills | while read -r n src; do put_skill "$src" "$dest/skills/$n"; done
 }
 # assemble_marketplace <dir>: the session plugin as a local marketplace,
-# <dir>/backroom. It is assemble_plugin plus the /backroom:pm command, the push
-# guard, backroom-project and two superpowers skills. The developer's headless
-# plugin stays the smaller assemble_plugin: no command, no hook.
+# <dir>/backroom. It is assemble_plugin plus the kit's commands, skills and
+# scripts and two superpowers skills. The developer's headless plugin stays the
+# smaller assemble_plugin: no command, no script.
 assemble_marketplace() {
-  local m=$1 pl=$1/backroom d s v
+  local m=$1 pl=$1/backroom s v
   rm -rf "$m"; mkdir -p "$m/.claude-plugin"
   assemble_plugin "$pl"
-  for d in hooks bin; do
-    git -C "$HOME_REPO" archive "$REF" "claude-plugin/$d" | tar -x -C "$pl" --strip-components 1
-  done
-  chmod +x "$pl/hooks/push-guard" "$pl/bin/backroom-project"
+  git -C "$HOME_REPO" archive "$REF" claude-plugin/bin | tar -x -C "$pl" --strip-components 1
   # The version changes with each install ref, so `claude plugin update` sees it.
   v=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$pl/.claude-plugin/plugin.json")+$(git -C "$HOME_REPO" rev-parse --short "$REF")
   sed "s/\(\"version\": *\"\)[^\"]*\"/\1$v\"/" "$pl/.claude-plugin/plugin.json" > "$pl/.claude-plugin/plugin.json.new"
   mv "$pl/.claude-plugin/plugin.json.new" "$pl/.claude-plugin/plugin.json"
-  mkdir -p "$pl/commands"
-  { from_ref claude-plugin/commands-header.md; from_ref claude-plugin/pm.md; } > "$pl/commands/pm.md"
   for s in brainstorming writing-plans; do
     cp -R "$SUPERPOWERS/skills/$s" "$pl/skills/$s"; : > "$pl/skills/$s/.installed-by-backroom"
   done
-  # The /backroom kit: its commands beside pm.md, its skills beside the rest.
+  # The /backroom kit: its commands, and its skills beside the rest.
   # Name clashes were refused before any change; the check here is a backstop.
   if git -C "$HOME_REPO" cat-file -e "$REF:claude-plugin/commands" 2>/dev/null; then
     git -C "$HOME_REPO" archive "$REF" claude-plugin/commands | tar -x -C "$pl" --strip-components 1
@@ -302,8 +297,7 @@ assemble_marketplace() {
     put_skill "claude-plugin/skills/$s" "$pl/skills/${s##*/}"
   done
   chmod +x "$pl"/bin/backroom-kit-*
-  printf 'registry=%s\ntargets=%s\nbackroom_home=%s\n' "$REGISTRY" "$TARGETS" "$HOME_REPO" > "$pl/backroom.conf"
-  printf '%s\n' '{"name":"backroom-local","owner":{"name":"Backroom"},"plugins":[{"name":"backroom","source":"./backroom","description":"Backroom PM, developer and reviewer"}]}' \
+  printf '%s\n' '{"name":"backroom-local","owner":{"name":"Backroom"},"plugins":[{"name":"backroom","source":"./backroom","description":"The Backroom kit: design, plan, build, review and ship a feature"}]}' \
     > "$m/.claude-plugin/marketplace.json"
 }
 
@@ -311,9 +305,7 @@ assemble_marketplace() {
 # missing skills folder cannot leave a half-written install.
 for f in profiles/pm/SOUL.md profiles/developer/SOUL.md profiles/reviewer/SOUL.md \
   bin/run-opencode.sh opencode/headless-exception.md superpowers.pin \
-  bin/run-claude.sh claude/settings.json claude/session-settings.json claude-plugin/.claude-plugin/plugin.json \
-  bin/backroom-claude claude-plugin/pm.md claude-plugin/agents/backroom-developer.md claude-plugin/agents/backroom-reviewer.md \
-  claude-plugin/commands-header.md claude-plugin/hooks/hooks.json claude-plugin/hooks/push-guard claude-plugin/bin/backroom-project \
+  bin/run-claude.sh claude/settings.json claude-plugin/.claude-plugin/plugin.json \
   claude-plugin/bin/backroom-kit-models claude-plugin/bin/backroom-kit-review \
   opencode/skills/constraint-driven-development/SKILL.md \
   profiles/shared/skills/creative/drawio/SKILL.md; do
@@ -333,12 +325,10 @@ oc_skills() {
 clash=$(oc_skills | sort | awk '$1 == prev { print $1 ": " prevsrc " and " $2; exit } { prev = $1; prevsrc = $2 }')
 [ -z "$clash" ] || stop "two skills would get the same opencode name, $clash" "Rename one of them, then run install.sh again"
 # The kit's skills share the session plugin with those skills and the two
-# bundled superpowers ones; its commands share it with the generated pm.md.
+# bundled superpowers ones.
 clash=$( { oc_skills | awk '{ print $1 }'; echo brainstorming; echo writing-plans
   for s in $(skill_dirs claude-plugin/skills); do echo "${s##*/}"; done; } | sort | uniq -d | head -n 1)
 [ -z "$clash" ] || stop "two skills would get the same plugin name, $clash" "Rename one of them, then run install.sh again"
-! git -C "$HOME_REPO" cat-file -e "$REF:claude-plugin/commands/pm.md" 2>/dev/null \
-  || stop "a kit command would replace /backroom:pm, claude-plugin/commands/pm.md" "Rename it, then run install.sh again"
 # A fork folder that exists is used as it is. A missing one is cloned at the
 # pinned commit; a failed clone is removed so the next run clones again. Any
 # other existing path (a file, a dangling link) is never cloned over or removed.
@@ -522,22 +512,28 @@ install_claude_project() { # install_claude_project <name> <abs repo>
   did "repo checkout on dev"
   reg_add "$name" "$repo"
 }
-# The files every Claude Code project shares, and the launcher.
+# The plugin every Claude Code project shares.
 install_claude_shared() {
   local c="$H/backroom/claude"
-  step "claude: session files and launcher"
-  mkdir -p "$c" "$HOME/.local/bin"
-  from_ref claude/settings.json > "$c/settings.json"
-  from_ref claude/session-settings.json > "$c/session-settings.json"
-  from_ref claude-plugin/pm.md > "$c/pm.md"
-  printf '%s\n' "$SUPERPOWERS" > "$c/superpowers-dir"
-  printf '%s\n' "$HOME_REPO" > "$c/backroom-home"
-  rm -rf "$c/plugin" # the folder an older install used
+  step "claude: the kit"
+  mkdir -p "$c"
   assemble_marketplace "$c/marketplace"
-  did "$c"
-  from_ref bin/backroom-claude > "$HOME/.local/bin/backroom-claude"
-  chmod +x "$HOME/.local/bin/backroom-claude"
-  did "$HOME/.local/bin/backroom-claude"
+  did "$c/marketplace"
+  remove_old_pm "$c"
+}
+# remove_old_pm <claude home>: clear what an older install left for the Claude
+# Code PM session. The launcher goes only when it is Backroom's own.
+remove_old_pm() {
+  local c=$1 l="$HOME/.local/bin/backroom-claude"
+  rm -rf "$c/plugin"
+  rm -f "$c/pm.md" "$c/session-settings.json" "$c/settings.json" "$c/superpowers-dir" "$c/backroom-home"
+  [ -e "$l" ] || return 0
+  if grep -qs '^# Starts a Backroom Claude Code session' "$l"; then
+    rm -f "$l"
+    did "removed $l"
+  else
+    did "left alone, $l is not Backroom's"
+  fi
 }
 
 # Puts the plugin into Claude Code with `claude plugin` commands only (never by
@@ -718,7 +714,7 @@ fi
 [ "$MODE" = global ] || for n in $(reg_names); do
   t=$(tgt_get "$n")
   if has_hermes "$t"; then printf '  %s  board %s  %s\n' "$n" "$n" "$(reg_path "$n")"; fi
-  if has_claude "$t"; then printf '  %s  claude  %s  start it with: backroom-claude %s\n' "$n" "$(reg_path "$n")" "$(reg_path "$n")"; fi
+  if has_claude "$t"; then printf '  %s  claude  %s  run /backroom:init in Claude Code to start\n' "$n" "$(reg_path "$n")"; fi
 done
 if [ "$NEED_CLAUDE" -eq 1 ] && [ -f "$GLOBAL" ]; then echo "  Claude Code plugin installed for every repo (/backroom:init to start)"; fi
 if [ "$NEED_HERMES" -eq 1 ] && [ "$need_restart" -eq 1 ]; then
~~~~

- [ ] **Step 4: Delete the PM, its subagents, the launcher and the guard**

```bash
git rm -rq claude-plugin/pm.md claude-plugin/commands-header.md claude-plugin/hooks \
  claude-plugin/bin/backroom-project claude-plugin/agents/backroom-developer.md \
  claude-plugin/agents/backroom-reviewer.md bin/backroom-claude claude/session-settings.json
```

- [ ] **Step 5: Run the tests and see them pass**

Run: `for t in install repo migrate check_install run_claude kit_files; do bash tests/test_$t.sh 2>&1 | grep '^FAIL'; done`
Expected: no output.

- [ ] **Step 6: Commit**

```bash
git add install.sh claude-plugin tests
git commit -m "feat: remove the PM session and push guard from Claude Code" -m "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 3: The docs describe only the kit

**Files:**
- Modify: `README.md`, `INSTALL.md`, `CHANGELOG.md`, `docs/architecture.md`, `docs/setup.md`, `docs/usage.md`
- Test: `tests/test_docs.sh`

**Interfaces:**
- Consumes: the behaviour from Task 2, and the diagram `docs/superpowers/specs/images/2026-12-24-remove-claude-pm-design-architecture.drawio.svg`, already committed.
- Produces: nothing other tasks use.

- [ ] **Step 1: Change the test**

~~~~diff
diff --git a/tests/test_docs.sh b/tests/test_docs.sh
index a38cfed..66f0171 100755
--- a/tests/test_docs.sh
+++ b/tests/test_docs.sh
@@ -73,14 +73,18 @@ mentions README.md 'version-2.0'
 # claude-code-support: the docs describe the targets and the Claude Code session.
 mentions docs/setup.md '--target hermes|claude|both'
 mentions docs/setup.md 'backroom/targets'
-mentions docs/usage.md 'backroom-claude --open-pr'
 mentions docs/usage.md 'claude-code/'
-mentions docs/usage.md '/backroom:pm'
+mentions docs/usage.md '/backroom:ship'
 mentions docs/setup.md 'install.sh --global'
 mentions docs/setup.md 'claude-global'
 mentions INSTALL.md 'install.sh --global'
 mentions README.md 'install.sh --global'
 mentions CHANGELOG.md '/backroom:pm'
+# remove-claude-pm: no guide sends the owner to the removed PM session or guard.
+for f in README.md INSTALL.md docs/usage.md docs/architecture.md docs/setup.md docs/troubleshooting.md; do
+  if grep -Eq '/backroom:pm|backroom-claude (<repo>|--open-pr)|backroom-project|[Pp]ush guard' "$f"; then
+    echo "FAIL $f describes the removed Claude Code PM"; fail=1; else echo "ok   $f does not describe the removed Claude Code PM"; fi
+done
 mentions docs/architecture.md 'run-claude.sh'
 mentions README.md 'Claude Code'
 mentions INSTALL.md '--target'
~~~~

- [ ] **Step 2: Run it and see it fail**

Run: `bash tests/test_docs.sh | grep '^FAIL'`
Expected: `describes the removed Claude Code PM` for `README.md`, `INSTALL.md`, `docs/usage.md`, `docs/architecture.md` and `docs/setup.md`.

- [ ] **Step 3: Change the docs**

~~~~diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 1007c47..0ef5295 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -23,6 +23,7 @@ All notable changes to Backroom are listed here. The format follows
 
 ### Removed
 
+- The PM in Claude Code: `/backroom:pm`, the `backroom-claude` launcher (with `--open-pr`), the `backroom-developer` and `backroom-reviewer` subagents, and the push guard hook. The `/backroom:*` kit is now the only Backroom flow in Claude Code. The next `install.sh` run deletes the old files; finish or drop a feature started with that PM first. Nothing in Backroom blocks a push from Claude Code any more, so turn on branch protection for `main` and `dev`. The Telegram team does not change.
 - `install.sh --claude-scope none|user|repo`: it now stops with `--claude-scope was removed`. Use `--global` for every repo, or a `claude` project for one repo. The next install reads the old `backroom/claude-scopes` once and deletes it: a `user` line becomes the global install, `repo` and `none` lines become repo installs.
 
 ### Fixed
diff --git a/INSTALL.md b/INSTALL.md
index 448da2f..00adba4 100644
--- a/INSTALL.md
+++ b/INSTALL.md
@@ -35,9 +35,9 @@ Ask for these, one at a time:
 ./install.sh --project <path> --name <name> [--target hermes|claude|both]
 ```
 
-`--target` defaults to `hermes` for a new project. Use `claude` to run Backroom inside a Claude Code session instead (no Hermes, no Telegram token and no owner id; Claude Code must be installed and logged in, which only the person can do with `claude auth login`), or `both`. Ask the person which they want before you run it. A project keeps its target on later runs.
+`--target` defaults to `hermes` for a new project. Use `claude` for the Claude kit, the `/backroom:*` commands in Claude Code, instead (no Hermes, no Telegram token and no owner id; Claude Code must be installed and logged in, which only the person can do with `claude auth login`), or `both`. Ask the person which they want before you run it. A project keeps its target on later runs.
 
-If the person only wants the Claude Code plugin (`/backroom:pm` and the `/backroom:*` kit) in every repo, with no project, run `./install.sh --global` alone instead. It needs only Claude Code, installed and logged in, and asks for nothing in section 2.
+If the person only wants the Claude Code plugin (the `/backroom:*` kit) in every repo, with no project, run `./install.sh --global` alone instead. It needs only Claude Code, installed and logged in, and asks for nothing in section 2.
 
 To refresh every project already installed, with no new token, run `./install.sh` with no flags.
 
diff --git a/README.md b/README.md
index cf8ab7f..3f3ffda 100644
--- a/README.md
+++ b/README.md
@@ -27,9 +27,9 @@ from `dev` to `main`; you merge that too and reply `merged`. Backroom builds
 itself: its first project, `backroom`, is this repo, and only that project's PM
 reinstalls Backroom, which updates every project's team.
 
-Backroom runs on Hermes (with Telegram) or in Claude Code. In Hermes, a developer model that starts with `claude-code/` makes Claude Code the developer instead of opencode. With `install.sh --target claude`, there is no Hermes or Telegram at all: you run `backroom-claude <repo>`, the Claude Code session is the PM, and developer and reviewer subagents do the work. See [setup](docs/setup.md#hermes-claude-code-or-both) and [usage](docs/usage.md#backroom-in-a-claude-code-session).
+Backroom runs on Hermes (with Telegram) or in Claude Code. In Hermes, a developer model that starts with `claude-code/` makes Claude Code the developer instead of opencode. With `install.sh --target claude`, there is no Hermes or Telegram at all: you run the Claude kit yourself. See [setup](docs/setup.md#hermes-claude-code-or-both) and [usage](docs/usage.md#the-claude-kit).
 
-The same Claude Code plugin has a kit of commands you run yourself, step by step: `/backroom:init`, `/backroom:design`, `/backroom:plan`, `/backroom:build`, `/backroom:review`, `/backroom:e2e` (optional) and `/backroom:ship`. The models each step uses are set in a `## Models` section of the project's `AGENTS.md`. See [the Claude kit](docs/usage.md#the-claude-kit). To have the kit in every repo on your machine, with no project, run `./install.sh --global` (it needs only Claude Code, logged in); see [setup](docs/setup.md#global-or-repo-install).
+The Claude kit is a Claude Code plugin with commands you run yourself, step by step: `/backroom:init`, `/backroom:design`, `/backroom:plan`, `/backroom:build`, `/backroom:review`, `/backroom:e2e` (optional) and `/backroom:ship`. The models each step uses are set in a `## Models` section of the project's `AGENTS.md`. See [the Claude kit](docs/usage.md#the-claude-kit). To have the kit in every repo on your machine, with no project, run `./install.sh --global` (it needs only Claude Code, logged in); see [setup](docs/setup.md#global-or-repo-install).
 
 ## Contents
 
diff --git a/docs/architecture.md b/docs/architecture.md
index 31670ad..b3bbd7a 100644
--- a/docs/architecture.md
+++ b/docs/architecture.md
@@ -32,16 +32,16 @@ The models shown are the defaults; each project's are its own. Each role's instr
 
 ## Two harnesses
 
-![Claude Code support architecture](superpowers/specs/images/2026-11-29-claude-code-support-architecture.drawio.svg)
+![Claude Code support architecture](superpowers/specs/images/2026-12-24-remove-claude-pm-design-architecture.drawio.svg)
 
-Backroom has two places to run Claude Code, next to opencode. The design is in [the Claude Code support spec](superpowers/specs/2026-11-29-claude-code-support-design.md).
+Backroom has two places to run Claude Code, next to opencode. The designs are in [the Claude Code support spec](superpowers/specs/2026-11-29-claude-code-support-design.md) and [the Claude kit spec](superpowers/specs/2026-12-20-claude-kit-design.md).
 
 - **A Hermes developer harness.** The developer picks its runner by the model name. `claude-code/<model>` runs `bin/run-claude.sh`, which starts `claude -p` in the task's worktree with `--model <model>`, bypass permission mode, the headless rules, the superpowers plugin and Backroom's skills, and without the owner's own Claude Code settings or session history. Anything else runs `bin/run-opencode.sh`. Both runners print the same `LOG:` and `OUTCOME:` lines and the developer handles them the same way. Set `CLAUDE_BIN` to use another program for `claude`.
-- **A Claude Code session.** `backroom-claude <repo>` starts an interactive session in the project repo with the PM instructions (`claude-plugin/pm.md`) and a plugin holding the `backroom-developer` and `backroom-reviewer` subagents. The session is the PM, writes no code, and runs each plan task through the developer subagent and then the reviewer subagent. No Hermes, Telegram or board is involved.
+- **The Claude kit.** The owner runs the `/backroom:*` commands in their own Claude Code session (see [usage](usage.md#the-claude-kit)). `/backroom:build` starts the `backroom-kit-builder` subagent, and `/backroom:review` starts three reviewers, each a `backroom-kit-reviewer` subagent or an opencode run. No Hermes, Telegram or board is involved.
 
-`claude/settings.json` is the one deny list for every Claude Code run Backroom starts. It denies what `opencode.json` denies (`sudo`, `git push`, `rm -rf /*`, `rm -rf ~*`, and reading or editing `~/.ssh` and `~/.hermes`), and a test fails if the two drift apart. Every run passes it with `--settings`, so it holds in bypass mode and inside subagents.
+`claude/settings.json` is the deny list for the Hermes developer's Claude Code runs. It denies what `opencode.json` denies (`sudo`, `git push`, `rm -rf /*`, `rm -rf ~*`, and reading or editing `~/.ssh` and `~/.hermes`), and a test fails if the two drift apart. Every run passes it with `--settings`, so it holds in bypass mode and inside subagents.
 
-No agent pushes in a session. The one command that pushes is `backroom-claude --open-pr <slug>`, run by the owner: it pushes `feature/<slug>` by name, with no force, and opens the pull request to `dev`. Each project's harness choice is its target, kept in `$HERMES_HOME/backroom/targets` (see [setup](setup.md#hermes-claude-code-or-both)).
+It does not apply to the kit, which runs with the owner's own Claude Code settings. The kit pushes only in `/backroom:ship`: the feature branch, by name, with no force. Nothing in Backroom enforces that; [branch protection](setup.md#protect-main-and-dev-on-github) does. Each project's harness choice is its target, kept in `$HERMES_HOME/backroom/targets` (see [setup](setup.md#hermes-claude-code-or-both)).
 
 ## Task lifecycle
 
diff --git a/docs/setup.md b/docs/setup.md
index f346562..f2d7308 100644
--- a/docs/setup.md
+++ b/docs/setup.md
@@ -83,34 +83,30 @@ Each project is installed for a target:
 ```
 
 - `hermes` (the default for a new project) is everything described above: Telegram, the board and the three profiles.
-- `claude` runs Backroom inside a Claude Code session instead (see [usage](usage.md#backroom-in-a-claude-code-session)). It needs Claude Code installed and logged in (`claude auth login`), the superpowers fork, and the project repo. It needs no Hermes, no Telegram token and no owner id, and creates no profiles, board or bot.
+- `claude` installs the Claude kit instead, the `/backroom:*` commands you run in Claude Code (see [usage](usage.md#the-claude-kit)). It needs Claude Code installed and logged in (`claude auth login`), the superpowers fork, and the project repo. It needs no Hermes, no Telegram token and no owner id, and creates no profiles, board or bot.
 - `both` does both installs for the project.
 
-A `claude` install registers the project, creates the repo's `dev` branch if it is missing, puts the repo's checkout on `dev` (the promotion step needs it there; it never pushes) and sets up, shared by every Claude Code project:
+A `claude` install registers the project, creates the repo's `dev` branch if it is missing, puts the repo's checkout on `dev` (it never pushes) and sets up, shared by every Claude Code project:
 
 ```text
-$HERMES_HOME/backroom/claude/settings.json          the deny list (claude/settings.json), used by headless runs
-$HERMES_HOME/backroom/claude/session-settings.json  the same list without `git push`, used by the launcher
-$HERMES_HOME/backroom/claude/pm.md                  the session PM's instructions
-$HERMES_HOME/backroom/claude/superpowers-dir        the superpowers fork's path
-$HERMES_HOME/backroom/claude/backroom-home          this Backroom clone's path
-$HERMES_HOME/backroom/claude/marketplace/           the local marketplace `backroom-local`; its plugin `backroom` (in `backroom/`) holds the subagents, Backroom's skills, `/backroom:pm` and the push guard
-$HERMES_HOME/backroom/claude-global                 written by `--global`: the plugin is in Claude Code for every repo
-~/.local/bin/backroom-claude                        the launcher
+$HERMES_HOME/backroom/claude/marketplace/  the local marketplace `backroom-local`; its plugin `backroom` (in `backroom/`) holds the kit's commands, subagents and scripts, and Backroom's skills
+$HERMES_HOME/backroom/claude-global        written by `--global`: the plugin is in Claude Code for every repo
 ```
 
-If the checkout is not on `dev` and has uncommitted changes, the installer stops before changing anything; commit or stash them and run it again. The installer never writes to `~/.claude` or a repo's `.claude/` itself: only the `claude plugin` commands below change Claude Code's settings. Put `~/.local/bin` on your `PATH` to run `backroom-claude`.
+An install from before the PM session was removed also had `pm.md`, settings files and `~/.local/bin/backroom-claude`. The next run deletes them. A `backroom-claude` that is not Backroom's is left alone.
+
+If the checkout is not on `dev` and has uncommitted changes, the installer stops before changing anything; commit or stash them and run it again. The installer never writes to `~/.claude` or a repo's `.claude/` itself: only the `claude plugin` commands below change Claude Code's settings.
 
 #### Global or repo install
 
-The Backroom plugin can also go into Claude Code itself, so `/backroom:pm` and the `/backroom:*` kit work from a plain `claude` session. There are two ways:
+The plugin goes into Claude Code itself, so the `/backroom:*` kit works from a plain `claude` session. There are two ways:
 
 ```bash
 ./install.sh --global                                           # every repo on this machine, no project
 ./install.sh --project <path> --name <name> --target claude     # that repo only, when there is no global install
 ```
 
-- `--global` takes no other option. It needs Claude Code installed and logged in and the superpowers fork, and nothing else: no Hermes, opencode, Telegram token or owner id, and no project. It builds the shared files above, runs `claude plugin marketplace add <marketplace folder> --scope user` (or `marketplace update backroom-local` if it is known) and then `claude plugin install backroom@backroom-local --scope user` (or `claude plugin update` if it is installed), from your home folder, and writes `$HERMES_HOME/backroom/claude-global` (content `user`). The kit then works in every repo; `/backroom:pm` says "not a Backroom project" in a repo that is not registered.
+- `--global` takes no other option. It needs Claude Code installed and logged in and the superpowers fork, and nothing else: no Hermes, opencode, Telegram token or owner id, and no project. It builds the shared files above, runs `claude plugin marketplace add <marketplace folder> --scope user` (or `marketplace update backroom-local` if it is known) and then `claude plugin install backroom@backroom-local --scope user` (or `claude plugin update` if it is installed), from your home folder, and writes `$HERMES_HOME/backroom/claude-global` (content `user`). The kit then works in every repo.
 - With no global install, a `claude` or `both` project gets a repo install: the same commands with `--scope local`, run from the project repo. Claude Code keeps that in the repo's `.claude/settings.local.json`; the installer checks that git ignores it and, if not, adds it to `.git/info/exclude`. Nothing is added to the repo's commits.
 - With a global install, a `claude` or `both` project gets no repo install: the installer says `plugin: global install covers <name>`.
 
@@ -131,13 +127,13 @@ A Hermes project can also use Claude Code as its developer, whatever its target:
 
 #### Protect `main` and `dev` on GitHub
 
-The push guard is a safety net for agent mistakes, not a sandbox: it reads the command text, so it cannot stop someone who builds a push on purpose (for example by assembling the word from variables). The hard stop is on GitHub. Turn on branch protection for `main` and `dev` on the project's repo (Settings → Branches → Add rule): require a pull request before merging, block force pushes and do not allow deletions. Private repos need GitHub Pro (or make the repo public).
+In Claude Code, the kit's instructions tell agents never to push `main` or `dev`, but nothing in Backroom blocks it. Branch protection on GitHub is the only hard stop. Turn on branch protection for `main` and `dev` on the project's repo (Settings → Branches → Add rule): require a pull request before merging, block force pushes and do not allow deletions. Private repos need GitHub Pro (or make the repo public).
 
 ## Environment variables
 
 | Variable | Used by | Meaning |
 |---|---|---|
-| `CLAUDE_BIN` | `install.sh`, `run-claude.sh`, `backroom-claude` | The Claude Code program. Default `claude`. Tests set it to a fake. |
+| `CLAUDE_BIN` | `install.sh`, `run-claude.sh` | The Claude Code program. Default `claude`. Tests set it to a fake. |
 | `BACKROOM_REF` | `install.sh`, `tests/check_install.sh` | The branch the installer reads files from. Default `main`. |
 | `TELEGRAM_BOT_TOKEN` | `install.sh` | The project's bot token from @BotFather. Required the first time a project is installed. On a later run it may be left out; the installer keeps the token that project's PM already has. |
 | `TELEGRAM_OWNER_ID` | `install.sh` | Your numeric Telegram user id. Required the first time a project is installed; kept after that. |
diff --git a/docs/usage.md b/docs/usage.md
index f103900..89c54b6 100644
--- a/docs/usage.md
+++ b/docs/usage.md
@@ -91,56 +91,9 @@ gh pr create --repo <owner/repo> --base main --head dev
 
 If the change touched Backroom itself, run `./install.sh` again afterwards (see [setup](setup.md)).
 
-## Backroom in a Claude Code session
-
-A project installed with `--target claude` or `both` (see [setup](setup.md#hermes-claude-code-or-both)) runs with no Hermes and no Telegram. Start a session in the project repo:
-
-```bash
-backroom-claude <repo>
-```
-
-With no path, `backroom-claude` uses the repo you are in: run it from the repo, from any folder inside it, or from a feature worktree (it starts in the main checkout). Outside a git repo it says so and starts nothing.
-
-The session is the PM. It stops without starting Claude Code if the path is not a git repo, the repo has no `dev` branch, or the repo's checkout is not on `dev` (run `git checkout dev` in the repo, then start again). The flow is the one above, in the session instead of in Telegram:
-
-- The PM asks design questions, writes the spec and plan on `feature/<slug>`, and asks the mode and model question in the chat (for example developer `sonnet`, reviewer `opus`). It waits for your answer; there is no 3-minute timer.
-- It runs each plan task, one at a time, through the `backroom-developer` subagent, and has each one checked by the `backroom-reviewer` subagent. It retries a failed developer run once and stops after a second failure, and stops when the reviewer rejects a task three times. A deviation gets a need-review record and waits for you, as in Hermes.
-- After the last task, the reviewer reviews the whole feature. On approval the PM writes the pull request's title and body to `${TMPDIR:-/tmp}/backroom-pr-<slug>.md` and opens the pull request.
-
-### From plain `claude`: `/backroom:pm`
-
-If the plugin is in Claude Code, from `./install.sh --global` (every repo) or from a repo install of a `claude` or `both` project (see [setup](setup.md#global-or-repo-install)), you can start the PM from a plain `claude` session in the project repo:
-
-```text
-/backroom:pm [your first request]
-```
-
-Text after the command is your first message. In a repo that is not a registered `claude` or `both` project, the command says so, names the `install.sh` command, and does nothing else. Plain `claude` keeps your own permission settings, so Claude Code asks before many commands; `backroom-claude` is the hands-off way. The only command the plugin lets run without a prompt is its read-only project check.
-
-### Pushes
-
-In a session, Backroom's guard lets a push run only when the command is exactly one of these forms, run by itself from the project folder. It gives no decision for them, so Claude Code's normal rules apply: in `backroom-claude` they run with no prompt; in plain `claude` your own permission settings decide.
-
-- `git push -u origin <branch>`, `git push --set-upstream origin <branch>` or `git push origin <branch>`, where `<branch>` is a plain name (letters, digits, `.`, `_`, `/`, `-`), not `main`, `dev` or `HEAD`, and the repo has no `remote.origin.push` or `remote.origin.mirror` setting.
-- `backroom-claude --open-pr <slug>`: it pushes from inside the launcher, where no hook can see the `git push`, so the guard checks the command itself.
-
-Every other push is blocked, and the reason lists these forms. That includes a bare `git push`, because git settings (`branch.<name>.pushRemote`, `remote.pushDefault`, a remote's `push` setting) can send it to another remote and branch, so name the branch. It also includes force pushes, `--mirror`, `--all`, deleting a branch, any push to `main` or `dev`, a push with a variable, a quote, `;`, `&&`, `|`, a line continuation or a branch switch in the same command, and `git -C`, `--git-dir`, `--work-tree`, `$(...)`, `eval`, `bash -c` or `xargs`. The guard also blocks any shell command that mentions `push` other than the allowed forms, even spelled with quotes or backslashes (a commit message, `grep push`), so agents use the Grep and Read tools for searching; reword the command. The Hermes developer's headless runs still cannot push at all.
-
-When the final review is approved, the PM opens the pull request itself, with no question to you. It runs this, from the repo:
-
-```bash
-backroom-claude --open-pr <slug>
-```
-
-It checks that the slug is a plain feature name (not `dev` or `main`), that `.worktrees/feature/<slug>` is on `feature/<slug>` with nothing uncommitted, and that the PR file exists. Then it runs `git push -u origin feature/<slug>` (no force, no other branch) and opens a pull request to `dev` with the file's title and body, or reuses an open one, and prints the link. If a check or a command fails it says why and stops, and the PM sends you the output.
-
-The guard is a safety net for agent mistakes, not a sandbox, and a push with no prompt reaches GitHub with no human step. Turn on GitHub branch protection for `main` and `dev` (see [setup](setup.md#protect-main-and-dev-on-github)); that is the hard stop.
-
-Merge the pull request on GitHub, then reply `promote` in the session. The PM opens the pull request from `dev` to `main`; merge it and reply `merged`. The PM fast-forwards `dev` and `main` and reports the new `main` commit. It never runs `install.sh` and restarts nothing.
-
 ## The Claude kit
 
-The plugin also has `/backroom:*` commands you run yourself in Claude Code, one step at a time, instead of handing a feature to the PM. They work in any repo where the plugin is installed: every repo after `./install.sh --global`, or one repo after a repo install (see [setup](setup.md#global-or-repo-install)). Run them in this order:
+The Claude Code plugin has `/backroom:*` commands you run yourself, one step at a time, instead of handing a feature to the PM on Telegram. They need no Hermes and no Telegram, and work in any repo where the plugin is installed: every repo after `./install.sh --global`, or one repo after a repo install (see [setup](setup.md#global-or-repo-install)). Run them in this order:
 
 1. `/backroom:init`: finds the test command and writes `AGENTS.md` (`## Tests`, `## Branches`, `## Conventions`, `## Records`, `## Models`), an empty `GLOSSARY.md` and `docs/tasks/`. In a repo that has `AGENTS.md`, it adds only missing sections.
 2. `/backroom:design <request>`: plays the request back to you, creates `feature/<slug>` and its worktree from `origin/dev`, asks the open decisions in numbered rounds (each with a recommendation; "yes" accepts), and writes `docs/tasks/<slug>/spec.md` for you to approve.
@@ -148,7 +101,7 @@ The plugin also has `/backroom:*` commands you run yourself in Claude Code, one
 4. `/backroom:build <slug>`: one `backroom-kit-builder` subagent builds every task in order. A fresh builder then runs the `backroom-kit-deslop` skill over the branch diff (code only), reruns the tests and commits `refactor: deslop <slug>`; if it fails, its edits are dropped and you see `deslop skipped: <reason>`. Then the build runs the review and fixes blocking findings once. A deviation writes `docs/tasks/<slug>/need-review/` and asks you.
 5. `/backroom:review <slug>`: the Spec, Standards and Break-it reviewers run in parallel on `origin/dev...HEAD` and write `docs/tasks/<slug>/review.md`, ending in `VERDICT: PASS` or `VERDICT: BLOCKING <n>`. After a fix, `/backroom:review <slug> --recheck` starts one reviewer (the `review-break-it` model) on the fixes only: it reruns the earlier findings, looks for other paths to the same failure and for new problems. It runs the full review instead when the changes since the last full review pass 300 lines of code or touch the spec, a public interface, the data model or a dependency.
 6. `/backroom:e2e` (optional): sets up end-to-end tests and adds `e2e: <command>` under `## Tests`. `/backroom:e2e <slug>` adds one test per acceptance scenario; `/backroom:e2e maintain` fixes drift. Without an `e2e:` line, build and review skip e2e and say so.
-7. `/backroom:ship <slug>`: after a passing review, pushes the feature branch with `git push -u origin <branch>`, opens the pull request to `dev` and stops. It merges the pull request (`gh pr merge <url> --merge`) only when you ask it to in the session, and only when every check passed. It never touches `main`.
+7. `/backroom:ship <slug>`: after a passing review, pushes the feature branch with `git push -u origin <branch>`, opens the pull request to `dev` and stops. It merges the pull request (`gh pr merge <url> --merge`) only when you ask it to in the session, and only when every check passed. It never touches `main`: to promote, open the pull request from `dev` to `main` yourself.
 
 ### Models
 
~~~~

- [ ] **Step 4: Run the whole suite**

Run: `bash tests/run.sh > /tmp/remove-claude-pm.log 2>&1; tail -1 /tmp/remove-claude-pm.log`
Expected: `ALL PASSED`

- [ ] **Step 5: Look for leftovers**

Run: `git grep -nE '/backroom:pm|backroom-claude|backroom-project|[Pp]ush.guard' -- . ':!docs/superpowers' ':!CHANGELOG.md'`
Expected: hits only in `install.sh` (`remove_old_pm`), the upgrade note in `docs/setup.md`, and `tests/test_docs.sh`, `tests/test_install.sh` and `tests/test_repo.sh`.

- [ ] **Step 6: Commit**

```bash
git add README.md INSTALL.md CHANGELOG.md docs tests/test_docs.sh
git commit -m "docs: the Claude kit is the only flow in Claude Code" -m "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

## After the last task

The owner, not an agent:

1. Checks that branch protection is on for `main` and `dev` on each project's repo.
2. Merges the pull request to `dev`, then opens and merges the one from `dev` to `main`.
3. Runs `./install.sh`, restarts any open Claude Code session, and checks that `/backroom:pm` is gone.
