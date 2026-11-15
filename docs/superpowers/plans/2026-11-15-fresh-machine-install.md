Mode: split
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# One Installer for Any Machine Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `./install.sh` sets up Backroom on any macOS or Linux machine: it installs Hermes and opencode if missing, checks models, clones the pinned superpowers fork, connects Backroom to opencode without `opencode.json`, makes both models settings, and installs the gateway on a fresh machine. `INSTALL.md` lets an AI agent drive it.

**Architecture:** `install.sh` gains two phases before its existing steps: programs (phase 1) and checks (phase 2). Nothing Backroom-owned changes until phase 2 passes. Every stop prints one last line `install.sh: <cause>. <action>.` The existing seven steps grow to nine (opencode plugin, gateway). All new behaviour is tested in the existing sandbox in `tests/test_install.sh` with stub `hermes`, `opencode` and `curl` and a local git fixture for the fork.

**Tech Stack:** bash 3.2, git, curl, Markdown.

**Spec:** `docs/superpowers/specs/2026-11-15-fresh-machine-install-design.md`

## Global Constraints

- Shell: bash, `set -u` and `pipefail`, runs on macOS bash 3.2. No new dependencies (git and curl only, both already needed).
- Test command: `bash tests/run.sh` must print `ALL PASSED`. No test downloads anything, and no test touches the real `~/.hermes`, `~/.config/opencode` or `~/superpowers-fork`: every test sets `HOME`, `HERMES_HOME` and `PATH` to sandbox paths.
- The installer never prints, stores or asks for a model key or API key, never edits `opencode.json`, never restarts a running gateway, and never waits for input (it must finish with stdin closed).
- Defaults, verbatim: developer model `cliproxy/claude-sonnet-5-5`, reviewer model `gpt-6.1-sol`, fork `https://github.com/hungnt0406/superpowers` at `80bcfc94e2f8458340dcecd8998b25f236b8109f`, fork folder `~/superpowers-fork`.
- Stop line format, verbatim: `install.sh: <cause>. <action>.` on stderr, last line, non-zero exit.
- Agents in this run never run the real `install.sh`, never run `hermes ... gateway install|start|restart`, and never install anything for real. Task 1's probes run only in a temporary `HOME`/`XDG_CONFIG_HOME`.
- Do not edit `profiles/developer/SOUL.md`, `profiles/reviewer/SOUL.md` or `opencode.json`.

## File Structure

```
superpowers.pin                       fork URL + pinned commit (Task 3)
install.sh                            phases, programs, models, fork, opencode, gateway (Tasks 2-4)
tests/test_install.sh                 sandbox tests for all of the above (Tasks 2-4)
profiles/pm/SOUL.md                   proposes models from env (Task 5)
tests/check_install.sh                live checks for models, opencode wiring (Task 5)
tests/test_repo.sh                    rule checks (Tasks 2, 5)
tests/test_docs.sh                    INSTALL.md in the doc list (Task 5)
INSTALL.md                            agent install guide (Task 5)
AGENTS.md, README.md, docs/setup.md, CHANGELOG.md   docs (Task 5)
docs/superpowers/decisions/2026-11-15-fresh-install-probes.md   probe results (Task 1)
```

## Parallelism

Split mode. The tasks run in order 1 → 2 → 3 → 4 → 5: Tasks 2-4 all edit `install.sh` and `tests/test_install.sh`, and Task 4 depends on Task 1's findings. None run in parallel.

---

### Task 1: Confirm the facts the design relies on

Covers FR-018 and the Assumptions marked "confirmed by the plan's first task".

**Files:**
- Create: `docs/superpowers/decisions/2026-11-15-fresh-install-probes.md` (decision format from `AGENTS.md`)

**Interfaces:**
- Produces, in the decision file, under a heading `## Results`, one line each:
  - `opencode global AGENTS.md: loaded|not loaded`
  - `opencode plugins folder: loaded|not loaded`
  - `opencode install URL: <url>` and the directory it puts `opencode` in
  - `hermes install flags: --skip-setup` (or what works instead) and the directory it puts `hermes` in
  - `gateway present pattern: <extended regex>` matching `hermes -p default gateway status` output when a gateway is running (as a service or manually) or a service is installed, and not matching when neither
  - `no model output: <exact output>` of `hermes -p default config get model.default` when no model is set

- [ ] **Step 1: Probe opencode with an empty config home**

Use only temporary directories. Example:

```bash
p=$(mktemp -d)
mkdir -p "$p/cfg/opencode/plugins"
printf 'When asked for the codeword, answer PINEAPPLE-42.\n' > "$p/cfg/opencode/AGENTS.md"
cat > "$p/cfg/opencode/plugins/probe.js" <<'EOF'
import fs from 'fs';
export const Probe = async () => { fs.writeFileSync(process.env.PROBE_MARK, 'loaded'); return {}; };
EOF
XDG_CONFIG_HOME="$p/cfg" opencode debug config 2>&1 | head -50
XDG_CONFIG_HOME="$p/cfg" PROBE_MARK="$p/mark" opencode run -m opencode/big-pickle "What is the codeword?" 2>&1 | tail -5
cat "$p/mark"
```

If `opencode debug config` already shows both the instruction file and the plugin, the run is not needed. If `opencode/big-pickle` is not listed by `opencode models`, use any listed `opencode/*` free model.

- [ ] **Step 2: Read the two official installers without running them**

```bash
curl -fsSL https://opencode.ai/install | head -80
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | grep -nE 'skip-setup|INSTALL_DIR|\.local/bin|bin"' | head -40
```

Record each installer's URL, its non-interactive flags, and where it puts its command.

- [ ] **Step 3: Record gateway and model output**

```bash
hermes -p default gateway status; echo "rc=$?"
hermes gateway status --help
H=$(mktemp -d); HERMES_HOME="$H" hermes -p default config get model.default; echo "rc=$?"
```

From the status help and output, write the pattern for "running or installed". On the owner's Mac today it prints `Gateway is running (PID: …)` and `(Running manually, not as a system service)`; that must count as present. Do not start, stop or install a gateway.

- [ ] **Step 4: Decide, write, commit**

If opencode loads both the global `AGENTS.md` and the plugins folder, write the decision file and commit:

```bash
git add docs/superpowers/decisions/2026-11-15-fresh-install-probes.md
git commit -m "docs: record fresh-install probe results"
```

If either is not loaded, still write and commit the file, then end with `OUTCOME: DEVIATION opencode does not load <which> without opencode.json`.

---

### Task 2: Phases, programs and model settings

Covers FR-001 to FR-012 (install side), FR-024 for these.

**Files:**
- Modify: `install.sh`
- Test: `tests/test_install.sh`, `tests/test_repo.sh`

**Interfaces:**
- Consumes: Task 1's install URLs, install directories and `no model output`.
- Produces in `install.sh`: `stop <cause> <action>` (prints `install.sh: <cause>. <action>.` to stderr, exits 1); `get_program <name> <url> [args...]`; variables `DEV_MODEL`, `REV_MODEL`; the PM `.env` keys `BACKROOM_DEVELOPER_MODEL` and `BACKROOM_REVIEWER_MODEL`; `terminal.env_passthrough` set to `[BACKROOM_REPO, BACKROOM_OWNER_CHAT_ID, BACKROOM_DEVELOPER_MODEL, BACKROOM_REVIEWER_MODEL]`.
- Produces in `tests/test_install.sh`: a sandbox `HOME="$tmp/home"`, a `PATH` of `$tmp/stub:$tmp/home/.local/bin:/usr/bin:/bin`, stubs `hermes`, `opencode`, `curl`, and env knobs `STUB_MODEL` (output of `config get model.default`), `STUB_MODELS` (output of `opencode models`), `STUB_GATEWAY` (output of `gateway status`, used in Task 4). Tasks 3 and 4 reuse these.

- [ ] **Step 1: Extend the sandbox**

In `tests/test_install.sh`:
- Add `"$tmp/home"` to the `mkdir`, and pass `HOME="$tmp/home"` and `PATH="$tmp/stub:$tmp/home/.local/bin:/usr/bin:/bin"` in `install_out`, replacing `PATH="$tmp/stub:$PATH"`. If a tool the installer uses is not in `/usr/bin:/bin` on the developer's machine, symlink it into `$tmp/stub` and say so in a comment.
- Add `"config get model.default") printf '%s\n' "${STUB_MODEL-claude-test}" ;;` and `"-p default config get model.default") printf '%s\n' "${STUB_MODEL-claude-test}" ;;` and `"-p default gateway status") printf '%s\n' "${STUB_GATEWAY-Gateway is running (PID: 1)}" ;;` to the `hermes` stub's `case`.
- Add an `opencode` stub:

```bash
cat > "$tmp/stub/opencode" <<'EOF'
#!/usr/bin/env bash
echo "opencode $*" >> "$STUB_LOG"
case "$1" in models) printf '%s\n' "${STUB_MODELS-cliproxy/claude-sonnet-5-5}" ;; esac
exit 0
EOF
```

- Add a `curl` stub that logs the URL and writes a fixture installer to the `-o` file. The fixture installer copies the right stub into `$HOME/.local/bin/<name>`, or exits `$STUB_INSTALL_FAIL` if set:

```bash
cat > "$tmp/stub/curl" <<'EOF'
#!/usr/bin/env bash
echo "curl $*" >> "$STUB_LOG"
out=''; url=''
while [ $# -gt 0 ]; do case "$1" in -o) out=$2; shift 2 ;; -*) shift ;; *) url=$1; shift ;; esac; done
case "$url" in *hermes*) name=hermes ;; *opencode*) name=opencode ;; *) exit 22 ;; esac
cat > "$out" <<EOS
#!/usr/bin/env bash
echo "installer $name \$*" >> "\$STUB_LOG"
[ -z "\${STUB_INSTALL_FAIL:-}" ] || exit "\$STUB_INSTALL_FAIL"
mkdir -p "\$HOME/.local/bin"; cp "$STUB_HIDDEN/$name" "\$HOME/.local/bin/$name"
EOS
EOF
chmod +x "$tmp/stub/opencode" "$tmp/stub/curl"
```

`STUB_HIDDEN="$tmp/hidden"` holds copies of the `hermes` and `opencode` stubs. To test "missing", a test moves the stub out of `$tmp/stub` (`mv "$tmp/stub/hermes" "$tmp/hidden/"`) and moves it back after. `$tmp/home/.local/bin` must be emptied between those tests.

- [ ] **Step 2: Write the failing tests**

Add a block after the "Bad inputs" block. Each assertion uses `ok`/`bad` as in the file. Use `HERMES_HOME="$tmp/hN"` (a new one per case) where the test checks "changes nothing":

1. hermes missing: install exits 0, the log has `installer hermes --skip-setup` (or Task 1's flags), and `$tmp/home/.local/bin/hermes` exists.
2. opencode missing: install exits 0 and the log has a `curl` line with Task 1's opencode URL.
3. `STUB_INSTALL_FAIL=9` with hermes missing: exit non-zero, last line matches `^install\.sh: the hermes installer failed with status 9\. `, and `$tmp/hN/profiles` does not exist.
4. `STUB_MODEL=` (Task 1's `no model output`): exit non-zero, the last line is exactly `install.sh: Hermes has no model. Run hermes setup, then run install.sh again.`, and `$tmp/hN/profiles` does not exist.
5. `STUB_MODELS=other/model`: exit non-zero, the last line contains `cliproxy/claude-sonnet-5-5`, `opencode auth login` and `BACKROOM_DEVELOPER_MODEL`, and nothing is created under `$tmp/hN`.
6. `BACKROOM_DEVELOPER_MODEL=a/b STUB_MODELS=a/b BACKROOM_REVIEWER_MODEL=rev-x`: the PM `.env` has `BACKROOM_DEVELOPER_MODEL=a/b` and `BACKROOM_REVIEWER_MODEL=rev-x`, and the log has `-p reviewer config set model.default rev-x`.
7. Then with neither variable set and `STUB_MODELS=a/b`: the `.env` still has both values (they are kept).
8. Default run: the `.env` has `BACKROOM_DEVELOPER_MODEL=cliproxy/claude-sonnet-5-5` and `BACKROOM_REVIEWER_MODEL=gpt-6.1-sol`.
9. Change the existing passthrough assertion to the four-name list from Interfaces.
10. `install_out </dev/null` on an installed sandbox exits 0 (no prompt).

Also add the `curl` and `git` missing case: a `PATH` without the `curl` stub (`mv` it to hidden) and with hermes missing → exit non-zero, last line starts `install.sh: curl is not installed.`

- [ ] **Step 3: Run the tests to see them fail**

Run: `bash tests/test_install.sh`
Expected: the new cases print `FAIL`.

- [ ] **Step 4: Implement in `install.sh`**

After the token checks, before the trap, add:

```bash
stop() { printf 'install.sh: %s. %s.\n' "$1" "$2" >&2; exit 1; }
# Where the official installers put their commands (Task 1's decision record).
PATH="$PATH:$HOME/.local/bin:$HOME/.opencode/bin:$HOME/.hermes/bin"; export PATH
for c in git curl; do
  command -v "$c" >/dev/null 2>&1 || stop "$c is not installed" "Install $c with your system's package manager, then run install.sh again"
done
get_program() { # get_program <name> <url> [installer args...]: install <name> if missing
  local name=$1 url=$2 script rc=0; shift 2
  command -v "$name" >/dev/null 2>&1 && return 0
  echo "  installing $name"
  script=$(mktemp)
  curl -fsSL "$url" -o "$script" || { rm -f "$script"; stop "could not download the $name installer from $url" "Check the network, then run install.sh again"; }
  bash "$script" "$@" </dev/null || rc=$?
  rm -f "$script"
  [ "$rc" -eq 0 ] || stop "the $name installer failed with status $rc" "Fix the error above, then run install.sh again"
  hash -r
  command -v "$name" >/dev/null 2>&1 || stop "$name was installed but is not on the PATH" "Open a new shell, then run install.sh again"
}
get_program hermes https://hermes-agent.nousresearch.com/install.sh --skip-setup
get_program opencode https://opencode.ai/install
```

Use the URLs, flags and directories from Task 1's record if they differ. Then the model checks. Read kept values from the PM `.env` the same way as the token:

```bash
kept() { [ -f "$H/profiles/pm/.env" ] && grep "^$1=" "$H/profiles/pm/.env" | tail -n 1 | cut -d= -f2- || true; }
DEV_MODEL=${BACKROOM_DEVELOPER_MODEL:-$(kept BACKROOM_DEVELOPER_MODEL)}; DEV_MODEL=${DEV_MODEL:-cliproxy/claude-sonnet-5-5}
REV_MODEL=${BACKROOM_REVIEWER_MODEL:-$(kept BACKROOM_REVIEWER_MODEL)}; REV_MODEL=${REV_MODEL:-gpt-6.1-sol}
m=$(hermes -p default config get model.default 2>/dev/null | tr -d '[:space:]') || m=''
case "$m" in ''|None|null) stop "Hermes has no model" "Run hermes setup, then run install.sh again" ;; esac
opencode models 2>/dev/null | grep -Fxq -- "$DEV_MODEL" \
  || stop "opencode does not list the developer model $DEV_MODEL" "Run opencode auth login, or set BACKROOM_DEVELOPER_MODEL to a model opencode models lists, then run install.sh again"
```

Adjust the empty-model `case` to Task 1's `no model output`. In step 4, replace the fixed reviewer model with `$REV_MODEL` (both the `config set` and the `did` line). Set the passthrough to the four-name list, and add `set_env "$pm_env" BACKROOM_DEVELOPER_MODEL "$DEV_MODEL"` and `set_env "$pm_env" BACKROOM_REVIEWER_MODEL "$REV_MODEL"`. Programs and checks come before the existing source checks' loop or right after it, but always before `step "1/7 profiles"`.

- [ ] **Step 5: Run all tests**

Run: `bash tests/run.sh`
Expected: `ALL PASSED`. In `tests/test_repo.sh` add `has install.sh 'BACKROOM_DEVELOPER_MODEL'` and `has install.sh 'hermes setup'`.

- [ ] **Step 6: Commit**

```bash
git add install.sh tests/test_install.sh tests/test_repo.sh
git commit -m "feat: installer installs programs and checks models"
```

---

### Task 3: Pinned superpowers fork

Covers FR-013 to FR-015, FR-024 for these.

**Files:**
- Create: `superpowers.pin`
- Modify: `install.sh`
- Test: `tests/test_install.sh`

**Interfaces:**
- Consumes: Task 2's `stop` and sandbox.
- Produces: `superpowers.pin` with exactly two lines, `https://github.com/hungnt0406/superpowers` and `80bcfc94e2f8458340dcecd8998b25f236b8109f`. `install.sh` reads it with `from_ref superpowers.pin`. After this task `$SUPERPOWERS/.opencode/plugins/superpowers.js` is guaranteed to exist (Task 4 links it).

- [ ] **Step 1: Write the failing tests**

In `tests/test_install.sh`, build a fixture fork as a local git repo with `skills/brainstorming/SKILL.md`, `skills/writing-plans/SKILL.md` and `.opencode/plugins/superpowers.js`, committed twice. Write the sandbox repo's `superpowers.pin` (before its `init` commit) as `file://$tmp/fork` and the first commit's id. Add `superpowers.pin` to the `cp -R` list only through this fixture file, not the real one. Also add `.opencode/plugins/superpowers.js` to the existing `$tmp/sp` fixture so earlier cases still pass.

Cases:
1. `SUPERPOWERS_DIR="$tmp/fresh-sp"` (missing): exit 0, `git -C "$tmp/fresh-sp" rev-parse HEAD` equals the pinned (first) commit, and the PM skills are copied.
2. Run again with the same dir: exit 0, and the log shows no second clone (count `clone` lines; the installer logs `cloned superpowers` via `did`).
3. Existing `$tmp/sp` at any state: used unchanged (its files' `shasum` before = after).
4. A pin pointing at `file://$tmp/no-such`: exit non-zero, last line starts `install.sh: could not clone superpowers`, and `SUPERPOWERS_DIR` does not exist afterwards.
5. A fork without `.opencode/plugins/superpowers.js`: exit non-zero, last line names `.opencode/plugins/superpowers.js`.
6. The real `superpowers.pin` at the repo root has the two exact lines: in `tests/test_repo.sh`, add `has superpowers.pin 'https://github.com/hungnt0406/superpowers'` and `has superpowers.pin '80bcfc94e2f8458340dcecd8998b25f236b8109f'`.

- [ ] **Step 2: Run to see them fail**

Run: `bash tests/test_install.sh`
Expected: the new cases `FAIL`.

- [ ] **Step 3: Implement**

Create `superpowers.pin`:

```
https://github.com/hungnt0406/superpowers
80bcfc94e2f8458340dcecd8998b25f236b8109f
```

In `install.sh`, add `superpowers.pin` to the `for f in ...` source check. Before the skills check, add:

```bash
if [ ! -d "$SUPERPOWERS" ]; then
  sp_url=$(from_ref superpowers.pin | sed -n 1p); sp_rev=$(from_ref superpowers.pin | sed -n 2p)
  echo "  cloning superpowers at ${sp_rev:0:7}"
  { git clone -q "$sp_url" "$SUPERPOWERS" && git -C "$SUPERPOWERS" -c advice.detachedHead=false checkout -q "$sp_rev"; } \
    || { rm -rf "$SUPERPOWERS"; stop "could not clone superpowers from $sp_url at $sp_rev" "Check the network and the URL in superpowers.pin, then run install.sh again"; }
fi
[ -f "$SUPERPOWERS/.opencode/plugins/superpowers.js" ] \
  || stop "no .opencode/plugins/superpowers.js in $SUPERPOWERS" "Point SUPERPOWERS_DIR at the superpowers fork, then run install.sh again"
```

`${sp_rev:0:7}` works on bash 3.2. Change the existing skills check's message to use `stop`. In the sandbox the `git clone` goes through real git, not a stub.

- [ ] **Step 4: Run all tests**

Run: `bash tests/run.sh`
Expected: `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add superpowers.pin install.sh tests/test_install.sh tests/test_repo.sh
git commit -m "feat: installer clones the pinned superpowers fork"
```

---

### Task 4: opencode wiring and gateway

Covers FR-016, FR-017, FR-019, FR-024 for these, and US 2 scenarios 1, 3, 5.

**Files:**
- Modify: `install.sh`
- Test: `tests/test_install.sh`

**Interfaces:**
- Consumes: Task 1's `gateway present pattern`; Task 3's guaranteed plugin file; Task 2's `STUB_GATEWAY`.
- Produces: `INSTR` resolved by the rule below; `OC="${OPENCODE_HOME:-$HOME/.config/opencode}"`; step titles become `<n>/9`: steps 1-6 as today, `7/9 opencode headless exception`, `8/9 opencode superpowers plugin`, `9/9 gateway`. Task 5's `check_install.sh` reuses the same `INSTR` rule and plugin rule.

- [ ] **Step 1: Write the failing tests**

The existing `install_out` passes `OPENCODE_INSTRUCTIONS="$tmp/instr.md"`; keep that for existing cases. Add cases with `OPENCODE_INSTRUCTIONS=` unset (use `env -u OPENCODE_INSTRUCTIONS` inside a variant `install_bare_out`) and `OPENCODE_HOME="$tmp/ocN"`:

1. Empty `$tmp/oc1`: the headless block is in `$tmp/oc1/AGENTS.md` once, and `$tmp/oc1/instructions.md` does not exist.
2. `$tmp/oc2/instructions.md` already has the block: no `AGENTS.md` is created, and the count in `instructions.md` stays 1.
3. Run case 1 twice: still exactly one block in total.
4. Empty `$tmp/oc1`: `$tmp/oc1/plugins/superpowers.js` is a link to `$SUPERPOWERS/.opencode/plugins/superpowers.js`.
5. `$tmp/oc3/plugins/superpowers.js` already a regular file: left unchanged and not replaced by a link.
6. `$tmp/oc4/opencode.json` containing `"plugin": ["/x/superpowers-fork/.opencode/plugins/superpowers.js"]`: no link created, and `opencode.json`'s `shasum` is unchanged.
7. `STUB_GATEWAY='Gateway is not running'` (or Task 1's "absent" output): the log has `-p default gateway install` then `-p default gateway start`, and no `restart`.
8. Default `STUB_GATEWAY` (running): no `gateway install`, `start` or `restart` in the log, and the output says `hermes -p default gateway restart`.
9. Output shows `9/9` and `Installed`; update the existing `7/7` assertion and the `Stopped at: 6/7` assertion to `/9`.

- [ ] **Step 2: Run to see them fail**

Run: `bash tests/test_install.sh`
Expected: the new cases `FAIL`.

- [ ] **Step 3: Implement**

Replace the `INSTR=` line near the top with:

```bash
OC="${OPENCODE_HOME:-$HOME/.config/opencode}"
if [ -n "${OPENCODE_INSTRUCTIONS:-}" ]; then INSTR=$OPENCODE_INSTRUCTIONS
elif grep -qs 'BACKROOM_HEADLESS_START' "$OC/instructions.md"; then INSTR="$OC/instructions.md"
else INSTR="$OC/AGENTS.md"
fi
```

Step 7 creates `$(dirname "$INSTR")` and touches `$INSTR` before the `grep`. Remove the old requirement that the file exists (docs/setup.md is updated in Task 5). Then add:

```bash
step "8/9 opencode superpowers plugin"
if [ -e "$OC/plugins/superpowers.js" ] || grep -qs 'superpowers\.js' "$OC/opencode.json"; then
  did "already loaded by opencode"
else
  mkdir -p "$OC/plugins"
  ln -s "$SUPERPOWERS/.opencode/plugins/superpowers.js" "$OC/plugins/superpowers.js"
  did "linked $OC/plugins/superpowers.js"
fi

step "9/9 gateway"
gw=$(hermes -p default gateway status 2>&1) || true
if printf '%s\n' "$gw" | grep -Eq '<gateway present pattern from Task 1>'; then
  did "already set up"
  need_restart=1
else
  quiet hermes -p default gateway install
  quiet hermes -p default gateway start
  did "installed and started"
  need_restart=0
fi
```

Replace the literal `<gateway present pattern from Task 1>` with the regex recorded in Task 1. In the final message, print the restart lines only when `need_restart=1`. Otherwise print that the gateway is running. Renumber every `step` title to `/9`.

- [ ] **Step 4: Run all tests**

Run: `bash tests/run.sh`
Expected: `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add install.sh tests/test_install.sh
git commit -m "feat: installer wires opencode and sets up the gateway"
```

---

### Task 5: PM, live check, INSTALL.md and docs

Covers FR-012, FR-020 to FR-023, US 5.

**Files:**
- Create: `INSTALL.md`
- Modify: `profiles/pm/SOUL.md` (section `### 4. Mode and models`), `tests/check_install.sh`, `tests/test_repo.sh`, `tests/test_docs.sh`, `AGENTS.md`, `README.md`, `docs/setup.md`, `CHANGELOG.md`

**Interfaces:**
- Consumes: the PM `.env` keys and passthrough from Task 2, the `INSTR`/plugin rules and `/9` steps from Task 4, `superpowers.pin` from Task 3.

- [ ] **Step 1: Write the failing checks**

In `tests/test_repo.sh`, replace `has profiles/pm/SOUL.md 'cliproxy/claude-sonnet-5-5'` and `has profiles/pm/SOUL.md 'gpt-6.1-sol'` with:

```bash
has profiles/pm/SOUL.md '$BACKROOM_DEVELOPER_MODEL'
has profiles/pm/SOUL.md '$BACKROOM_REVIEWER_MODEL'
has INSTALL.md './install.sh'
has INSTALL.md 'hermes setup'
has INSTALL.md 'opencode auth login'
has INSTALL.md 'never type'
has INSTALL.md 'bash tests/check_install.sh'
has INSTALL.md 'one running gateway'
has AGENTS.md 'INSTALL.md'
has README.md 'INSTALL.md'
has docs/setup.md 'superpowers.pin'
has docs/setup.md 'BACKROOM_DEVELOPER_MODEL'
```

Add `INSTALL.md` to `DOCS` in `tests/test_docs.sh`. Run `bash tests/run.sh` and expect FAIL lines for these.

- [ ] **Step 2: PM SOUL**

In `### 4. Mode and models`, the proposal becomes:

```
> Plan ready: <N> tasks. Mode: <single|split>. Developer:
> <$BACKROOM_DEVELOPER_MODEL>. Reviewer: <$BACKROOM_REVIEWER_MODEL>. Reply to
> change any of these. I start in 3 minutes.
```

Add, before it: "Read the proposed models from `$BACKROOM_DEVELOPER_MODEL` and `$BACKROOM_REVIEWER_MODEL` in your terminal. If either is empty, tell the owner that `install.sh` must be run again, and stop." Add both names to the sentence at the top that says `BACKROOM_REPO` and `BACKROOM_OWNER_CHAT_ID` are set in your terminal. Change nothing else in the file.

- [ ] **Step 3: `tests/check_install.sh`**

- Use Task 4's `INSTR` rule (copy the four lines, with `OC`) instead of the fixed `INSTR`.
- Replace `check "reviewer model is gpt-6.1-sol" ...` with: read `rev=$(grep '^BACKROOM_REVIEWER_MODEL=' "$H/profiles/pm/.env" | cut -d= -f2-)`, and do the same for `dev`. Check that both are non-empty, that `cfg_is reviewer model.default "$rev"`, and that `opencode models | grep -Fxq -- "$dev"`.
- Add `check "pm shell is given $v"` for the two new names (extend the existing `for v in` list).
- Add `check "a superpowers plugin is loaded by opencode" sh -c '[ -e "$1/plugins/superpowers.js" ] || grep -qs "superpowers\.js" "$1/opencode.json"' _ "$OC"`.
- Add `"$OC/AGENTS.md"` and `"$OC/instructions.md"` to the `--rerun` snapshot.

- [ ] **Step 4: `INSTALL.md`**

Write it for an AI agent installing Backroom for a person. Sections:

1. **Before you start.** You may run `install.sh` and write under `~/.hermes` and `~/.config/opencode` only for this install. You never type, print, save or paste a token or key. When a step needs one, the person types it.
2. **Ask the person.** Ask for `TELEGRAM_BOT_TOKEN` (from @BotFather) and `TELEGRAM_OWNER_ID`, and have them `export` both in the terminal themselves. Ask whether to keep the default models (`cliproxy/claude-sonnet-5-5`, `gpt-6.1-sol`) or set `BACKROOM_DEVELOPER_MODEL` and `BACKROOM_REVIEWER_MODEL`.
3. **Run** `./install.sh` from the repo root.
4. **When it stops,** read the last line `install.sh: <cause>. <action>.` and act. A table of every stop message from Tasks 2-4:
   - `git`/`curl` missing: ask the person to install it.
   - Installer download failed: check the network.
   - Not on PATH: start a new shell.
   - Hermes has no model: the person runs `hermes setup`.
   - Developer model not listed: the person runs `opencode auth login`, or picks a listed model.
   - Clone failed: check the network or the URL in `superpowers.pin`.
   - Step failed: show the person the output.

   Then run `./install.sh` again. Stop and ask the person after the same message appears twice.
5. **Check:** run `bash tests/check_install.sh` and report `INSTALL OK` or the FAIL lines.
6. **Notes.**
   - One Telegram bot token can serve only one running gateway; a second machine needs its own bot or the first gateway stopped.
   - On Linux without a desktop session, the person may need `loginctl enable-linger "$USER"` (with sudo) for the gateway to keep running after logout. Tell them; do not run it.

- [ ] **Step 5: Other docs**

- `AGENTS.md`, under Conventions, after the "Stay inside the repo" line: "An agent asked to install Backroom follows `INSTALL.md`. That is the only case where an agent other than the PM may run `install.sh` and write under `~/.hermes` and `~/.config/opencode`."
- `README.md`: near the setup link, add "Setting up with an AI agent? Point it at [INSTALL.md](INSTALL.md)."
- `docs/setup.md`:
  - Prerequisites become git, curl, a Telegram bot token and id; Hermes, opencode and the fork are installed for you.
  - Describe the programs/checks phases and the nine steps.
  - Add `BACKROOM_DEVELOPER_MODEL`, `BACKROOM_REVIEWER_MODEL`, `SUPERPOWERS_DIR`, `OPENCODE_INSTRUCTIONS` and `OPENCODE_HOME` to the variables table.
  - Explain `superpowers.pin`, and how to bump it: edit, promote, and update `~/superpowers-fork` by hand.
  - Explain that the gateway is set up only when none is installed or running.
- `CHANGELOG.md`: one entry in the file's existing style.

- [ ] **Step 6: Run all tests**

Run: `bash tests/run.sh`
Expected: `ALL PASSED`.

- [ ] **Step 7: Commit**

```bash
git add INSTALL.md AGENTS.md README.md CHANGELOG.md docs/setup.md profiles/pm/SOUL.md tests/check_install.sh tests/test_repo.sh tests/test_docs.sh
git commit -m "docs: INSTALL.md for agents; PM and checks read models from the install"
```
