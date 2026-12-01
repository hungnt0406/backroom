Mode: split
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# Claude Code Support Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let Claude Code be the Hermes developer's harness (by a `claude-code/` model prefix), let Backroom run inside a Claude Code session (PM session plus developer and reviewer subagents), and let `install.sh` install a project for `hermes`, `claude` or `both`.

**Architecture:** `bin/run-claude.sh` mirrors `bin/run-opencode.sh` and reads its support files from next to itself. `claude/settings.json` is the one deny list for every Claude Code run. `claude-plugin/` holds the session PM instructions and the two subagents. `install.sh` assembles an installed copy of the plugin (with Backroom's skills) under the Hermes home, and installs `bin/backroom-claude` into `~/.local/bin`, which starts a session and, with `--open-pr`, pushes the feature branch and opens the PR. Each project's target is kept in `$H/backroom/targets`.

**Tech Stack:** bash 3.2 (macOS), git, gh, Claude Code CLI 2.x (`claude -p`), JSON, Markdown.

**Spec:** `docs/superpowers/specs/2026-11-29-claude-code-support-design.md`

## Global Constraints

- Test command: `bash tests/run.sh` from the repo root must print `ALL PASSED`.
- Shell: bash, `set -u` and `pipefail`, must run on macOS bash 3.2 (no associative arrays, no `mapfile`, no `${x,,}`).
- No new dependencies. `python3` is already used by `tests/test_repo.sh` for JSON checks and may be used in tests only.
- Do not run `install.sh` for real. Do not write under `~/.hermes`, `~/.claude` or `~/.config/opencode`. Tests use sandboxes only (as `tests/test_install.sh` does).
- No agent pushes. The only code that pushes is `bin/backroom-claude --open-pr`, run by the owner, and it never passes `--force` or `--force-with-lease` and never pushes `dev` or `main`.
- The model prefix is exactly `claude-code/`. The rest of the model string goes to `claude --model` unchanged.
- The targets file is `$H/backroom/targets`, one `<name> <target>` line per project, target one of `hermes`, `claude`, `both`. No line means `hermes`. `$H/backroom/projects` keeps its format.
- Every Claude Code run Backroom starts passes `--settings` with a copy of `claude/settings.json` and `--permission-mode bypassPermissions`.
- `run-claude.sh` and `backroom-claude` take the Claude binary from `CLAUDE_BIN` (default `claude`), so tests use a fake.
- The PR file is `${TMPDIR:-/tmp}/backroom-pr-<slug>.md`: title on line 1, body from line 3 (line 2 blank).
- Already committed on this branch, do not redo: the spec and its architecture diagram.

## File Structure

```
claude/settings.json                           deny list for Claude Code (Task 1)
docs/superpowers/decisions/2026-11-29-claude-code-flags.md   probe results (Task 1)
bin/run-claude.sh                              headless Claude Code runner (Task 2)
tests/test_run_claude.sh                       runner behaviour (Task 2)
profiles/developer/SOUL.md                     picks the runner by prefix (Task 3)
install.sh                                     runner files, --target, claude target (Tasks 3, 8, 9)
claude-plugin/.claude-plugin/plugin.json       plugin manifest (Task 4)
claude-plugin/agents/backroom-developer.md     developer subagent (Task 4)
claude-plugin/agents/backroom-reviewer.md      reviewer subagent (Task 4)
claude-plugin/pm.md                            session PM instructions (Task 5)
bin/backroom-claude                            session launcher and --open-pr (Tasks 6, 7)
tests/test_backroom_claude.sh                  launcher behaviour (Tasks 6, 7)
tests/test_repo.sh                             static checks (Tasks 1, 3, 4, 5)
tests/test_install.sh                          install behaviour (Tasks 3, 8, 9)
tests/check_install.sh, tests/test_check_install.sh   live checks per target (Task 10)
docs/setup.md, docs/usage.md, docs/architecture.md, README.md, INSTALL.md, CHANGELOG.md   docs (Task 10)
```

Tasks run in order, one at a time. Task 2 needs Task 1's flags. Task 3 needs Task 2. Tasks 4 and 5 can run in parallel with each other. Task 6 needs Tasks 4 and 5. Task 7 needs Task 6. Task 9 needs Tasks 6 and 8. Task 10 follows. Task 11 (added after the final review) is last.

## Installed layout (used by Tasks 2, 3, 6, 8, 9)

Hermes target, for each project, next to the existing runner:

```
$H/profiles/developer-<name>/bin/run-claude.sh          from bin/run-claude.sh
$H/profiles/developer-<name>/bin/claude-settings.json   from claude/settings.json
$H/profiles/developer-<name>/bin/claude-headless.md     from opencode/headless-exception.md
$H/profiles/developer-<name>/bin/superpowers-dir        one line: the superpowers fork path
$H/profiles/developer-<name>/claude-plugin/             the assembled plugin (below)
```

Claude target, shared by every claude project:

```
$H/backroom/claude/settings.json      from claude/settings.json
$H/backroom/claude/pm.md              from claude-plugin/pm.md
$H/backroom/claude/superpowers-dir    one line: the superpowers fork path
$H/backroom/claude/plugin/            the assembled plugin (below)
$HOME/.local/bin/backroom-claude      from bin/backroom-claude
```

The assembled plugin is `claude-plugin/.claude-plugin/` and `claude-plugin/agents/` from `$REF`, plus `skills/<leaf name>/` for every skill opencode gets (the `oc_skills` list in `install.sh`: `opencode/skills/*`, shared skills, developer skills), each copied with `put_skill` so it carries `.installed-by-backroom`. It never includes `pm.md`.

---

### Task 1: Deny list and Claude Code probe

**Files:**
- Create: `claude/settings.json`
- Create: `docs/superpowers/decisions/2026-11-29-claude-code-flags.md`
- Modify: `tests/test_repo.sh` (append before the final `exit`)

**Interfaces:**
- Produces: `claude/settings.json`; the decision record naming the exact `--setting-sources` value (`<SOURCES>`, plus any extra flag needed) and confirming a subagent's model can be set per Task call. Tasks 2, 5 and 6 use these.

- [ ] **Step 1: Write the failing checks.** Append to `tests/test_repo.sh`:

```bash
# claude-code-support: Claude Code denies everything opencode denies
has claude/settings.json '"deny"'
if python3 - <<'PY'
import json, sys
oc = json.load(open("opencode.json"))["permission"]
cc = json.load(open("claude/settings.json"))["permissions"]["deny"]
need = []
for pat, v in oc["bash"].items():
    if v == "deny":
        need.append("Bash(%s)" % pat)
for pat, v in oc["external_directory"].items():
    if v == "deny":
        base = pat[:-2] if pat.endswith("/*") else pat
        need += ["Read(%s/**)" % base, "Edit(%s/**)" % base]
missing = [n for n in need if n not in cc]
if missing:
    print("missing: " + ", ".join(missing)); sys.exit(1)
PY
then echo "ok   claude/settings.json denies all opencode.json denies"
else echo "FAIL claude/settings.json denies all opencode.json denies"; fail=1
fi
has docs/superpowers/decisions/2026-11-29-claude-code-flags.md '**Decision**'
```

- [ ] **Step 2: Run** `bash tests/test_repo.sh`. Expected: these lines FAIL.

- [ ] **Step 3: Write `claude/settings.json`:**

```json
{
  "permissions": {
    "deny": [
      "Bash(sudo *)",
      "Bash(git push*)",
      "Bash(rm -rf /*)",
      "Bash(rm -rf ~*)",
      "Read(~/.ssh/**)",
      "Edit(~/.ssh/**)",
      "Read(~/.hermes/**)",
      "Edit(~/.hermes/**)"
    ]
  }
}
```

- [ ] **Step 4: Run** `bash tests/test_repo.sh`. Expected: the deny-list line passes; only the decision line fails.

- [ ] **Step 5: Probe the owner's Claude Code.** Work in a throwaway git repo under `${TMPDIR:-/tmp}` (never this repo). Use `--no-session-persistence` and `--max-budget-usd 1` on every probe. Do not read or print anything under `~/.claude` beyond listing `~/.claude/skills` names. Run and record the output of each:

  1. `claude --version` and `claude auth status`.
  2. Skills: `claude -p --no-session-persistence --setting-sources project,local --settings <repo>/claude/settings.json "List the names of every skill you can use, one per line, then stop."` Compare the names to `ls ~/.claude/skills`. If any owner skill appears, try `--setting-sources ""`, then `--disable-slash-commands` together with `--plugin-dir` (check the plugin's skills still appear). `<SOURCES>` is the first value that hides every owner skill and keeps plugin skills.
  3. Deny under bypass: with `--permission-mode bypassPermissions --settings <repo>/claude/settings.json`, ask it to run `git push origin HEAD:refs/heads/probe` against a bare repo it may push to (`git init --bare` under TMPDIR, added as `origin`). It must be denied, and the bare repo must have no `probe` ref.
  4. Deny inside a subagent: with `--plugin-dir` pointing at a temp plugin holding one agent `probe-agent.md` (frontmatter `name: probe-agent`, `description: probe`, `tools: Bash`), ask the main session to have `probe-agent` run the same push. It must be denied.
  5. Subagent model: ask the main session to start `probe-agent` with model `haiku` through the Task tool and have the agent print which model it runs. `<SUBAGENT_MODEL>` is `task-param` if that works, else `frontmatter-only`.

- [ ] **Step 6: Write the decision record** `docs/superpowers/decisions/2026-11-29-claude-code-flags.md` in the AGENTS.md format (Decision, Context, Options considered, Reasoning, Impact, Next steps). The Decision names `<SOURCES>` and the result of probe 5, and quotes the probe outputs for 3 and 4.

  If probe 2 finds no value that hides the owner's skills, or probe 3 or 4 shows a push that was not denied, or probe 5 gives `frontmatter-only` (then FR-013 cannot be met): write a record in `docs/superpowers/need-review/2026-11-29-claude-code-flags.md` instead (AGENTS.md need-review format), commit it with the deny list and test, and end with `OUTCOME: DEVIATION <which probe failed>`.

- [ ] **Step 7: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 8: Commit**

```bash
git add claude/settings.json docs/superpowers/decisions/2026-11-29-claude-code-flags.md tests/test_repo.sh
git commit -m "feat: Claude Code deny list and flag probe"
```

---

### Task 2: `bin/run-claude.sh`

**Files:**
- Create: `bin/run-claude.sh`
- Create: `tests/test_run_claude.sh`

**Interfaces:**
- Consumes: `<SOURCES>` from Task 1's decision record.
- Produces: `run-claude.sh <workdir> <model> <prompt-file>`; reads `claude-settings.json`, `claude-headless.md` and `superpowers-dir` from its own directory and the plugin from `<its dir>/../claude-plugin`. Prints `LOG: <path>` on stderr and one `OUTCOME:` line on stdout.

- [ ] **Step 1: Write the failing test** `tests/test_run_claude.sh`:

```bash
#!/usr/bin/env bash
# Behaviour tests for bin/run-claude.sh, using a fake claude.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/work" "$tmp/prof/bin" "$tmp/prof/claude-plugin" "$tmp/sp"
cp bin/run-claude.sh "$tmp/prof/bin/run-claude.sh"
echo '{}' > "$tmp/prof/bin/claude-settings.json"
echo 'headless rules' > "$tmp/prof/bin/claude-headless.md"
printf '%s\n' "$tmp/sp" > "$tmp/prof/bin/superpowers-dir"
echo "do the task" > "$tmp/prompt.txt"

cat > "$tmp/fake-claude" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$FAKE_ARGS"
pwd > "$FAKE_ARGS.cwd"
printf '%b\n' "$FAKE_OUT"
exit "${FAKE_RC:-0}"
EOF
chmod +x "$tmp/fake-claude"
export CLAUDE_BIN="$tmp/fake-claude" BACKROOM_LOG_DIR="$tmp/logs" FAKE_ARGS="$tmp/args"
run() { bash "$tmp/prof/bin/run-claude.sh" "$tmp/work" opus "$tmp/prompt.txt"; }

check() { # check <name> <expected stdout> <fake output> [fake exit status]
  local got
  got=$(FAKE_OUT="$3" FAKE_RC="${4:-0}" run 2>/dev/null)
  if [ "$got" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: expected '$2', got '$got'"; fail=1; fi
}
check "done passes through" "OUTCOME: DONE" "working...\nOUTCOME: DONE"
check "deviation keeps its reason" "OUTCOME: DEVIATION needs a new dependency" "OUTCOME: DEVIATION needs a new dependency"
check "missing line is a failure" "OUTCOME: FAILED no outcome line" "all finished, I think"
check "nonzero exit is a failure" "OUTCOME: FAILED claude exited with status 3" "OUTCOME: DONE" 3
check "last outcome line wins" "OUTCOME: FAILED tests red" "OUTCOME: DONE\nOUTCOME: FAILED tests red"
check "colour codes are ignored" "OUTCOME: DONE" "\033[32mOUTCOME: DONE\033[0m"
check "indented line is accepted" "OUTCOME: DONE" "  OUTCOME: DONE  "
check "done with trailing words is rejected" "OUTCOME: FAILED no outcome line" "OUTCOME: DONE probably"
check "echoed prompt template is not an outcome" "OUTCOME: FAILED no outcome line" "OUTCOME: DEVIATION <reason> or OUTCOME: FAILED <reason>.\nstopped early"

FAKE_OUT="OUTCOME: DONE" run >/dev/null 2>"$tmp/err"
args=$(cat "$tmp/args")
has_arg() { if printf '%s\n' "$args" | grep -Fxq -- "$1"; then echo "ok   passes $1"; else echo "FAIL passes $1"; fail=1; fi; }
pair() { # pair <flag> <value>: the flag is directly followed by the value
  if printf '%s\n' "$args" | grep -A1 -Fx -- "$1" | tail -n 1 | grep -Fxq -- "$2"; then echo "ok   $1 $2"; else echo "FAIL $1 $2"; fail=1; fi
}
has_arg -p
has_arg --no-session-persistence
pair --model opus
pair --permission-mode bypassPermissions
pair --settings "$tmp/prof/bin/claude-settings.json"
pair --append-system-prompt-file "$tmp/prof/bin/claude-headless.md"
pair --setting-sources "<SOURCES>"
if printf '%s\n' "$args" | grep -Fxq -- "$tmp/sp" && printf '%s\n' "$args" | grep -Fxq -- "$(cd "$tmp/prof/claude-plugin" && pwd)"; then
  echo "ok   loads the superpowers and Backroom plugins"; else echo "FAIL loads the superpowers and Backroom plugins"; fail=1; fi
if printf '%s\n' "$args" | grep -Fxq 'do the task'; then echo "ok   passes the prompt"; else echo "FAIL passes the prompt"; fail=1; fi
if [ "$(cat "$tmp/args.cwd")" = "$(cd "$tmp/work" && pwd)" ]; then echo "ok   runs in the workdir"; else echo "FAIL runs in the workdir"; fail=1; fi
if printf '%s\n' "$args" | grep -Eq -- '^--(bare|dangerously-skip-permissions)$'; then echo "FAIL no --bare or skip-permissions"; fail=1; else echo "ok   no --bare or skip-permissions"; fi
if grep -q '^LOG: ' "$tmp/err"; then echo "ok   prints LOG on stderr"; else echo "FAIL prints LOG on stderr"; fail=1; fi
if bash "$tmp/prof/bin/run-claude.sh" "$tmp/nope" opus "$tmp/prompt.txt" >/dev/null 2>&1; then echo "FAIL usage error exits non-zero"; fail=1; else echo "ok   usage error exits non-zero"; fi
exit "$fail"
```

  Replace `<SOURCES>` with the exact value from Task 1's decision record. If that value is the empty string, check it with `pair --setting-sources ""`.

- [ ] **Step 2: Run** `bash tests/test_run_claude.sh`. Expected: FAIL (no `bin/run-claude.sh`).

- [ ] **Step 3: Write `bin/run-claude.sh`:**

```bash
#!/usr/bin/env bash
# Runs one headless Claude Code task and prints exactly one OUTCOME line on stdout.
# Usage: run-claude.sh <workdir> <model> <prompt-file>
# Reads claude-settings.json, claude-headless.md and superpowers-dir from its own
# folder, and Backroom's plugin from ../claude-plugin. install.sh puts them there.
set -uo pipefail

if [ "$#" -ne 3 ] || [ ! -d "$1" ] || [ ! -f "$3" ]; then
  echo "usage: run-claude.sh <workdir> <model> <prompt-file>" >&2
  exit 2
fi
workdir=$1
model=$2
prompt_file=$3
here=$(cd "$(dirname "$0")" && pwd)
plugin=$(cd "$here/../claude-plugin" 2>/dev/null && pwd) || { echo "run-claude.sh: no $here/../claude-plugin" >&2; exit 2; }
superpowers=$(head -n 1 "$here/superpowers-dir" 2>/dev/null)
[ -n "$superpowers" ] || { echo "run-claude.sh: no $here/superpowers-dir" >&2; exit 2; }
bin=${CLAUDE_BIN:-claude}
log_dir=${BACKROOM_LOG_DIR:-${TMPDIR:-/tmp}/backroom-logs}
mkdir -p "$log_dir"
log="$log_dir/run-$(date +%Y%m%d-%H%M%S)-$$.log"
echo "LOG: $log" >&2

# The owner's own settings are left out (setting sources), and the run leaves no
# session behind. Limits come from Backroom's settings file, which still applies
# in bypass mode.
( cd "$workdir" && "$bin" -p \
    --model "$model" \
    --permission-mode bypassPermissions \
    --settings "$here/claude-settings.json" \
    --setting-sources "<SOURCES>" \
    --no-session-persistence \
    --append-system-prompt-file "$here/claude-headless.md" \
    --plugin-dir "$superpowers" \
    --plugin-dir "$plugin" \
    "$(cat "$prompt_file")" ) >"$log" 2>&1 </dev/null
rc=$?

# A crashed run is a failure even if it printed DONE before dying.
if [ "$rc" -ne 0 ]; then
  echo "OUTCOME: FAILED claude exited with status $rc"
  exit 0
fi

esc=$(printf '\033')
# A line still holding the prompt's "<reason>" placeholder is an echo of the
# instructions, not an outcome.
line=$(sed "s/${esc}\[[0-9;]*[a-zA-Z]//g" "$log" \
  | grep -E '^[[:space:]]*OUTCOME: (DONE[[:space:]]*$|DEVIATION .+|FAILED .+)' \
  | grep -vF '<reason>' \
  | tail -n 1 \
  | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')
echo "${line:-OUTCOME: FAILED no outcome line}"
```

  Replace `<SOURCES>` with Task 1's value. If Task 1 found that `--disable-slash-commands` is also needed, add it and add `has_arg --disable-slash-commands` to the test. `chmod +x bin/run-claude.sh`.

- [ ] **Step 4: Run** `bash tests/test_run_claude.sh`, then `bash tests/run.sh`. Expected: all ok, `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add bin/run-claude.sh tests/test_run_claude.sh
git commit -m "feat: headless Claude Code runner"
```

---

### Task 3: Hermes developer uses Claude Code for `claude-code/` models

**Files:**
- Modify: `profiles/developer/SOUL.md` (step 2's `developer_model:` line, step 5)
- Modify: `install.sh` (`install_project`: the model check and step `2/9 developer runner`)
- Modify: `tests/test_repo.sh`, `tests/test_install.sh`

**Interfaces:**
- Consumes: `bin/run-claude.sh` and the installed layout above.
- Produces: `assemble_plugin <dest>` in `install.sh` (copies `claude-plugin/.claude-plugin`, `claude-plugin/agents` if present on `$REF`, and every `oc_skills` skill into `<dest>/skills/<name>` with `put_skill`). Task 9 reuses it.

- [ ] **Step 1: Write the failing checks.** Append to `tests/test_repo.sh`:

```bash
# claude-code-support: the developer picks its runner by the model prefix
has profiles/developer/SOUL.md 'claude-code/'
has profiles/developer/SOUL.md 'bash ~/.hermes/profiles/developer-<project>/bin/run-claude.sh'
has profiles/developer/SOUL.md 'Never start `claude` yourself'
```

  Append to `tests/test_install.sh`, before its final pass/fail lines (reuse its `raw_out`, `install_out`, `ok`, `bad` helpers and `$tmp`):

```bash
# claude-code-support: the Claude Code runner and its files are installed
d="$tmp/h/profiles/developer-backroom"
for f in bin/run-claude.sh bin/claude-settings.json bin/claude-headless.md bin/superpowers-dir; do
  if [ -s "$d/$f" ]; then ok "developer has $f"; else bad "developer has $f"; fi
done
if [ -x "$d/bin/run-claude.sh" ]; then ok "run-claude.sh is executable"; else bad "run-claude.sh is executable"; fi
if [ "$(cat "$d/bin/superpowers-dir")" = "$tmp/sp" ]; then ok "superpowers-dir names the fork"; else bad "superpowers-dir names the fork"; fi
if [ -f "$d/claude-plugin/.claude-plugin/plugin.json" ] && [ -f "$d/claude-plugin/skills/drawio/.installed-by-backroom" ] \
  && [ -f "$d/claude-plugin/skills/constraint-driven-development/SKILL.md" ]; then
  ok "developer claude-plugin has the manifest and Backroom's skills"
else bad "developer claude-plugin has the manifest and Backroom's skills"; fi
if [ ! -e "$d/claude-plugin/pm.md" ]; then ok "developer claude-plugin has no pm.md"; else bad "developer claude-plugin has no pm.md"; fi
# A claude-code/ developer model needs claude, not an opencode listing.
cat > "$tmp/stub/claude" <<'EOF'
#!/usr/bin/env bash
echo "claude $*" >> "$STUB_LOG"
exit 0
EOF
chmod +x "$tmp/stub/claude"
: > "$tmp/log"
out=$(install_out BACKROOM_DEVELOPER_MODEL=claude-code/opus); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq 'BACKROOM_DEVELOPER_MODEL=claude-code/opus' "$pm/.env" && ! grep -q '^opencode models' "$tmp/log"; then
  ok "claude-code/ model is accepted without asking opencode"
else bad "claude-code/ model is accepted without asking opencode"; fi
rm -f "$tmp/stub/claude"
out=$(install_out HERMES_HOME="$tmp/h-noclaude" BACKROOM_DEVELOPER_MODEL=claude-code/opus); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'claude is not installed'; then
  ok "claude-code/ model without claude stops"
else bad "claude-code/ model without claude stops"; fi
install_out BACKROOM_DEVELOPER_MODEL=cliproxy/claude-sonnet-5-5 >/dev/null
```

  The plugin manifest check needs `claude-plugin/.claude-plugin/plugin.json`; create it now (Task 4 keeps it):

```json
{
  "name": "backroom",
  "description": "Backroom's developer and reviewer subagents and skills",
  "version": "1.0.0"
}
```

  Add `claude claude-plugin` to the `cp -R install.sh profiles bin opencode "$tmp/repo/"` line near the top of `tests/test_install.sh` so the sandbox repo has them.

- [ ] **Step 2: Run** `bash tests/test_repo.sh; bash tests/test_install.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: Developer SOUL.** In `profiles/developer/SOUL.md`:
  - Change the `developer_model:` bullet to: `` `developer_model:` the model, for example `cliproxy/claude-sonnet-5-5` (opencode) or `claude-code/opus` (Claude Code) ``.
  - Replace the runner block in step 5 with:

```
   Pick the runner by the model. If `developer_model:` starts with
   `claude-code/`, run Claude Code with the rest of the model name, for
   `claude-code/opus` that is `opus`:

   ```
   bash ~/.hermes/profiles/developer-<project>/bin/run-claude.sh "$HERMES_KANBAN_WORKSPACE" "<model after claude-code/>" "<prompt file>"
   ```

   Otherwise run opencode:

   ```
   bash ~/.hermes/profiles/developer-<project>/bin/run-opencode.sh "$HERMES_KANBAN_WORKSPACE" "<developer_model>" "<prompt file>"
   ```

   Both runners print the same lines and are handled the same way. Never
   start `claude` yourself, and never use the claude-code skill's tmux or
   interactive mode: only the runner reports to the board.
```

  - In the first paragraph and step 5's heartbeat note, say "the runner" where it says "opencode" (`kanban_heartbeat(note="runner running")`). Keep `bin/run-opencode.sh` mentioned (an existing check needs it).

- [ ] **Step 4: install.sh.**
  - Add `bin/run-claude.sh claude/settings.json claude-plugin/.claude-plugin/plugin.json` to the list of files checked with `cat-file -e` before any change.
  - Add, after `put_skill`:

```bash
# assemble_plugin <dest>: Backroom's Claude Code plugin, the manifest and agents
# from $REF and every skill opencode gets, each marked as Backroom's.
assemble_plugin() {
  local dest=$1 n src
  mkdir -p "$dest/skills"
  rm -rf "$dest/.claude-plugin" "$dest/agents"
  git -C "$HOME_REPO" archive "$REF" claude-plugin/.claude-plugin | tar -x -C "$dest" --strip-components 1
  if git -C "$HOME_REPO" cat-file -e "$REF:claude-plugin/agents" 2>/dev/null; then
    git -C "$HOME_REPO" archive "$REF" claude-plugin/agents | tar -x -C "$dest" --strip-components 1
  fi
  oc_skills | while read -r n src; do put_skill "$src" "$dest/skills/$n"; done
}
```

  - In `install_project`, replace the `opencode models` check with:

```bash
  case "$dev_model" in
    claude-code/*)
      command -v "${CLAUDE_BIN:-claude}" >/dev/null 2>&1 \
        || stop "claude is not installed, and the developer model $dev_model needs it" "Install Claude Code (npm install -g @anthropic-ai/claude-code), or choose an opencode model, then run install.sh again" ;;
    *)
      opencode models 2>/dev/null | grep -Fx -- "$dev_model" >/dev/null \
        || stop "opencode does not list the developer model $dev_model" "Run opencode auth login, or set BACKROOM_DEVELOPER_MODEL to a model opencode models lists, then run install.sh again" ;;
  esac
```

  (Keep the existing comment about `grep -q` above the opencode line.)
  - In step `2/9 developer runner`, after the opencode runner:

```bash
  from_ref bin/run-claude.sh > "$H/profiles/$dev/bin/run-claude.sh"
  chmod +x "$H/profiles/$dev/bin/run-claude.sh"
  from_ref claude/settings.json > "$H/profiles/$dev/bin/claude-settings.json"
  from_ref opencode/headless-exception.md > "$H/profiles/$dev/bin/claude-headless.md"
  printf '%s\n' "$SUPERPOWERS" > "$H/profiles/$dev/bin/superpowers-dir"
  assemble_plugin "$H/profiles/$dev/claude-plugin"
  did "bin/run-claude.sh and its Claude Code files"
```

  `oc_skills` is defined before `install_project` runs; check that and move it up if needed.

- [ ] **Step 5: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 6: Commit**

```bash
git add profiles/developer/SOUL.md install.sh claude-plugin/.claude-plugin/plugin.json tests/test_repo.sh tests/test_install.sh
git commit -m "feat: Hermes developer runs Claude Code for claude-code/ models"
```

---

### Task 4: Session subagents (parallel with Task 5)

**Files:**
- Create: `claude-plugin/agents/backroom-developer.md`
- Create: `claude-plugin/agents/backroom-reviewer.md`
- Modify: `tests/test_repo.sh`

**Interfaces:**
- Produces: agents `backroom-developer` and `backroom-reviewer`. Each is started by the session PM with a prompt that begins `BACKROOM SESSION TASK` and holds `Worktree:`, `Branch:`, `Spec:`, `Plan:`, `Work:` and, for the reviewer, `Base:` and `Round:` (or `Final review`). Developer ends with `OUTCOME: DONE|DEVIATION <reason>|FAILED <reason>`. Reviewer ends with `OUTCOME: APPROVED|CHANGES <findings>|DEVIATION <reason>`.

- [ ] **Step 1: Write the failing checks.** Append to `tests/test_repo.sh`:

```bash
# claude-code-support: session subagents
a=claude-plugin/agents
has $a/backroom-developer.md 'name: backroom-developer'
has $a/backroom-developer.md 'BACKROOM SESSION TASK'
has $a/backroom-developer.md 'constraint-driven-development'
has $a/backroom-developer.md 'test-driven development'
has $a/backroom-developer.md 'docs/superpowers/decisions/'
has $a/backroom-developer.md 'docs/superpowers/need-review/'
has $a/backroom-developer.md 'Never push'
has $a/backroom-developer.md 'OUTCOME: DONE'
has $a/backroom-developer.md 'OUTCOME: DEVIATION'
has $a/backroom-developer.md 'OUTCOME: FAILED'
has $a/backroom-reviewer.md 'name: backroom-reviewer'
has $a/backroom-reviewer.md 'BACKROOM SESSION TASK'
has $a/backroom-reviewer.md 'Round 1: read the diff before'
has $a/backroom-reviewer.md 'Round 2: run the work'
has $a/backroom-reviewer.md 'Round 3: audit strictly against the spec'
has $a/backroom-reviewer.md 'It was introduced by this change'
has $a/backroom-reviewer.md 'merge-tree --write-tree'
has $a/backroom-reviewer.md 'OUTCOME: APPROVED'
has $a/backroom-reviewer.md 'OUTCOME: CHANGES'
has $a/backroom-reviewer.md 'OUTCOME: DEVIATION'
has $a/backroom-reviewer.md 'Never edit the work under review'
lacks $a/backroom-reviewer.md 'git push'
lacks $a/backroom-reviewer.md 'gh pr create'
lacks $a/backroom-developer.md 'kanban_'
lacks $a/backroom-reviewer.md 'kanban_'
```

- [ ] **Step 2: Run** `bash tests/test_repo.sh`. Expected: FAIL.

- [ ] **Step 3: Write `backroom-developer.md`.** Frontmatter:

```
---
name: backroom-developer
description: Backroom developer. Implements one plan task (or the whole plan) on the feature branch in a Backroom Claude Code session. Start it only from the Backroom PM with a BACKROOM SESSION TASK prompt.
tools: Read, Edit, Write, Bash, Glob, Grep, Skill
---
```

  Body, in Backroom's plain style:
  - The prompt starts with `BACKROOM SESSION TASK` and names `Worktree:`, `Branch:`, `Spec:`, `Plan:`, `Work:`. If one is missing, end with `OUTCOME: FAILED task prompt is missing <field>`.
  - Work only in the worktree. First check `git -C <worktree> rev-parse --abbrev-ref HEAD` prints the branch; if not, end with `OUTCOME: FAILED feature worktree missing or on the wrong branch`.
  - Copy the rules of `opencode/headless-exception.md` (the bullets under "Backroom headless runs"), adapted: nobody answers questions, the spec and plan are approved, no brainstorming or plans, no other subagents, test-driven development, run the test command from `AGENTS.md`, hold the floor of the `constraint-driven-development` skill (load it), never weaken tests, write a need-review record and end with DEVIATION when the tests can pass only by breaking the floor.
  - Copy the "Rules:" of the developer SOUL's prompt: read AGENTS.md, the spec and the plan first; stay inside the worktree; commit on the current branch; never push, never switch branches, never touch `main` or `dev`; scope, public interface, data model, dependency or plan-task changes → need-review record, commit, `OUTCOME: DEVIATION <reason>`; record own choices in `docs/superpowers/decisions/`.
  - If the prompt holds `A reviewer rejected the previous attempt` findings, fix exactly those and nothing else. If it holds `A previous attempt failed`, run `git status` first and finish or revert leftovers.
  - Before ending, `git status --porcelain` must print nothing.
  - End the final message with exactly one line: `OUTCOME: DONE`, `OUTCOME: DEVIATION <reason>` or `OUTCOME: FAILED <reason>`.

- [ ] **Step 4: Write `backroom-reviewer.md`.** Frontmatter as above with `name: backroom-reviewer`, a description saying it reviews one task or the whole feature for the Backroom PM, and `tools: Read, Bash, Glob, Grep, Skill`. Body:
  - The prompt starts with `BACKROOM SESSION TASK` and names `Worktree:`, `Branch:`, `Spec:`, `Plan:`, `Work:`, and either `Base: <commit>` with `Round: <1|2|3>`, or `Final review`.
  - Copy from `profiles/reviewer/SOUL.md` word for word where it applies: "Before any verdict" steps 3 to 6 (the change is `git diff <Base>..HEAD`; the three round approaches; claims are not evidence; run the test command; map acceptance scenarios to evidence) and the whole "What counts as a finding" section.
  - Verdict: no blocking findings → list minor findings, then `OUTCOME: APPROVED`. Blocking findings → list each with file and line, how to reproduce it, what would resolve it, then `OUTCOME: CHANGES <one-line summary>` (the PM stops at round 3). A departure from the spec that the spec does not allow → `OUTCOME: DEVIATION <what departs and why it matters>`.
  - Final review: `git -C <worktree> fetch origin`; the change is `git diff origin/dev...HEAD`; run the tests; map every acceptance scenario; `git -C <worktree> merge-tree --write-tree origin/dev HEAD` must exit 0, else `OUTCOME: CHANGES conflicts with dev`. No blocking findings → write a short PR body (spec path, summary, checks run) in the final message, then `OUTCOME: APPROVED`. Do not push and do not open a PR: the owner does that.
  - Never: never edit the work under review, never write files in the repo, never merge, never touch `main` or `dev`.

- [ ] **Step 5: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 6: Commit**

```bash
git add claude-plugin/agents tests/test_repo.sh
git commit -m "feat: Backroom developer and reviewer subagents for Claude Code"
```

---

### Task 5: Session PM instructions (parallel with Task 4)

**Files:**
- Create: `claude-plugin/pm.md`
- Modify: `tests/test_repo.sh`

**Interfaces:**
- Consumes: the subagent prompt format from Task 4's Interfaces; Task 1's decision record.
- Produces: `claude-plugin/pm.md`, passed by `backroom-claude` with `--append-system-prompt-file`.

- [ ] **Step 1: Write the failing checks.** Append to `tests/test_repo.sh`:

```bash
# claude-code-support: the session PM
p=claude-plugin/pm.md
has $p '# Backroom PM (Claude Code session)'
has $p 'You never write code'
has $p 'at most 10 questions per feature'
has $p 'git -C "$repo" worktree add "$repo/.worktrees/feature/<slug>" -b feature/<slug> origin/dev'
has $p 'templates/spec-template.md'
has $p 'writing-plans'
has $p 'Mode:'
has $p 'Developer model:'
has $p 'Reviewer model:'
has $p 'backroom-developer'
has $p 'backroom-reviewer'
has $p 'BACKROOM SESSION TASK'
has $p 'base: '
has $p 'A reviewer rejected the previous attempt'
has $p 'A previous attempt failed'
has $p 'docs/superpowers/need-review/'
has $p 'backroom-pr-<slug>.md'
has $p 'backroom-claude --open-pr <slug>'
has $p 'gh pr create --base main --head dev'
has $p 'merge --ff-only origin/dev'
has $p 'backroom-merge.lock'
has $p 'Never push'
lacks $p 'kanban'
lacks $p 'Telegram'
lacks $p '[SILENT]'
lacks $p 'install.sh'
lacks $p 'gateway'
```

- [ ] **Step 2: Run** `bash tests/test_repo.sh`. Expected: FAIL.

- [ ] **Step 3: Write `claude-plugin/pm.md`.** Start from `profiles/pm/SOUL.md` and keep its wording wherever it still applies. Changes:
  - Title `# Backroom PM (Claude Code session)`. You are the PM of the project whose repo is the session's working directory (`repo` below is `git rev-parse --show-toplevel` of the main checkout, never a worktree). Backroom's files (`templates/spec-template.md`, `AGENTS.md` sections, `docs/images/README.md`) are read from the Backroom repo named in the launcher's `BACKROOM_HOME` environment variable. You never write code.
  - Drop: the env-var check, "When you may message the owner", `[SILENT]`, the clarify tool, Telegram, the board, `hermes` commands, steps 7 to 10 of promotion. Use `$repo` wherever the SOUL says `$BACKROOM_REPO`, and `$BACKROOM_HOME` for Backroom's own files.
  - Keep: "Writing in the repo" and the merge lock; steps 1 (design, at most 10 questions per feature, one per message, ordinary messages), 1b (the worktree command, with `$repo`), 2 (spec, diagrams with the drawio skill), 3 (plan with the writing-plans skill, never ask for approval).
  - Step 4: choose the mode as the SOUL says. Propose the developer model `sonnet` and the reviewer model `opus`. Ask in chat: `Plan ready: <N> tasks. Mode: <m>. Developer: <d>. Reviewer: <r>. Reply go, or change any of these.` Wait for the owner (no timer). Write the `Mode:`, `Developer model:`, `Reviewer model:` lines at the top of the plan and commit.
  - Step 5 becomes "Run the tasks": in split mode one plan task at a time in plan order, in single mode the whole plan once. For each: record `base: <git -C <worktree> rev-parse HEAD>` in your notes before the first developer run; start `backroom-developer` (Task tool, with the plan's developer model; the reviewer gets the plan's reviewer model) with:

```
BACKROOM SESSION TASK
Worktree: <repo>/.worktrees/feature/<slug>
Branch: feature/<slug>
Spec: <spec>
Plan: <plan>
Work: <"Implement task N of the plan." or "Implement every task in the plan, in order.">
```

    plus, when retrying, the `A reviewer rejected the previous attempt. Fix exactly these findings and nothing else:` block with the findings word for word, or the `A previous attempt failed: <reason>` block. Handle its last `OUTCOME:` line: `DONE` → check `git status --porcelain` is empty and `git log <start>..HEAD` has a commit (else treat as `FAILED work was not committed`), then start `backroom-reviewer` with the same lines plus `Base: <base>` and `Round: <n>`; `FAILED` → run the developer once more with the failure block; a second failure → tell the owner `failed twice: <reason>` and wait; `DEVIATION` → as below. No `OUTCOME:` line counts as `FAILED no outcome line`.
  - Reviewer outcomes: `APPROVED` → next task; `CHANGES` in round 1 or 2 → run the developer with the findings, then the reviewer with the next round; in round 3 → tell the owner `rejected three times: <summary>` and wait; `DEVIATION` → as below.
  - Deviations: write a record in `docs/superpowers/need-review/` (AGENTS.md format), commit it on the feature branch, tell the owner what departs, the options and your recommendation, and wait. When the owner decides, update the spec and plan and commit them, then run the task again from a fresh developer run.
  - Final review: after the last task, start `backroom-reviewer` with `Work: Final review of the whole feature.` and `Final review`. On `APPROVED`, write the PR file `${TMPDIR:-/tmp}/backroom-pr-<slug>.md` (title on line 1, blank line, then the reviewer's PR body), and send one summary: what was built, the records written, and as the last lines: `Run backroom-claude --open-pr <slug> from the repo to push the branch and open the PR to dev. Merge it on GitHub, then say promote.`
  - Promotion: steps 1 to 6 of the SOUL with `$repo`, including `gh pr create --base main --head dev` and the merge lock around `merge --ff-only origin/dev`. Only on the owner's own message. After step 6, report the new `main` commit; no install, no restart.
  - Never: never write code; never commit to `main` or `dev`; Never push; never force push; never merge a PR; never ask for plan approval; never read `.env` files.

- [ ] **Step 4: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add claude-plugin/pm.md tests/test_repo.sh
git commit -m "feat: Backroom PM for Claude Code sessions"
```

---

### Task 6: `bin/backroom-claude` starts a session

**Files:**
- Create: `bin/backroom-claude`
- Create: `tests/test_backroom_claude.sh`

**Interfaces:**
- Consumes: the claude-target installed layout (`$BACKROOM_CLAUDE_HOME`, default `${HERMES_HOME:-$HOME/.hermes}/backroom/claude`), `<SOURCES>` from Task 1.
- Produces: `backroom-claude <repo>`; exits 2 on usage errors, 1 on a failed check. Task 7 adds `--open-pr`.

- [ ] **Step 1: Write the failing test** `tests/test_backroom_claude.sh`:

```bash
#!/usr/bin/env bash
# Behaviour tests for bin/backroom-claude, with a fake claude and gh.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
git_as() { git -c user.name=t -c user.email=t@example.invalid "$@"; }

ch="$tmp/claude-home"; mkdir -p "$ch/plugin/.claude-plugin" "$tmp/sp"
echo '{}' > "$ch/settings.json"; echo '# pm' > "$ch/pm.md"; printf '%s\n' "$tmp/sp" > "$ch/superpowers-dir"
cat > "$tmp/fake-claude" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$FAKE_ARGS"; pwd > "$FAKE_ARGS.cwd"; env > "$FAKE_ARGS.env"
EOF
chmod +x "$tmp/fake-claude"
export CLAUDE_BIN="$tmp/fake-claude" BACKROOM_CLAUDE_HOME="$ch" FAKE_ARGS="$tmp/args" HOME="$tmp/home"
mkdir -p "$tmp/home"

git init -q -b main "$tmp/proj"; echo x > "$tmp/proj/f"; git -C "$tmp/proj" add -A; git_as -C "$tmp/proj" commit -qm init
git -C "$tmp/proj" branch dev
before=$(git -C "$tmp/proj" status --porcelain; ls -A "$tmp/home")

bash bin/backroom-claude "$tmp/proj"; rc=$?
args=$(cat "$tmp/args" 2>/dev/null)
pair() { if printf '%s\n' "$args" | grep -A1 -Fx -- "$1" | tail -n 1 | grep -Fxq -- "$2"; then ok "$1 $2"; else bad "$1 $2"; fi; }
if [ "$rc" -eq 0 ]; then ok "starts claude"; else bad "starts claude (rc $rc)"; fi
pair --settings "$ch/settings.json"
pair --permission-mode bypassPermissions
pair --append-system-prompt-file "$ch/pm.md"
pair --setting-sources "<SOURCES>"
if printf '%s\n' "$args" | grep -Fxq -- "$ch/plugin" && printf '%s\n' "$args" | grep -Fxq -- "$tmp/sp"; then ok "loads both plugins"; else bad "loads both plugins"; fi
if printf '%s\n' "$args" | grep -Fxq -- -p; then bad "session is interactive (no -p)"; else ok "session is interactive (no -p)"; fi
if [ "$(cat "$tmp/args.cwd")" = "$(cd "$tmp/proj" && pwd)" ]; then ok "runs in the repo"; else bad "runs in the repo"; fi
if grep -Fxq "BACKROOM_HOME=$(pwd)" "$tmp/args.env" || grep -q '^BACKROOM_HOME=/' "$tmp/args.env"; then ok "sets BACKROOM_HOME"; else bad "sets BACKROOM_HOME"; fi
if [ "$before" = "$(git -C "$tmp/proj" status --porcelain; ls -A "$tmp/home")" ]; then ok "writes nothing to the repo or home"; else bad "writes nothing to the repo or home"; fi

rm -f "$tmp/args"
out=$(bash bin/backroom-claude "$tmp/nope" 2>&1); rc=$?
if [ "$rc" -ne 0 ] && [ ! -e "$tmp/args" ] && printf '%s' "$out" | grep -q 'not a git repo'; then ok "a path that is not a repo stops"; else bad "a path that is not a repo stops"; fi
git init -q -b main "$tmp/nodev"; echo x > "$tmp/nodev/f"; git -C "$tmp/nodev" add -A; git_as -C "$tmp/nodev" commit -qm init
out=$(bash bin/backroom-claude "$tmp/nodev" 2>&1); rc=$?
if [ "$rc" -ne 0 ] && [ ! -e "$tmp/args" ] && printf '%s' "$out" | grep -q 'no dev branch'; then ok "a repo without dev stops"; else bad "a repo without dev stops"; fi
out=$(BACKROOM_CLAUDE_HOME="$tmp/none" bash bin/backroom-claude "$tmp/proj" 2>&1); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'install.sh --project'; then ok "a missing install says to install"; else bad "a missing install says to install"; fi
out=$(bash bin/backroom-claude 2>&1); rc=$?
if [ "$rc" -eq 2 ]; then ok "no argument is a usage error"; else bad "no argument is a usage error"; fi

exit "$fail"
```

  Replace `<SOURCES>` with Task 1's value. The `BACKROOM_HOME` line accepts any absolute path because the installed launcher learns it from `$BACKROOM_CLAUDE_HOME/backroom-home` (Step 3).

- [ ] **Step 2: Run** `bash tests/test_backroom_claude.sh`. Expected: FAIL.

- [ ] **Step 3: Write `bin/backroom-claude`:**

```bash
#!/usr/bin/env bash
# Starts a Backroom Claude Code session in a project repo, or (--open-pr)
# pushes a finished feature branch and opens its pull request to dev.
# Usage: backroom-claude <repo>
#        backroom-claude --open-pr <slug>
set -uo pipefail
die() { echo "backroom-claude: $1" >&2; exit "${2:-1}"; }
usage() { echo "usage: backroom-claude <repo> | backroom-claude --open-pr <slug>" >&2; exit 2; }
CH=${BACKROOM_CLAUDE_HOME:-${HERMES_HOME:-$HOME/.hermes}/backroom/claude}
bin=${CLAUDE_BIN:-claude}

start_session() { # start_session <repo>
  local repo=$1 sp
  [ -d "$repo" ] && git -C "$repo" rev-parse --git-dir >/dev/null 2>&1 || die "$repo is not a git repo"
  repo=$(cd "$repo" && pwd)
  git -C "$repo" show-ref --verify --quiet refs/heads/dev || die "$repo has no dev branch. Run install.sh --project $repo --name <name> --target claude"
  for f in settings.json pm.md superpowers-dir plugin/.claude-plugin; do
    [ -e "$CH/$f" ] || die "Backroom for Claude Code is not installed ($CH/$f is missing). Run install.sh --project $repo --name <name> --target claude"
  done
  sp=$(head -n 1 "$CH/superpowers-dir")
  BACKROOM_HOME=$(head -n 1 "$CH/backroom-home" 2>/dev/null || (cd "$(dirname "$0")/.." && pwd))
  export BACKROOM_HOME
  cd "$repo" || die "cannot enter $repo"
  exec "$bin" \
    --permission-mode bypassPermissions \
    --settings "$CH/settings.json" \
    --setting-sources "<SOURCES>" \
    --append-system-prompt-file "$CH/pm.md" \
    --plugin-dir "$sp" \
    --plugin-dir "$CH/plugin"
}

case "${1:-}" in
  '') usage ;;
  --open-pr) [ $# -eq 2 ] || usage; open_pr "$2" ;;
  -*) usage ;;
  *) [ $# -eq 1 ] || usage; start_session "$1" ;;
esac
```

  Leave `open_pr` for Task 7; until then add `open_pr() { die "--open-pr is not built yet" 2; }` above the `case`. `chmod +x bin/backroom-claude`. Replace `<SOURCES>`.

  Add `backroom-home` to the installed layout: Task 9 writes `$H/backroom/claude/backroom-home` with `$HOME_REPO`.

- [ ] **Step 4: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add bin/backroom-claude tests/test_backroom_claude.sh
git commit -m "feat: backroom-claude starts a Backroom Claude Code session"
```

---

### Task 7: `backroom-claude --open-pr`

**Files:**
- Modify: `bin/backroom-claude` (replace the `open_pr` stub)
- Modify: `tests/test_backroom_claude.sh` (append before `exit`)

**Interfaces:**
- Consumes: the PR file `${TMPDIR:-/tmp}/backroom-pr-<slug>.md` the session PM writes.
- Produces: `backroom-claude --open-pr <slug>`, run from anywhere inside the project repo or its worktrees; prints the PR URL on stdout.

- [ ] **Step 1: Write the failing tests.** Append:

```bash
# --open-pr: push only the feature branch, then open or reuse its PR to dev
git init -q --bare "$tmp/origin.git"
git -C "$tmp/proj" remote add origin "$tmp/origin.git"
git -C "$tmp/proj" push -q origin main dev
git -C "$tmp/proj" worktree add -q "$tmp/proj/.worktrees/feature/thing" -b feature/thing dev
echo y > "$tmp/proj/.worktrees/feature/thing/g"; git -C "$tmp/proj/.worktrees/feature/thing" add -A
git_as -C "$tmp/proj/.worktrees/feature/thing" commit -qm thing
export TMPDIR="$tmp/t"; mkdir -p "$TMPDIR"
printf 'Add the thing\n\nSpec: docs/x.md\nChecks: tests\n' > "$TMPDIR/backroom-pr-thing.md"
cat > "$tmp/stub-gh" <<'EOF'
#!/usr/bin/env bash
echo "gh $*" >> "$GH_LOG"
case "$1 $2" in
  "pr list") printf '%s\n' "${GH_EXISTING:-}" ;;
  "pr create") echo "https://github.com/me/proj/pull/7" ;;
esac
EOF
chmod +x "$tmp/stub-gh"
# A git wrapper that logs every push, so the test can check the exact command.
mkdir -p "$tmp/wrap"
cat > "$tmp/wrap/git" <<EOF
#!/usr/bin/env bash
[ "\$1" = push ] || [ "\$3" = push ] && echo "git \$*" >> "$tmp/pushlog"
exec "$(command -v git)" "\$@"
EOF
chmod +x "$tmp/wrap/git"
openpr() { (cd "$1" && PATH="$tmp/wrap:$PATH" GH_BIN="$tmp/stub-gh" GH_LOG="$tmp/ghlog" bash "$OLDPWD/bin/backroom-claude" --open-pr "$2"); }
here=$(pwd)

: > "$tmp/ghlog"; : > "$tmp/pushlog"
out=$(cd "$here" && openpr "$tmp/proj" thing 2>&1); rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -Fq 'https://github.com/me/proj/pull/7'; then ok "--open-pr prints the PR link"; else bad "--open-pr prints the PR link: $out"; fi
if git --git-dir="$tmp/origin.git" show-ref --verify --quiet refs/heads/feature/thing; then ok "feature branch is pushed"; else bad "feature branch is pushed"; fi
if grep -Eq -- '--force|--force-with-lease|:' "$tmp/pushlog"; then bad "push has no force and no refspec"; else ok "push has no force and no refspec"; fi
if [ "$(git --git-dir="$tmp/origin.git" rev-parse dev)" = "$(git -C "$tmp/proj" rev-parse dev)" ]; then ok "dev on origin is unchanged"; else bad "dev on origin is unchanged"; fi
if grep -Fq 'gh pr create --base dev --head feature/thing --title Add the thing' "$tmp/ghlog"; then ok "opens the PR to dev with the file's title"; else bad "opens the PR to dev with the file's title"; fi
if grep -Fq -- '--body-file' "$tmp/ghlog"; then ok "passes the body from the file"; else bad "passes the body from the file"; fi

: > "$tmp/ghlog"
out=$(cd "$here" && GH_EXISTING=https://github.com/me/proj/pull/3 openpr "$tmp/proj/.worktrees/feature/thing" thing 2>&1); rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -Fq 'pull/3' && ! grep -q 'pr create' "$tmp/ghlog"; then ok "an open PR is reused"; else bad "an open PR is reused"; fi

for s in dev main 'a:b' 'a b' '-x' 'Up' ''; do
  : > "$tmp/pushlog"
  out=$(cd "$here" && openpr "$tmp/proj" "$s" 2>&1); rc=$?
  if [ "$rc" -ne 0 ] && [ ! -s "$tmp/pushlog" ]; then ok "slug '$s' is refused before pushing"; else bad "slug '$s' is refused before pushing"; fi
done
echo dirty > "$tmp/proj/.worktrees/feature/thing/h"
: > "$tmp/pushlog"
out=$(cd "$here" && openpr "$tmp/proj" thing 2>&1); rc=$?
if [ "$rc" -ne 0 ] && [ ! -s "$tmp/pushlog" ] && printf '%s' "$out" | grep -q 'uncommitted'; then ok "uncommitted files stop it"; else bad "uncommitted files stop it"; fi
rm -f "$tmp/proj/.worktrees/feature/thing/h"
git -C "$tmp/proj/.worktrees/feature/thing" checkout -q -b other
out=$(cd "$here" && openpr "$tmp/proj" thing 2>&1); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'not on feature/thing'; then ok "wrong branch stops it"; else bad "wrong branch stops it"; fi
git -C "$tmp/proj/.worktrees/feature/thing" checkout -q feature/thing
rm -f "$TMPDIR/backroom-pr-thing.md"
out=$(cd "$here" && openpr "$tmp/proj" thing 2>&1); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'backroom-pr-thing.md'; then ok "a missing PR file stops it"; else bad "a missing PR file stops it"; fi
```

- [ ] **Step 2: Run** `bash tests/test_backroom_claude.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: Replace the stub with:**

```bash
open_pr() { # open_pr <slug>: run by the owner, never by an agent
  local slug=$1 common repo wt pr_file title body url gh=${GH_BIN:-gh}
  [[ "$slug" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "invalid slug '$slug': use lowercase letters, digits and -"
  case "$slug" in dev|main) die "slug '$slug' is not a feature" ;; esac
  common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || die "run it from inside the project repo"
  repo=$(dirname "$common")
  wt="$repo/.worktrees/feature/$slug"
  [ -d "$wt" ] || die "no worktree $wt"
  [ "$(git -C "$wt" rev-parse --abbrev-ref HEAD)" = "feature/$slug" ] || die "$wt is not on feature/$slug"
  [ -z "$(git -C "$wt" status --porcelain)" ] || die "$wt has uncommitted files"
  pr_file="${TMPDIR:-/tmp}/backroom-pr-$slug.md"
  [ -s "$pr_file" ] || die "no PR text in $pr_file. Ask the PM to write it"
  title=$(head -n 1 "$pr_file")
  [ -n "$title" ] || die "the first line of $pr_file (the PR title) is empty"
  body=$(mktemp); tail -n +3 "$pr_file" > "$body"
  # The one push in a Claude Code session: the feature branch, by name, no force.
  git -C "$wt" push -u origin "feature/$slug" || { rm -f "$body"; die "git push failed"; }
  url=$(cd "$wt" && "$gh" pr list --head "feature/$slug" --base dev --state open --json url -q '.[0].url')
  if [ -z "$url" ]; then
    url=$(cd "$wt" && "$gh" pr create --base dev --head "feature/$slug" --title "$title" --body-file "$body") \
      || { rm -f "$body"; die "gh pr create failed"; }
  fi
  rm -f "$body"
  echo "$url"
}
```

  The `gh` stub logs `$*`, so the title check matches `--title Add the thing`. git 2.39 supports `--path-format=absolute`.

- [ ] **Step 4: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add bin/backroom-claude tests/test_backroom_claude.sh
git commit -m "feat: backroom-claude --open-pr pushes the feature branch and opens its PR"
```

---

### Task 8: `install.sh --target` and the targets file

**Files:**
- Modify: `install.sh` (option parsing, registry helpers, `MODE=one` and `MODE=all` loops)
- Modify: `tests/test_install.sh`

**Interfaces:**
- Produces: `TARGET` (the `--target` value, empty if not given); `tgt_get <name>` (prints the saved target or `hermes`); `tgt_set <name> <target>`; `has_hermes <target>` and `has_claude <target>` (true for `hermes|both` and `claude|both`). Task 9 uses them. In this task the `claude` part is not built: a project whose target includes `claude` gets only its Hermes part (for `both`) and a `did "claude target: not built yet"` line (for `claude`, which installs nothing else yet).

- [ ] **Step 1: Write the failing tests.** Append to `tests/test_install.sh`:

```bash
# claude-code-support: --target is checked, saved and kept
T="$tmp/h/backroom/targets"
out=$(raw_out -- --project "$tmp/repo-proj" --name backroom --target nope); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'invalid target nope'; then ok "an unknown target stops"; else bad "an unknown target stops"; fi
out=$(raw_out -- --target both); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq -- '--target goes with --project and --name'; then ok "--target alone stops"; else bad "--target alone stops"; fi
install
if [ "$(grep '^backroom ' "$T")" = "backroom hermes" ]; then ok "a project with no --target is saved as hermes"; else bad "a project with no --target is saved as hermes"; fi
raw_out -- --project "$tmp/repo-proj" --name backroom --target both >/dev/null
if [ "$(grep '^backroom ' "$T")" = "backroom both" ]; then ok "--target both is saved"; else bad "--target both is saved"; fi
if grep -Fxq 'TELEGRAM_BOT_TOKEN=fake-token' "$pm/.env"; then ok "both keeps the Hermes team"; else bad "both keeps the Hermes team"; fi
raw_out -- >/dev/null
if [ "$(grep '^backroom ' "$T")" = "backroom both" ]; then ok "install.sh with no flags keeps each target"; else bad "install.sh with no flags keeps each target"; fi
raw_out -- --project "$tmp/repo-proj" --name backroom >/dev/null
if [ "$(grep '^backroom ' "$T")" = "backroom both" ]; then ok "no --target keeps an installed project's target"; else bad "no --target keeps an installed project's target"; fi
raw_out -- --project "$tmp/repo-proj" --name backroom --target hermes >/dev/null
if [ "$(grep -c '^backroom ' "$T")" = 1 ] && [ "$(grep '^backroom ' "$T")" = "backroom hermes" ]; then ok "one line per project"; else bad "one line per project"; fi
```

- [ ] **Step 2: Run** `bash tests/test_install.sh`. Expected: these lines FAIL.

- [ ] **Step 3: install.sh.**
  - Parsing: add `TARGET=''` to the variables and a case arm:

```bash
    --target)
      [ $# -ge 2 ] || stop "--target needs a value" "Run install.sh --project <path> --name <name> --target hermes|claude|both"
      TARGET=$2; shift 2 ;;
```

    After `MODE` is set: `[ -z "$TARGET" ] || [ "$MODE" = one ] || stop "--target goes with --project and --name" "Run install.sh --project <path> --name <name> --target hermes|claude|both"`, and `case "$TARGET" in ''|hermes|claude|both) ;; *) stop "invalid target $TARGET" "Use --target hermes, claude or both" ;; esac`. Update the usage hints in `--project`/unknown-option stops to mention `[--target hermes|claude|both]`.
  - Next to the registry helpers:

```bash
# The targets: one line per project, "<name> <hermes|claude|both>". No line means hermes.
TARGETS="$H/backroom/targets"
tgt_get() { local t; t=$(sed -n "s/^$1 //p" "$TARGETS" 2>/dev/null | head -n 1); echo "${t:-hermes}"; }
tgt_set() { # tgt_set <name> <target>
  local tmp
  mkdir -p "$(dirname "$TARGETS")"; touch "$TARGETS"
  tmp=$(mktemp)
  grep -v "^$1 " "$TARGETS" > "$tmp" || true
  printf '%s %s\n' "$1" "$2" >> "$tmp"
  cat "$tmp" > "$TARGETS"; rm -f "$tmp"
}
has_hermes() { case "$1" in hermes|both) return 0 ;; esac; return 1; }
has_claude() { case "$1" in claude|both) return 0 ;; esac; return 1; }
```

  - In `MODE=one`: `P_TARGET=${TARGET:-$(tgt_get "$P_NAME")}` before `creds`; call `creds` only if `has_hermes "$P_TARGET"`.
  - In the install section: for `MODE=one`, run `install_project` only if `has_hermes "$P_TARGET"`; if `has_claude "$P_TARGET"` and not `has_hermes`, print `did "claude target: not built yet"` (Task 9 replaces this); then `tgt_set "$P_NAME" "$P_TARGET"` and, for a claude-only project, `reg_add "$P_NAME" "$P_PATH"`. In the `all` loop do the same per project with `t=$(tgt_get "$n")`, calling `creds` only for Hermes targets, and never calling `tgt_set` (the saved target is kept as is).

- [ ] **Step 4: Run** `bash tests/run.sh`. Expected: `ALL PASSED` (every older install test still passes: a project with no line is `hermes`).

- [ ] **Step 5: Commit**

```bash
git add install.sh tests/test_install.sh
git commit -m "feat: install.sh --target, kept per project in backroom/targets"
```

---

### Task 9: The `claude` target

**Files:**
- Modify: `install.sh`
- Modify: `tests/test_install.sh`

**Interfaces:**
- Consumes: `tgt_get`, `tgt_set`, `has_hermes`, `has_claude` (Task 8); `assemble_plugin` (Task 3); `bin/backroom-claude`, `claude-plugin/pm.md`, `claude/settings.json`.
- Produces: `install_claude_project <name> <abs repo>` and the shared step `install_claude_shared`; the claude-target installed layout plus `$H/backroom/claude/backroom-home`.

- [ ] **Step 1: Write the failing tests.** Append to `tests/test_install.sh`. They run in a fresh Hermes home with no `hermes` or `opencode` stub on the PATH, and a `claude` stub:

```bash
# claude-code-support: --target claude needs no Hermes
mkdir -p "$tmp/cstub"
cat > "$tmp/cstub/claude" <<'EOF'
#!/usr/bin/env bash
echo "claude $*" >> "$STUB_LOG"
[ "$1 $2" = "auth status" ] && printf '{"loggedIn": %s}\n' "${STUB_CLAUDE_LOGGED_IN:-true}"
exit 0
EOF
chmod +x "$tmp/cstub/claude"
mkproj "$tmp/repo-c" "git@github.com:me/repo-c.git"
claude_out() { # claude_out [VAR=value ...]: install repo-c as "cproj", claude target, no hermes or opencode
  env -u BACKROOM_DEVELOPER_MODEL -u BACKROOM_REVIEWER_MODEL -u TELEGRAM_BOT_TOKEN -u TELEGRAM_OWNER_ID \
    PATH="$tmp/cstub:/usr/bin:/bin" HOME="$tmp/chome" HERMES_HOME="$tmp/hc" SUPERPOWERS_DIR="$tmp/sp" \
    OPENCODE_INSTRUCTIONS="$tmp/instr-c.md" STUB_LOG="$tmp/clog" BACKROOM_REF=main "$@" \
    bash "$tmp/repo/install.sh" --project "$tmp/repo-c" --name cproj --target claude 2>&1
}
mkdir -p "$tmp/chome"
out=$(claude_out); rc=$?
c="$tmp/hc/backroom/claude"
if [ "$rc" -eq 0 ]; then ok "claude target installs with no Hermes, token or owner id"; else bad "claude target installs with no Hermes, token or owner id: $out"; fi
if [ ! -d "$tmp/hc/profiles" ]; then ok "claude target creates no Hermes profiles"; else bad "claude target creates no Hermes profiles"; fi
if [ ! -e "$tmp/instr-c.md" ]; then ok "claude target leaves opencode alone"; else bad "claude target leaves opencode alone"; fi
for f in settings.json pm.md superpowers-dir backroom-home plugin/.claude-plugin/plugin.json plugin/agents/backroom-developer.md plugin/agents/backroom-reviewer.md plugin/skills/drawio/SKILL.md plugin/skills/constraint-driven-development/SKILL.md; do
  if [ -s "$c/$f" ]; then ok "claude home has $f"; else bad "claude home has $f"; fi
done
if [ ! -e "$c/plugin/pm.md" ]; then ok "the plugin has no pm.md"; else bad "the plugin has no pm.md"; fi
if [ -x "$tmp/chome/.local/bin/backroom-claude" ] && cmp -s bin/backroom-claude "$tmp/chome/.local/bin/backroom-claude"; then ok "backroom-claude is on the PATH"; else bad "backroom-claude is on the PATH"; fi
if grep -Fxq "cproj $tmp/repo-c" "$tmp/hc/backroom/projects" && grep -Fxq 'cproj claude' "$tmp/hc/backroom/targets"; then ok "the project is registered as claude"; else bad "the project is registered as claude"; fi
if git -C "$tmp/repo-c" show-ref --verify --quiet refs/heads/dev; then ok "claude target creates dev"; else bad "claude target creates dev"; fi
if [ ! -e "$tmp/chome/.claude" ]; then ok "nothing is written to ~/.claude"; else bad "nothing is written to ~/.claude"; fi
out=$(claude_out STUB_CLAUDE_LOGGED_IN=false); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'claude auth login'; then ok "claude not logged in stops"; else bad "claude not logged in stops"; fi
rm "$tmp/cstub/claude"
out=$(claude_out HERMES_HOME="$tmp/hc2"); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'claude is not installed' && [ ! -e "$tmp/hc2/backroom/projects" ]; then ok "no claude stops before any change"; else bad "no claude stops before any change"; fi
```

  Also extend the Task 8 `both` test: after `--target both`, check `"$tmp/h/backroom/claude/pm.md"` exists and `"$tmp/home/.local/bin/backroom-claude"` is executable (copy the `claude` stub from Task 3 into `$tmp/stub` for that run, printing `{"loggedIn": true}` for `auth status`).

- [ ] **Step 2: Run** `bash tests/test_install.sh`. Expected: these lines FAIL.

- [ ] **Step 3: install.sh.**
  - Work out the targets before Phase 1: `NEED_HERMES` / `NEED_CLAUDE` are 1 if any project being installed (`P_TARGET` in `one`, every `tgt_get` in `all`) has that part.
  - Phase 1: install `hermes` and `opencode` with `get_program` only when `NEED_HERMES=1`.
  - When `NEED_CLAUDE=1`, before any change:

```bash
command -v "${CLAUDE_BIN:-claude}" >/dev/null 2>&1 \
  || stop "claude is not installed" "Install Claude Code (npm install -g @anthropic-ai/claude-code), then run install.sh again"
"${CLAUDE_BIN:-claude}" auth status 2>/dev/null | grep -Eq '"loggedIn":[[:space:]]*true' \
  || stop "claude is not logged in" "Run claude auth login, then run install.sh again"
```

  - The Hermes model check (`Phase 2`), `apply_limits`, and steps 7/9 to 9/9 run only when `NEED_HERMES=1`. The superpowers fork checks run for both targets; the `.opencode/plugins/superpowers.js` check only when `NEED_HERMES=1`, and when `NEED_CLAUDE=1` check `"$SUPERPOWERS/.claude-plugin/plugin.json"` exists (stop: `no .claude-plugin/plugin.json in $SUPERPOWERS`).
  - Add `bin/backroom-claude claude-plugin/pm.md claude-plugin/agents/backroom-developer.md claude-plugin/agents/backroom-reviewer.md` to the pre-change `cat-file -e` list.
  - Add:

```bash
# Installs or updates one project for Claude Code: the repo's dev branch and
# its registry and target lines. No profiles, board or bot.
install_claude_project() { # install_claude_project <name> <abs repo>
  local name=$1 repo=$2
  step "claude: project $name"
  if ! git -C "$repo" show-ref --verify --quiet refs/heads/dev; then
    if git -C "$repo" show-ref --verify --quiet refs/remotes/origin/dev; then git -C "$repo" branch dev origin/dev
    elif git -C "$repo" show-ref --verify --quiet refs/heads/main; then git -C "$repo" branch dev main
    else git -C "$repo" branch dev origin/main
    fi
  fi
  did "dev branch"
  reg_add "$name" "$repo"
}
# The files every Claude Code project shares, and the launcher.
install_claude_shared() {
  local c="$H/backroom/claude"
  step "claude: session files and launcher"
  mkdir -p "$c" "$HOME/.local/bin"
  from_ref claude/settings.json > "$c/settings.json"
  from_ref claude-plugin/pm.md > "$c/pm.md"
  printf '%s\n' "$SUPERPOWERS" > "$c/superpowers-dir"
  printf '%s\n' "$HOME_REPO" > "$c/backroom-home"
  assemble_plugin "$c/plugin"
  did "$c"
  from_ref bin/backroom-claude > "$HOME/.local/bin/backroom-claude"
  chmod +x "$HOME/.local/bin/backroom-claude"
  did "$HOME/.local/bin/backroom-claude"
}
```

    The claude-only path does not check out `dev` (the owner's checkout is left as it is); `install_project` already does for Hermes targets.
  - Replace Task 8's `did "claude target: not built yet"` with `install_claude_project`, call it for every project whose target has `claude` (also for `both`, after `install_project`), and call `install_claude_shared` once after the projects when `NEED_CLAUDE=1`.
  - Final message: list each project with its target, for example `  cproj  claude  <path>  start it with: backroom-claude <path>`; print the gateway restart note only when `NEED_HERMES=1`.

- [ ] **Step 4: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add install.sh tests/test_install.sh
git commit -m "feat: install.sh --target claude sets up Backroom for Claude Code"
```

---

### Task 10: Live checks per target and docs

**Files:**
- Modify: `tests/check_install.sh`, `tests/test_check_install.sh`
- Modify: `docs/setup.md`, `docs/usage.md`, `docs/architecture.md`, `README.md`, `INSTALL.md`, `CHANGELOG.md`
- Modify: `tests/test_docs.sh`

**Interfaces:**
- Consumes: the targets file and both installed layouts.

- [ ] **Step 1: Write the failing tests.**
  - `tests/test_check_install.sh`: add a project `cs` registered with `printf 'cs %s\n' "$tmp/cs" >> "$H/backroom/projects"` and `echo 'cs claude' >> "$H/backroom/targets"`, a repo on dev at `$tmp/cs`, and a filled `$H/backroom/claude/` (copy `claude/settings.json`, `claude-plugin/pm.md`, write `superpowers-dir`, `backroom-home`, `plugin/.claude-plugin/plugin.json`) and `$HOME/.local/bin/backroom-claude` (set `HOME="$tmp/home"` in `run_check`). Check the output has `ok   cs: claude pm.md matches` and has no `cs: pm has a Telegram token` line. Add a case where `pm.md` differs from the ref and check `FAIL cs: claude pm.md matches`. For the existing Hermes project add `bin/run-claude.sh` to its developer profile and check `ok   shop: claude runner matches`.
  - `tests/test_docs.sh`: add `mentions docs/setup.md '--target hermes|claude|both'`, `mentions docs/setup.md 'backroom/targets'`, `mentions docs/usage.md 'backroom-claude --open-pr'`, `mentions docs/usage.md 'claude-code/'`, `mentions docs/architecture.md 'run-claude.sh'`, `mentions README.md 'Claude Code'`, `mentions INSTALL.md '--target'`, `mentions CHANGELOG.md 'claude-code/'`.

- [ ] **Step 2: Run** `bash tests/run.sh`. Expected: these lines FAIL.

- [ ] **Step 3: `tests/check_install.sh`.** Read each project's target from `$H/backroom/targets` (no line = `hermes`; same rule as `tgt_get`). Run the existing per-project Hermes checks only for `hermes` and `both`, and add there: `check "$n: claude runner matches $REF" same_as_ref bin/run-claude.sh "$H/profiles/$dv/bin/run-claude.sh"`, and replace the `opencode lists the developer model` check with a case: for a `claude-code/` model `check "$n: claude is installed" command -v claude`, else the opencode check. For `claude` and `both` add: `check "$n: claude pm.md matches $REF" same_as_ref claude-plugin/pm.md "$H/backroom/claude/pm.md"`, `check "$n: claude settings match $REF" same_as_ref claude/settings.json "$H/backroom/claude/settings.json"`, `check "$n: backroom-claude matches $REF" same_as_ref bin/backroom-claude "$HOME/.local/bin/backroom-claude"`, and the dev branch checks. Run the shared default-profile and opencode checks only if some project has a Hermes part. Add `$H/backroom/targets` and `$H/backroom/claude` files to the `--rerun` snapshot.

- [ ] **Step 4: Docs.**
  - `docs/setup.md`: a "Hermes, Claude Code or both" section: `./install.sh --project <path> --name <name> --target hermes|claude|both`, what each target needs (`claude` needs Claude Code logged in, no Telegram), what it installs (the claude-target layout from this plan), and `backroom/targets`. Note that a project keeps its target on `./install.sh` with no flags. Add the Claude runner files to step 2's description.
  - `docs/usage.md`: a "Using a Claude Code developer in Hermes" note (`Developer: claude-code/opus` in the mode and model reply) and a "Backroom in a Claude Code session" section: `backroom-claude <repo>`, same flow in the session, the mode question waits for you, `backroom-claude --open-pr <slug>` after the final review, then `promote` and `merged` as before with no install.
  - `docs/architecture.md`: the two harnesses, `run-claude.sh`, `claude/settings.json`, the session roles, and that no agent pushes in a session. Link the spec's architecture diagram.
  - `README.md`: one paragraph saying Backroom runs on Hermes (Telegram) or in Claude Code, with links to setup and usage.
  - `INSTALL.md`: add `--target` to the agent install steps, defaulting to `hermes`.
  - `CHANGELOG.md` under `## [Unreleased]` → `### Added`: Claude Code as a developer harness (`claude-code/` models), Backroom in a Claude Code session (`backroom-claude`), and `install.sh --target hermes|claude|both`.

- [ ] **Step 5: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 6: Commit**

```bash
git add tests/check_install.sh tests/test_check_install.sh tests/test_docs.sh docs README.md INSTALL.md CHANGELOG.md
git commit -m "docs: Claude Code targets, live checks per target"
```

---

### Task 11: The claude target puts the checkout on `dev`

Added 2026-11-30 after the final review found that a `--target claude` install left the checkout on `main`, so the session PM's promotion (which needs the checkout on `dev`) could never start. Owner decision: `docs/superpowers/need-review/2026-11-30-claude-target-checkout-on-dev.md`. This replaces the "claude-only path does not check out `dev`" note in Task 9.

**Files:**
- Modify: `install.sh` (`install_claude_project`, and the pre-change checks of the claude target)
- Modify: `bin/backroom-claude` (`start_session`)
- Modify: `tests/test_install.sh`, `tests/test_backroom_claude.sh`
- Modify: `docs/setup.md` (the claude target section), `docs/usage.md` (the session section)

**Interfaces:**
- Consumes: `check_dev_ready <repo>` in `install.sh` (stops when the checkout is not on `dev` and `git status --porcelain` is not empty).
- Produces: nothing new for other tasks.

- [ ] **Step 1: Write the failing tests.**
  - In `tests/test_install.sh`, replace the check `claude target leaves the checkout on main` with:

```bash
if [ "$(git -C "$tmp/repo-c" rev-parse --abbrev-ref HEAD)" = dev ]; then ok "claude target puts the checkout on dev"; else bad "claude target puts the checkout on dev"; fi
```

    and append, after the claude-target tests:

```bash
# A claude-target project whose checkout is off dev with uncommitted work is refused before any change.
mkproj "$tmp/repo-c2" "git@github.com:me/repo-c2.git"
echo dirty >> "$tmp/repo-c2/f"
out=$(env -u BACKROOM_DEVELOPER_MODEL -u BACKROOM_REVIEWER_MODEL -u TELEGRAM_BOT_TOKEN -u TELEGRAM_OWNER_ID \
  PATH="$tmp/cstub:/usr/bin:/bin" HOME="$tmp/chome" HERMES_HOME="$tmp/hc3" SUPERPOWERS_DIR="$tmp/sp" \
  OPENCODE_INSTRUCTIONS="$tmp/instr-c.md" STUB_LOG="$tmp/clog" BACKROOM_REF=main \
  bash "$tmp/repo/install.sh" --project "$tmp/repo-c2" --name cproj2 --target claude 2>&1); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'has uncommitted changes and is not on dev' \
  && [ "$(git -C "$tmp/repo-c2" rev-parse --abbrev-ref HEAD)" = main ] && [ ! -e "$tmp/hc3/backroom/projects" ]; then
  ok "claude target refuses a dirty checkout off dev before any change"
else bad "claude target refuses a dirty checkout off dev before any change"; fi
```

    The `claude` stub must be on the PATH for this test: an earlier test removes `$tmp/cstub/claude`, so write it again with the same heredoc as Task 9 first.
  - In `tests/test_backroom_claude.sh`, before the not-a-repo test, add:

```bash
git -C "$tmp/proj" checkout -q main
rm -f "$tmp/args"
out=$(bash bin/backroom-claude "$tmp/proj" 2>&1); rc=$?
if [ "$rc" -ne 0 ] && [ ! -e "$tmp/args" ] && printf '%s' "$out" | grep -Fq 'git checkout dev'; then ok "a checkout off dev stops"; else bad "a checkout off dev stops"; fi
git -C "$tmp/proj" checkout -q dev
```

    and make the fixture repo start on `dev` (`git -C "$tmp/proj" checkout -q dev` right after `git -C "$tmp/proj" branch dev`) so the first launch test still starts claude. Check the `--open-pr` tests still pass with the checkout on `dev`.

- [ ] **Step 2: Run** `bash tests/test_install.sh; bash tests/test_backroom_claude.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: install.sh.**
  - In the claude target's checks before any change (where `check_project` runs for a claude-only project, in both `one` and `all` modes), call `check_dev_ready "$P_PATH"`. For `both`, `install_project` already calls it; do not call it twice in a way that changes output order of existing tests.
  - At the end of `install_claude_project`, before `reg_add`:

```bash
  [ "$(git -C "$repo" rev-parse --abbrev-ref HEAD)" = dev ] || quiet git -C "$repo" checkout dev
  did "repo checkout on dev"
```

    and change the `did "dev branch"` line to stay as it is. Never push.

- [ ] **Step 4: bin/backroom-claude.** In `start_session`, right after the `dev` branch check:

```bash
  [ "$(git -C "$repo" rev-parse --abbrev-ref HEAD)" = dev ] \
    || die "$repo is not on dev. Backroom keeps the checkout on dev; run git -C $repo checkout dev, then start again"
```

- [ ] **Step 5: Docs.** `docs/setup.md`: the claude target puts the repo's checkout on `dev`, and refuses if the checkout has uncommitted changes and is not on `dev`. `docs/usage.md`: `backroom-claude` starts only when the checkout is on `dev`.

- [ ] **Step 6: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 7: Commit**

```bash
git add install.sh bin/backroom-claude tests/test_install.sh tests/test_backroom_claude.sh docs/setup.md docs/usage.md
git commit -m "fix: claude target keeps the checkout on dev, as promotion needs"
```
