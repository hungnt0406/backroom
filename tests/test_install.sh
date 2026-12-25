#!/usr/bin/env bash
# Behaviour tests for install.sh, in a sandbox: a temporary repo, a temporary
# Hermes home and a stub `hermes`. The real install is never touched.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }

mkdir "$tmp/repo" "$tmp/stub" "$tmp/h" "$tmp/home" "$tmp/hidden"
cp -R install.sh profiles bin opencode claude claude-plugin "$tmp/repo/"
# A local fork stands in for the real one: two commits, so a test can tell the
# pinned (first) commit from the tip. The real superpowers.pin is checked in
# test_repo.sh; the sandbox repo gets a pin that points at the fixture.
git_as() { git -c user.name=test -c user.email=test@example.invalid "$@"; }
mkfork() { # mkfork <dir> <with-plugin: yes|no>
  local s
  git init -q -b main "$1"
  for s in brainstorming writing-plans; do
    mkdir -p "$1/skills/$s"; echo "# $s" > "$1/skills/$s/SKILL.md"
  done
  if [ "$2" = yes ]; then
    mkdir -p "$1/.opencode/plugins"; echo "// plugin" > "$1/.opencode/plugins/superpowers.js"
  fi
  git -C "$1" add -A; git_as -C "$1" commit -qm first
  echo tip > "$1/tip.txt"; git -C "$1" add -A; git_as -C "$1" commit -qm second
}
mkproj() { # mkproj <dir> <origin url>: a project repo on main with a GitHub-style origin
  git init -q -b main "$1"; echo x > "$1/f"; git -C "$1" add -A; git_as -C "$1" commit -qm init
  git -C "$1" remote add origin "$2"
}
mkproj "$tmp/repo-proj" "git@github.com:me/repo-proj.git"
mkfork "$tmp/fork" yes
mkfork "$tmp/fork-noplugin" no
fork_first=$(git -C "$tmp/fork" rev-list --max-parents=0 HEAD)
printf 'file://%s\n%s\n' "$tmp/fork" "$fork_first" > "$tmp/repo/superpowers.pin"
git -C "$tmp/repo" init -q -b main
git -C "$tmp/repo" add -A
git_as -C "$tmp/repo" commit -qm init
# Refs with other pins, for BACKROOM_REF: a fork that cannot be cloned, and one
# with no plugin file.
pin_ref() { # pin_ref <ref> <url> <commit>
  git -C "$tmp/repo" checkout -q -b "$1" main
  printf '%s\n%s\n' "$2" "$3" > "$tmp/repo/superpowers.pin"
  git -C "$tmp/repo" add -A; git_as -C "$tmp/repo" commit -qm "$1"
  git -C "$tmp/repo" checkout -q main
}
pin_ref badpin "file://$tmp/no-such" "$fork_first"
pin_ref noplugin "file://$tmp/fork-noplugin" "$(git -C "$tmp/fork-noplugin" rev-list --max-parents=0 HEAD)"
for s in brainstorming writing-plans; do
  mkdir -p "$tmp/sp/skills/$s"
  echo "# $s" > "$tmp/sp/skills/$s/SKILL.md"
done
mkdir -p "$tmp/sp/.opencode/plugins"; echo "// plugin" > "$tmp/sp/.opencode/plugins/superpowers.js"
# The Claude Code plugin manifest, which only the claude target needs.
mkdir -p "$tmp/sp/.claude-plugin"; echo '{}' > "$tmp/sp/.claude-plugin/plugin.json"
# A fork folder with skills and the opencode plugin, but no Claude Code manifest.
cp -R "$tmp/sp" "$tmp/sp-noclaude"; rm -rf "$tmp/sp-noclaude/.claude-plugin"
# A fork folder that has the plugin but no skills.
mkdir -p "$tmp/sp-noskills/.opencode/plugins"; echo "// plugin" > "$tmp/sp-noskills/.opencode/plugins/superpowers.js"
echo "existing instructions" > "$tmp/instr.md"

cat > "$tmp/stub/hermes" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "$STUB_LOG"
case "$*" in
  "profile create "*) mkdir -p "$HERMES_HOME/profiles/$3" ;;
  "kanban boards list") cat "$STUB_BOARDS" 2>/dev/null ;;
  "kanban boards create "*) echo "    $4    Backroom    (empty)" >> "$STUB_BOARDS" ;;
  "kanban boards set-default-workdir "*) [ -z "${STUB_FAIL:-}" ] || { echo "boom from hermes"; exit 37; } ;;
  # Like Hermes with no model: nothing on stdout, a message on stderr, status 1.
  "-p default config get model.default")
    if [ -n "${STUB_MODEL-claude-test}" ]; then printf '%s\n' "${STUB_MODEL-claude-test}"
    else echo "Config key not set: model.default" >&2; exit 1; fi ;;
  "-p default gateway status") printf '%s\n' "${STUB_GATEWAY-Gateway is running (PID: 1)}" ;;
esac
exit 0
EOF
cat > "$tmp/stub/opencode" <<'EOF'
#!/usr/bin/env bash
echo "opencode $*" >> "$STUB_LOG"
case "$1" in models)
  printf '%s\n' "${STUB_MODELS-cliproxy/claude-sonnet-5-5}"
  # STUB_MODELS_MORE=N: then stream N more lines, one write each, like a long provider list.
  i=0; while [ "$i" -lt "${STUB_MODELS_MORE:-0}" ]; do i=$((i + 1)); printf 'provider/model-%s\n' "$i"; done
  exit "${STUB_MODELS_FAIL:-0}" ;;
esac
exit 0
EOF
# A curl that never downloads: it logs the URL and writes a fixture installer
# that puts the stub for that program where the real installer would.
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
d="\${STUB_INSTALL_DIR:-\$HOME/.local/bin}"; mkdir -p "\$d"; cp "$STUB_HIDDEN/$name" "\$d/$name"
EOS
EOF
chmod +x "$tmp/stub/hermes" "$tmp/stub/opencode" "$tmp/stub/curl"
# Copies of the stubs, so a test can make one "missing" and the fixture
# installer can put it back.
cp "$tmp/stub/hermes" "$tmp/stub/opencode" "$tmp/hidden/"
hide() { rm -f "$tmp/stub/$1"; }
unhide() { cp "$tmp/hidden/$1" "$tmp/stub/$1"; rm -f "$tmp/home/.local/bin/$1"; }

# A PATH holding every tool the installer uses except one, to test "missing".
path_without() {
  local d="$tmp/without-$1" t
  mkdir -p "$d"
  for t in bash git curl grep sed tr cut mktemp cat rm mkdir cp chmod touch dirname tail head; do
    [ "$t" = "$1" ] || ln -sf "$(command -v "$t")" "$d/$t"
  done
  echo "$d"
}

# The sandbox PATH has no real hermes or opencode; /usr/bin:/bin has the rest.
last() { printf '%s\n' "$1" | tail -n 1; }
empty() { [ -z "$(ls -A "$1" 2>/dev/null)" ]; } # nothing in (or no) directory

raw_out() { # raw_out [VAR=value ...] -- [installer args]: run the sandboxed installer
  local e=()
  while [ "$1" != -- ]; do e+=("$1"); shift; done; shift
  # The agent that runs these tests may have BACKROOM_* models in its own environment.
  env -u BACKROOM_DEVELOPER_MODEL -u BACKROOM_REVIEWER_MODEL \
    PATH="$tmp/stub:$tmp/home/.local/bin:/usr/bin:/bin" HOME="$tmp/home" STUB_HIDDEN="$tmp/hidden" \
    HERMES_HOME="$tmp/h" SUPERPOWERS_DIR="$tmp/sp" \
    OPENCODE_INSTRUCTIONS="$tmp/instr.md" STUB_LOG="$tmp/log" STUB_BOARDS="$tmp/boards" \
    TELEGRAM_BOT_TOKEN=fake-token TELEGRAM_OWNER_ID=12345 BACKROOM_REF=main ${e[@]+"${e[@]}"} \
    bash "$tmp/repo/install.sh" "$@" 2>&1
}
install_out() { # install_out [VAR=value ...]: install the project "backroom"
  raw_out "$@" -- --project "$tmp/repo-proj" --name backroom
}
install() { install_out "$@" >/dev/null; }
# No OPENCODE_INSTRUCTIONS: the installer picks the file itself. An empty value
# counts as unset for it.
install_bare_out() { install_out OPENCODE_INSTRUCTIONS= "$@"; }
pm="$tmp/h/profiles/pm-backroom"

# A profile that already lets everyone in, and a board with a similar name.
mkdir -p "$pm"
echo "TELEGRAM_ALLOW_ALL_USERS=true" > "$pm/.env"
echo "    backroom-old    Old    (empty)" > "$tmp/boards"
echo "    other    backroom    (empty)" >> "$tmp/boards"

out=$(install_out); rc=$?
if [ "$rc" -eq 0 ]; then ok "first install exits 0"; else bad "first install exits 0"; fi
if printf '%s\n' "$out" | grep -q '9/9' && printf '%s\n' "$out" | grep -q 'Installed'; then
  ok "output shows all nine steps and the result"
else
  bad "output shows all nine steps and the result"
fi
if printf '%s' "$out" | grep -q "$(printf '\033')"; then
  bad "no colour codes when output is not a terminal"
else
  ok "no colour codes when output is not a terminal"
fi
if printf '%s' "$out" | grep -q 'fake-token'; then bad "the token is not printed"; else ok "the token is not printed"; fi
# The default profile's gateway runs the board and serves the pm, so the
# board limits belong to default, and pm must not get a gateway of its own.
for setting in 'kanban.max_in_progress 2' 'kanban.auto_decompose false' 'kanban.failure_limit 2'; do
  if grep -Fxq -- "-p default config set $setting" "$tmp/log" && ! grep -Fq -- "-p pm-backroom config set $setting" "$tmp/log"; then
    ok "default gets $setting"
  else
    bad "default gets $setting"
  fi
done
for setting in 'agent.clarify_timeout 180' 'kanban.auto_subscribe_on_create false'; do
  if grep -Fxq -- "-p pm-backroom config set $setting" "$tmp/log"; then ok "pm gets $setting"; else bad "pm gets $setting"; fi
done
# The pm's shell gets its variables by name, never by reading .env.
if grep -Fxq -- "-p pm-backroom config set terminal.env_passthrough [BACKROOM_PROJECT, BACKROOM_REPO, BACKROOM_HOME, BACKROOM_OWNER_CHAT_ID, BACKROOM_DEVELOPER_MODEL, BACKROOM_REVIEWER_MODEL]" "$tmp/log"; then
  ok "pm shell is given the project, both repos, the chat id and both models"
else
  bad "pm shell is given the project, both repos, the chat id and both models"
fi
# No profile rewrites its own skills.
for p in pm developer reviewer; do
  if grep -Fxq -- "-p $p-backroom config set auxiliary.background_review.enabled false" "$tmp/log"; then
    ok "$p self-improvement is off"
  else
    bad "$p self-improvement is off"
  fi
done
if printf '%s' "$out" | grep -q 'hermes -p default gateway restart' && ! printf '%s' "$out" | grep -q -- '-p pm gateway'; then
  ok "says to restart the default gateway"
else
  bad "says to restart the default gateway"
fi
for p in pm developer reviewer; do
  if cmp -s "profiles/$p/SOUL.md" "$tmp/h/profiles/$p-backroom/SOUL.md"; then
    ok "$p SOUL.md is installed"
  else
    bad "$p SOUL.md is installed"
  fi
done
if [ -x "$tmp/h/profiles/developer-backroom/bin/run-opencode.sh" ]; then ok "runner is executable"; else bad "runner is executable"; fi
for line in TELEGRAM_BOT_TOKEN=fake-token TELEGRAM_ALLOWED_USERS=12345 \
  BACKROOM_OWNER_CHAT_ID=12345 HERMES_KANBAN_BOARD=backroom BACKROOM_PROJECT=backroom \
  "BACKROOM_REPO=$tmp/repo-proj" "BACKROOM_HOME=$tmp/repo" \
  TELEGRAM_ALLOW_ALL_USERS=false BACKROOM_DEVELOPER_MODEL=cliproxy/claude-sonnet-5-5 \
  BACKROOM_REVIEWER_MODEL=gpt-6.1-sol; do
  if grep -Fxq -- "$line" "$pm/.env"; then ok "pm .env has ${line%%=*}"; else bad "pm .env has $line"; fi
done
if grep -q '^TELEGRAM_ALLOW_ALL_USERS=true' "$pm/.env"; then bad "allow-all is switched off"; else ok "allow-all is switched off"; fi
if [ "$(ls -l "$pm/.env" | cut -c1-10)" = "-rw-------" ]; then ok "pm .env is private"; else bad "pm .env is private"; fi
if grep -q '^kanban boards create backroom ' "$tmp/log"; then
  ok "a similarly named board does not count as backroom"
else
  bad "a similarly named board does not count as backroom"
fi
if [ "$(git -C "$tmp/repo-proj" rev-parse --abbrev-ref HEAD)" = dev ]; then ok "repo is on dev"; else bad "repo is on dev"; fi

before=$(cat "$pm/.env" "$pm/SOUL.md" "$tmp/instr.md" | shasum)
if install; then ok "second install exits 0"; else bad "second install exits 0"; fi
if [ "$before" = "$(cat "$pm/.env" "$pm/SOUL.md" "$tmp/instr.md" | shasum)" ]; then
  ok "second install changes nothing"
else
  bad "second install changes nothing"
fi
if [ "$(grep -c BACKROOM_HEADLESS_START "$tmp/instr.md")" = 1 ]; then
  ok "headless exception is present once"
else
  bad "headless exception is present once"
fi
if [ "$(grep -c '^kanban boards create ' "$tmp/log")" = 1 ]; then ok "board is created once"; else bad "board is created once"; fi

# With no token given, the installer keeps the one the pm already has.
out=$(install_out TELEGRAM_BOT_TOKEN=); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq 'TELEGRAM_BOT_TOKEN=fake-token' "$pm/.env"; then
  ok "no token given keeps the existing token"
else
  bad "no token given keeps the existing token (got $rc)"
fi
if printf '%s' "$out" | grep -q 'fake-token'; then
  bad "the kept token is not printed"
else
  ok "the kept token is not printed"
fi
# With no token given and none installed, the installer fails before any change.
out=$(install_out TELEGRAM_BOT_TOKEN= HERMES_HOME="$tmp/h2"); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'set TELEGRAM_BOT_TOKEN' \
  && [ ! -e "$tmp/h2/profiles" ]; then
  ok "no token anywhere fails and changes nothing"
else
  bad "no token anywhere fails and changes nothing (got $rc)"
fi

# A failing hermes command stops the install, names the step and shows the error.
out=$(install_out STUB_FAIL=1); rc=$?
if [ "$rc" -eq 37 ] && printf '%s' "$out" | grep -q 'Stopped at: 6/9' && printf '%s' "$out" | grep -q 'boom from hermes'; then
  ok "a failed step is named, its error shown and its exit status kept"
else
  bad "a failed step is named, its error shown and its exit status kept (got $rc)"
fi

# Bad inputs must fail before anything installed is touched.
out=$(install_out BACKROOM_REF=no-such-ref); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'Nothing was changed'; then
  ok "a missing ref fails"
else
  bad "a missing ref fails"
fi
if cmp -s profiles/pm/SOUL.md "$pm/SOUL.md"; then
  ok "a missing ref leaves SOUL.md alone"
else
  bad "a missing ref leaves SOUL.md alone"
fi
out=$(install_out SUPERPOWERS_DIR="$tmp/sp-noskills"); rc=$?
if [ "$rc" -ne 0 ] && [ "$(last "$out")" = "install.sh: no brainstorming skill in $tmp/sp-noskills/skills. Point SUPERPOWERS_DIR at the superpowers fork, then run install.sh again." ]; then
  ok "a fork folder without skills fails and names the skill"
else
  bad "a fork folder without skills fails and names the skill (got $rc)"
fi
if [ -f "$pm/skills/brainstorming/SKILL.md" ]; then
  ok "a fork folder without skills leaves the skills alone"
else
  bad "a fork folder without skills leaves the skills alone"
fi

# Programs and models. Each case gets its own Hermes home, so "changes
# nothing" can be checked.
: > "$tmp/log"; hide hermes
out=$(install_out HERMES_HOME="$tmp/h1" </dev/null); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq 'installer hermes --skip-setup' "$tmp/log" && [ -x "$tmp/home/.local/bin/hermes" ]; then
  ok "a missing hermes is installed without its setup wizard"
else
  bad "a missing hermes is installed without its setup wizard (got $rc)"
fi
unhide hermes

: > "$tmp/log"; hide opencode
out=$(install_out HERMES_HOME="$tmp/h2"); rc=$?
if [ "$rc" -eq 0 ] && grep -q '^curl .* https://opencode\.ai/install ' "$tmp/log"; then
  ok "a missing opencode is installed from the official script"
else
  bad "a missing opencode is installed from the official script (got $rc)"
fi
unhide opencode

# The opencode installer's own directory is searched too (FR-006).
hide opencode
out=$(install_out HERMES_HOME="$tmp/h2b" STUB_INSTALL_DIR="$tmp/home/.opencode/bin"); rc=$?
if [ "$rc" -eq 0 ]; then ok "opencode installed into ~/.opencode/bin is found"; else bad "opencode installed into ~/.opencode/bin is found (got $rc)"; fi
unhide opencode; rm -rf "$tmp/home/.opencode"
hide hermes
out=$(install_out HERMES_HOME="$tmp/h2c" STUB_INSTALL_DIR="$tmp/elsewhere"); rc=$?
if [ "$rc" -ne 0 ] && last "$out" | grep -q '^install\.sh: hermes was installed but is not on the PATH\. ' && empty "$tmp/h2c"; then
  ok "a program installed off the PATH stops and says to open a new shell"
else
  bad "a program installed off the PATH stops and says to open a new shell (got $rc)"
fi
unhide hermes

hide hermes
out=$(install_out HERMES_HOME="$tmp/h3" STUB_INSTALL_FAIL=9); rc=$?
if [ "$rc" -ne 0 ] && last "$out" | grep -q '^install\.sh: the hermes installer failed with status 9\. ' && [ ! -e "$tmp/h3/profiles" ]; then
  ok "a failed installer stops with its name and status, and changes nothing"
else
  bad "a failed installer stops with its name and status, and changes nothing (got $rc)"
fi
unhide hermes

for tool in curl git; do
  out=$(install_out PATH="$(path_without "$tool")" HERMES_HOME="$tmp/h3b"); rc=$?
  if [ "$rc" -ne 0 ] && last "$out" | grep -q "^install\\.sh: $tool is not installed\\. " && empty "$tmp/h3b"; then
    ok "a missing $tool stops and is named"
  else
    bad "a missing $tool stops and is named (got $rc)"
  fi
done

out=$(install_out HERMES_HOME="$tmp/h4" STUB_MODEL=); rc=$?
if [ "$rc" -ne 0 ] && [ "$(last "$out")" = "install.sh: Hermes has no model. Run hermes setup, then run install.sh again." ] \
  && [ ! -e "$tmp/h4/profiles" ]; then
  ok "no Hermes model stops before any change"
else
  bad "no Hermes model stops before any change (got $rc)"
fi

out=$(install_out HERMES_HOME="$tmp/h5" STUB_MODELS=other/model); rc=$?
l=$(last "$out")
if [ "$rc" -ne 0 ] && empty "$tmp/h5" && printf '%s' "$l" | grep -q '^install\.sh: ' \
  && printf '%s' "$l" | grep -Fq 'cliproxy/claude-sonnet-5-5' && printf '%s' "$l" | grep -Fq 'opencode auth login' \
  && printf '%s' "$l" | grep -Fq 'BACKROOM_DEVELOPER_MODEL'; then
  ok "an unlisted developer model stops before any change and says what to do"
else
  bad "an unlisted developer model stops before any change and says what to do (got $rc)"
fi
# A model that only contains the name is not the model.
out=$(install_out HERMES_HOME="$tmp/h5b" STUB_MODELS=cliproxy/claude-sonnet-5-5-high); rc=$?
if [ "$rc" -ne 0 ] && empty "$tmp/h5b"; then ok "the developer model must match a whole line"; else bad "the developer model must match a whole line (got $rc)"; fi

# The listed model comes first in a long listing. The installer must read it
# all: stopping at the match would hit the producer with SIGPIPE (status 141).
out=$(install_out HERMES_HOME="$tmp/h5c" STUB_MODELS_MORE=10000); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq 'BACKROOM_DEVELOPER_MODEL=cliproxy/claude-sonnet-5-5' "$tmp/h5c/profiles/pm-backroom/.env"; then
  ok "a listed developer model is found in a long listing"
else
  bad "a listed developer model is found in a long listing (got $rc)"
fi
# A listing that fails is not a listing, even if it printed the model first.
out=$(install_out HERMES_HOME="$tmp/h5d" STUB_MODELS_MORE=10 STUB_MODELS_FAIL=3); rc=$?
if [ "$rc" -ne 0 ] && empty "$tmp/h5d"; then ok "a failing opencode models stops before any change"; else bad "a failing opencode models stops before any change (got $rc)"; fi

: > "$tmp/log"
out=$(install_out HERMES_HOME="$tmp/h6" BACKROOM_DEVELOPER_MODEL=a/b STUB_MODELS=a/b BACKROOM_REVIEWER_MODEL=rev-x); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq 'BACKROOM_DEVELOPER_MODEL=a/b' "$tmp/h6/profiles/pm-backroom/.env" \
  && grep -Fxq 'BACKROOM_REVIEWER_MODEL=rev-x' "$tmp/h6/profiles/pm-backroom/.env" \
  && grep -Fxq -- '-p reviewer-backroom config set model.default rev-x' "$tmp/log"; then
  ok "both models are settings, and the reviewer profile gets its model"
else
  bad "both models are settings, and the reviewer profile gets its model (got $rc)"
fi
out=$(install_out HERMES_HOME="$tmp/h6" STUB_MODELS=a/b); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq 'BACKROOM_DEVELOPER_MODEL=a/b' "$tmp/h6/profiles/pm-backroom/.env" \
  && grep -Fxq 'BACKROOM_REVIEWER_MODEL=rev-x' "$tmp/h6/profiles/pm-backroom/.env"; then
  ok "a later run with no model variables keeps the models"
else
  bad "a later run with no model variables keeps the models (got $rc)"
fi

out=$(install_out </dev/null); rc=$?
if [ "$rc" -eq 0 ]; then ok "an installed machine reinstalls with stdin closed"; else bad "an installed machine reinstalls with stdin closed (got $rc)"; fi

# The pinned superpowers fork.
out=$(install_out HERMES_HOME="$tmp/h7" SUPERPOWERS_DIR="$tmp/fresh-sp" </dev/null); rc=$?
if [ "$rc" -eq 0 ] && [ "$(git -C "$tmp/fresh-sp" rev-parse HEAD)" = "$fork_first" ] \
  && [ ! -e "$tmp/fresh-sp/tip.txt" ] && printf '%s' "$out" | grep -q 'cloned superpowers'; then
  ok "a missing fork is cloned at the pinned commit"
else
  bad "a missing fork is cloned at the pinned commit (got $rc)"
fi
if [ -f "$tmp/h7/profiles/pm-backroom/skills/brainstorming/SKILL.md" ]; then
  ok "the PM skills come from the cloned fork"
else
  bad "the PM skills come from the cloned fork"
fi
out=$(install_out HERMES_HOME="$tmp/h7" SUPERPOWERS_DIR="$tmp/fresh-sp"); rc=$?
if [ "$rc" -eq 0 ] && ! printf '%s' "$out" | grep -q 'cloned superpowers'; then
  ok "an existing fork is not cloned again"
else
  bad "an existing fork is not cloned again (got $rc)"
fi
# An existing folder is used as it is, whatever state it is in.
sp_sum() { (cd "$tmp/sp" && find . -type f | sort | xargs shasum); }
before=$(sp_sum)
out=$(install_out HERMES_HOME="$tmp/h7b"); rc=$?
if [ "$rc" -eq 0 ] && [ "$before" = "$(sp_sum)" ] && [ ! -e "$tmp/sp/.git" ]; then
  ok "an existing fork folder is left unchanged"
else
  bad "an existing fork folder is left unchanged (got $rc)"
fi

out=$(install_out HERMES_HOME="$tmp/h8" BACKROOM_REF=badpin SUPERPOWERS_DIR="$tmp/bad-sp"); rc=$?
if [ "$rc" -ne 0 ] && last "$out" | grep -q '^install\.sh: could not clone superpowers' \
  && [ ! -e "$tmp/bad-sp" ] && empty "$tmp/h8"; then
  ok "a failed clone stops, removes the folder and changes nothing"
else
  bad "a failed clone stops, removes the folder and changes nothing (got $rc)"
fi
# A path that exists but is not a folder is never cloned over and never removed.
echo "user data" > "$tmp/file-sp"
out=$(install_out HERMES_HOME="$tmp/h10" SUPERPOWERS_DIR="$tmp/file-sp"); rc=$?
if [ "$rc" -ne 0 ] && last "$out" | grep -Fq "$tmp/file-sp" && last "$out" | grep -q '^install\.sh: ' \
  && [ "$(cat "$tmp/file-sp")" = "user data" ] && empty "$tmp/h10"; then
  ok "a file at the fork path stops and is left alone"
else
  bad "a file at the fork path stops and is left alone (got $rc)"
fi
ln -s "$tmp/no-such-target" "$tmp/dangling-sp"
out=$(install_out HERMES_HOME="$tmp/h11" SUPERPOWERS_DIR="$tmp/dangling-sp"); rc=$?
if [ "$rc" -ne 0 ] && last "$out" | grep -Fq "$tmp/dangling-sp" && last "$out" | grep -q '^install\.sh: ' \
  && [ -L "$tmp/dangling-sp" ] && [ "$(readlink "$tmp/dangling-sp")" = "$tmp/no-such-target" ] \
  && [ ! -e "$tmp/no-such-target" ] && empty "$tmp/h11"; then
  ok "a dangling link at the fork path stops and is left alone"
else
  bad "a dangling link at the fork path stops and is left alone (got $rc)"
fi
out=$(install_out HERMES_HOME="$tmp/h9" BACKROOM_REF=noplugin SUPERPOWERS_DIR="$tmp/np-sp"); rc=$?
if [ "$rc" -ne 0 ] && last "$out" | grep -Fq '.opencode/plugins/superpowers.js' && last "$out" | grep -q '^install\.sh: ' \
  && empty "$tmp/h9"; then
  ok "a fork without the plugin stops and names the file"
else
  bad "a fork without the plugin stops and names the file (got $rc)"
fi

# opencode wiring. Each case gets its own opencode home (OPENCODE_HOME) and
# Hermes home.
count_blocks() { cat "$@" 2>/dev/null | grep -c BACKROOM_HEADLESS_START; }
out=$(install_bare_out HERMES_HOME="$tmp/h12" OPENCODE_HOME="$tmp/oc1"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(count_blocks "$tmp/oc1/AGENTS.md")" = 1 ] && [ ! -e "$tmp/oc1/instructions.md" ]; then
  ok "with no instructions file the headless section goes to AGENTS.md"
else
  bad "with no instructions file the headless section goes to AGENTS.md (got $rc)"
fi
if [ "$(readlink "$tmp/oc1/plugins/superpowers.js")" = "$tmp/sp/.opencode/plugins/superpowers.js" ]; then
  ok "the superpowers plugin is linked into the plugins folder"
else
  bad "the superpowers plugin is linked into the plugins folder"
fi
out=$(install_bare_out HERMES_HOME="$tmp/h12" OPENCODE_HOME="$tmp/oc1"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(count_blocks "$tmp/oc1/AGENTS.md" "$tmp/oc1/instructions.md")" = 1 ]; then
  ok "a second run adds no second headless section"
else
  bad "a second run adds no second headless section (got $rc)"
fi
mkdir -p "$tmp/oc2"; printf 'mine\n<!-- BACKROOM_HEADLESS_START -->\nx\n<!-- BACKROOM_HEADLESS_END -->\n' > "$tmp/oc2/instructions.md"
out=$(install_bare_out HERMES_HOME="$tmp/h12" OPENCODE_HOME="$tmp/oc2"); rc=$?
if [ "$rc" -eq 0 ] && [ ! -e "$tmp/oc2/AGENTS.md" ] && [ "$(count_blocks "$tmp/oc2/instructions.md")" = 1 ]; then
  ok "a section already in instructions.md stays there, with no second copy"
else
  bad "a section already in instructions.md stays there, with no second copy (got $rc)"
fi
mkdir -p "$tmp/oc3/plugins"; echo "// mine" > "$tmp/oc3/plugins/superpowers.js"
out=$(install_bare_out HERMES_HOME="$tmp/h12" OPENCODE_HOME="$tmp/oc3"); rc=$?
if [ "$rc" -eq 0 ] && [ -f "$tmp/oc3/plugins/superpowers.js" ] && [ ! -L "$tmp/oc3/plugins/superpowers.js" ] \
  && [ "$(cat "$tmp/oc3/plugins/superpowers.js")" = "// mine" ]; then
  ok "a plugin file already there is left alone"
else
  bad "a plugin file already there is left alone (got $rc)"
fi
mkdir -p "$tmp/oc4"; echo '{"plugin": ["/x/superpowers-fork/.opencode/plugins/superpowers.js"]}' > "$tmp/oc4/opencode.json"
before=$(shasum < "$tmp/oc4/opencode.json")
out=$(install_bare_out HERMES_HOME="$tmp/h12" OPENCODE_HOME="$tmp/oc4"); rc=$?
if [ "$rc" -eq 0 ] && [ ! -e "$tmp/oc4/plugins" ] && [ "$before" = "$(shasum < "$tmp/oc4/opencode.json")" ]; then
  ok "a plugin named in opencode.json gets no link, and opencode.json is not edited"
else
  bad "a plugin named in opencode.json gets no link, and opencode.json is not edited (got $rc)"
fi
cdd=skills/constraint-driven-development
if diff -r -x .installed-by-backroom "opencode/$cdd" "$tmp/oc1/$cdd" >/dev/null 2>&1; then
  ok "the opencode skills are copied into opencode's skills folder"
else
  bad "the opencode skills are copied into opencode's skills folder"
fi
mkdir -p "$tmp/oc5/$cdd"; echo "# mine" > "$tmp/oc5/$cdd/SKILL.md"
out=$(install_bare_out HERMES_HOME="$tmp/h12" OPENCODE_HOME="$tmp/oc5"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$tmp/oc5/$cdd/SKILL.md")" = "# mine" ] && [ ! -e "$tmp/oc5/$cdd/.installed-by-backroom" ]; then
  ok "a skill of the same name that Backroom did not install is left alone"
else
  bad "a skill of the same name that Backroom did not install is left alone (got $rc)"
fi
mkdir -p "$tmp/oc6/$cdd"; echo "# old" > "$tmp/oc6/$cdd/SKILL.md"; : > "$tmp/oc6/$cdd/.installed-by-backroom"
echo stale > "$tmp/oc6/$cdd/stale.md"
out=$(install_bare_out HERMES_HOME="$tmp/h12" OPENCODE_HOME="$tmp/oc6"); rc=$?
if [ "$rc" -eq 0 ] && diff -r -x .installed-by-backroom "opencode/$cdd" "$tmp/oc6/$cdd" >/dev/null 2>&1; then
  ok "an older copy Backroom installed is replaced"
else
  bad "an older copy Backroom installed is replaced (got $rc)"
fi

# The gateway: set up only when none is installed or running.
: > "$tmp/log"
out=$(install_out HERMES_HOME="$tmp/h13" STUB_GATEWAY='✗ Gateway is not running'); rc=$?
i=$(grep -nFx -- '-p default gateway install' "$tmp/log" | cut -d: -f1); s=$(grep -nFx -- '-p default gateway start' "$tmp/log" | cut -d: -f1)
if [ "$rc" -eq 0 ] && [ -n "$i" ] && [ -n "$s" ] && [ "$i" -lt "$s" ] && ! grep -q 'gateway restart' "$tmp/log" \
  && ! printf '%s' "$out" | grep -q 'hermes -p default gateway restart'; then
  ok "no gateway: it is installed then started, and no restart is asked for"
else
  bad "no gateway: it is installed then started, and no restart is asked for (got $rc)"
fi
: > "$tmp/log"
out=$(install_out HERMES_HOME="$tmp/h13"); rc=$?
if [ "$rc" -eq 0 ] && ! grep -Eq 'gateway (install|start|restart)' "$tmp/log" \
  && printf '%s' "$out" | grep -q 'hermes -p default gateway restart'; then
  ok "a running gateway is left alone and the restart command is printed"
else
  bad "a running gateway is left alone and the restart command is printed (got $rc)"
fi
for g in 'Launchd plist: /x/ai.hermes.gateway.plist' '✗ Gateway service is not loaded' '✗ User gateway service is stopped'; do
  : > "$tmp/log"
  out=$(install_out HERMES_HOME="$tmp/h13" STUB_GATEWAY="$g"); rc=$?
  if [ "$rc" -eq 0 ] && ! grep -Eq 'gateway (install|start|restart)' "$tmp/log"; then
    ok "an installed gateway ($g) is not installed again"
  else
    bad "an installed gateway ($g) is not installed again (got $rc)"
  fi
done

# multi-project: flags and checks
mkproj "$tmp/shop" "git@github.com:me/shop.git"
mkproj "$tmp/other" "git@github.com:me/other.git"
mkproj "$tmp/gitlab" "git@gitlab.com:me/x.git"
mkdir "$tmp/notgit"
refuses() { # refuses <label> <message> [VAR=value ...] -- <installer args>: stops, says why, changes nothing
  local label=$1 want=$2 home="$tmp/m$((++mcase))"
  shift 2
  out=$(raw_out HERMES_HOME="$home" "$@"); rc=$?
  if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq -- "$want" && empty "$home"; then
    ok "$label"
  else
    bad "$label (got $rc)"
  fi
}
mcase=0
refuses "--project alone is a usage error" '--project and --name go together' -- --project "$tmp/shop"
refuses "--name alone is a usage error" '--project and --name go together' -- --name shop
refuses "an unknown option is refused" 'unknown option --bogus' -- --bogus
refuses "--migrate cannot be mixed with a project" '--migrate takes no other option' -- --migrate --name shop
refuses "an uppercase name is refused" 'invalid project name' -- --project "$tmp/shop" --name Shop
refuses "a name starting with a digit is refused" 'invalid project name' -- --project "$tmp/shop" --name 1shop
refuses "a 21-character name is refused" 'invalid project name' -- --project "$tmp/shop" --name aaaaaaaaaaaaaaaaaaaaa
for n in pm developer reviewer default; do
  refuses "the name $n is reserved" 'reserved' -- --project "$tmp/shop" --name "$n"
done
# A 20-character name passes the name check, so the next check is the one that stops.
refuses "a 20-character name is accepted" 'is not a git repo' -- --project "$tmp/notgit" --name aaaaaaaaaaaaaaaaaaaa
refuses "a path that is not a git repo stops before any change" 'is not a git repo' -- --project "$tmp/notgit" --name x
refuses "a path that does not exist stops before any change" 'is not a git repo' -- --project "$tmp/no-such-dir" --name x
refuses "an origin that is not on github.com stops before any change" 'no github.com origin' -- --project "$tmp/gitlab" --name x
mkdir "$tmp/noorigin"; git init -q -b main "$tmp/noorigin"
refuses "a repo with no origin stops before any change" 'no github.com origin' -- --project "$tmp/noorigin" --name x
mkproj "$tmp/nomain" "git@github.com:me/nomain.git"; git -C "$tmp/nomain" branch -q -m main master
refuses "a repo with no main branch stops before any change" 'no main branch' -- --project "$tmp/nomain" --name x
refuses "no flags with an empty registry says to install a project first" 'no projects installed' -- 
refuses "no flags with an empty registry shows the command" 'install.sh --project <path> --name <name>' --
# GitHub origins in the three usual forms, and a main that exists only on origin, are accepted.
mkproj "$tmp/https" "https://github.com/me/https.git"
mkproj "$tmp/sshurl" "ssh://git@github.com/me/sshurl.git"
mkproj "$tmp/remote-main" "git@github.com:me/remote-main.git"
git -C "$tmp/remote-main" branch -q -m main master; git -C "$tmp/remote-main" update-ref refs/remotes/origin/main HEAD
for p in https sshurl remote-main; do
  out=$(raw_out HERMES_HOME="$tmp/ok-$p" -- --project "$tmp/$p" --name backroom); rc=$?
  if [ "$rc" -eq 0 ]; then ok "$p passes the project checks"; else bad "$p passes the project checks (got $rc)"; fi
done
# The name is taken by a project at another path; the same name at the same path is an update.
mkdir -p "$tmp/m-reg/backroom"; echo "shop $tmp/shop" > "$tmp/m-reg/backroom/projects"
out=$(raw_out HERMES_HOME="$tmp/m-reg" -- --project "$tmp/other" --name shop); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq "already used by $tmp/shop" && empty "$tmp/m-reg/profiles"; then
  ok "a name used by another project stops before any change"
else
  bad "a name used by another project stops before any change (got $rc)"
fi
echo "backroom $tmp/repo-proj" > "$tmp/m-reg/backroom/projects"
out=$(raw_out HERMES_HOME="$tmp/m-reg" -- --project "$tmp/repo-proj" --name backroom); rc=$?
if [ "$rc" -eq 0 ]; then ok "the same name at the same path is accepted"; else bad "the same name at the same path is accepted (got $rc)"; fi
# A bot token another project's PM holds is refused, and never printed.
mkdir -p "$tmp/m-tok/backroom" "$tmp/m-tok/profiles/pm-shop"
echo "shop $tmp/shop" > "$tmp/m-tok/backroom/projects"
echo "TELEGRAM_BOT_TOKEN=dup-token" > "$tmp/m-tok/profiles/pm-shop/.env"
out=$(raw_out HERMES_HOME="$tmp/m-tok" TELEGRAM_BOT_TOKEN=dup-token -- --project "$tmp/other" --name blog); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'bot token is already used by project shop' \
  && ! printf '%s' "$out" | grep -Fq 'dup-token' && [ ! -e "$tmp/m-tok/profiles/pm-blog" ]; then
  ok "a bot token used by another project stops before any change, unprinted"
else
  bad "a bot token used by another project stops before any change, unprinted (got $rc)"
fi
out=$(raw_out HERMES_HOME="$tmp/m-tok" TELEGRAM_BOT_TOKEN=new-token -- --project "$tmp/other" --name blog); rc=$?
if [ "$rc" -eq 0 ]; then ok "a different bot token is accepted"; else bad "a different bot token is accepted (got $rc)"; fi
# The registry helpers, taken out of install.sh and run alone.
reg_test=$(
  REGISTRY="$tmp/reg-unit/backroom/projects"
  eval "$(grep -E '^reg_(path|names)\(\)' install.sh; sed -n '/^reg_add()/,/^}/p' install.sh)"
  reg_add shop "/p/my shop"; reg_add blog /p/blog; reg_add shop /p/shop2
  printf '%s|%s|%s|%s\n' "$(reg_names | sort | tr '\n' ,)" "$(reg_path shop)" "$(reg_path blog)" "$(reg_path nope)"
  grep -c '^shop ' "$REGISTRY"
)
if [ "$reg_test" = "$(printf 'blog,shop,|/p/shop2|/p/blog|\n1')" ]; then
  ok "reg_add adds or replaces one line per name, reg_path and reg_names read them"
else
  bad "reg_add adds or replaces one line per name, reg_path and reg_names read them (got $reg_test)"
fi

# multi-project: install one
one="$tmp/one"; : > "$tmp/log"
one_run() { # one_run [VAR=value ...]: install the project "shop" into $one
  raw_out HERMES_HOME="$one" STUB_BOARDS="$tmp/boards-one" TELEGRAM_BOT_TOKEN=tok-shop TELEGRAM_OWNER_ID=42 "$@" \
    -- --project "$tmp/shop" --name shop
}
out=$(one_run); rc=$?
if [ "$rc" -eq 0 ]; then ok "a new project installs"; else bad "a new project installs (got $rc)"; fi
for r in pm developer reviewer; do
  if git -C "$tmp/repo" show "main:profiles/$r/SOUL.md" | cmp -s - "$one/profiles/$r-shop/SOUL.md"; then
    ok "$r-shop has SOUL.md from main"
  else
    bad "$r-shop has SOUL.md from main"
  fi
  if [ -e "$one/profiles/$r" ]; then bad "no old-style $r profile is created"; else ok "no old-style $r profile is created"; fi
done
for line in BACKROOM_PROJECT=shop "BACKROOM_REPO=$tmp/shop" "BACKROOM_HOME=$tmp/repo" HERMES_KANBAN_BOARD=shop \
  BACKROOM_OWNER_CHAT_ID=42 TELEGRAM_ALLOWED_USERS=42 TELEGRAM_BOT_TOKEN=tok-shop TELEGRAM_ALLOW_ALL_USERS=false \
  BACKROOM_DEVELOPER_MODEL=cliproxy/claude-sonnet-5-5 BACKROOM_REVIEWER_MODEL=gpt-6.1-sol; do
  if grep -Fxq -- "$line" "$one/profiles/pm-shop/.env"; then ok "pm-shop .env has ${line%%=*}"; else bad "pm-shop .env has ${line%%=*}"; fi
done
if [ "$(ls -l "$one/profiles/pm-shop/.env" | cut -c1-10)" = "-rw-------" ]; then ok "pm-shop .env is private"; else bad "pm-shop .env is private"; fi
if [ -x "$one/profiles/developer-shop/bin/run-opencode.sh" ] && [ ! -e "$one/profiles/developer-shop/.env" -o -z "$(grep '^TELEGRAM_' "$one/profiles/developer-shop/.env" 2>/dev/null)" ]; then
  ok "developer-shop has the runner and no Telegram"
else
  bad "developer-shop has the runner and no Telegram"
fi
if grep -q '^kanban boards create shop ' "$tmp/log" \
  && grep -Fxq "kanban boards set-default-workdir shop $tmp/shop" "$tmp/log"; then
  ok "board shop is created with the repo as its default workdir"
else
  bad "board shop is created with the repo as its default workdir"
fi
if grep -Fxq -- '-p reviewer-shop config set model.default gpt-6.1-sol' "$tmp/log" \
  && grep '^-p pm-shop config set terminal.env_passthrough ' "$tmp/log" | grep -F BACKROOM_PROJECT | grep -Fq BACKROOM_HOME; then
  ok "reviewer-shop gets its model and pm-shop's shell gets the project names"
else
  bad "reviewer-shop gets its model and pm-shop's shell gets the project names"
fi
if [ "$(git -C "$tmp/shop" rev-parse --abbrev-ref HEAD)" = dev ] \
  && [ "$(git -C "$tmp/shop" rev-parse dev)" = "$(git -C "$tmp/shop" rev-parse main)" ] && ! grep -Eqw 'push' "$tmp/log"; then
  ok "dev is created from main, checked out, and nothing is pushed"
else
  bad "dev is created from main, checked out, and nothing is pushed"
fi
if [ "$(cat "$one/backroom/projects")" = "shop $tmp/shop" ]; then ok "the registry holds the project"; else bad "the registry holds the project"; fi
# Installing again with the same flags updates and changes nothing else.
echo 'TELEGRAM_BOT_TOKEN=leaked' > "$one/profiles/developer-shop/.env"
before=$(cat "$one/profiles/pm-shop/.env" "$one/profiles/pm-shop/SOUL.md" "$one/backroom/projects" | shasum)
out=$(one_run); rc=$?
if [ "$rc" -eq 0 ] && [ "$before" = "$(cat "$one/profiles/pm-shop/.env" "$one/profiles/pm-shop/SOUL.md" "$one/backroom/projects" | shasum)" ] \
  && [ "$(grep -c . "$one/backroom/projects")" = 1 ] && [ "$(grep -c '^kanban boards create shop ' "$tmp/log")" = 1 ]; then
  ok "a second run updates the project and changes nothing else"
else
  bad "a second run updates the project and changes nothing else (got $rc)"
fi
if grep -q '^TELEGRAM_' "$one/profiles/developer-shop/.env"; then bad "developer-shop loses Telegram settings"; else ok "developer-shop loses Telegram settings"; fi
# With no token or owner id given, the project's own are kept.
out=$(one_run TELEGRAM_BOT_TOKEN= TELEGRAM_OWNER_ID=); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq TELEGRAM_BOT_TOKEN=tok-shop "$one/profiles/pm-shop/.env" \
  && grep -Fxq BACKROOM_OWNER_CHAT_ID=42 "$one/profiles/pm-shop/.env"; then
  ok "no token or owner id given keeps the project's own"
else
  bad "no token or owner id given keeps the project's own (got $rc)"
fi
# Models belong to the project: shop's does not reach blog.
out=$(one_run BACKROOM_REVIEWER_MODEL=rev-s); rc=$?
out2=$(raw_out HERMES_HOME="$one" STUB_BOARDS="$tmp/boards-one" TELEGRAM_BOT_TOKEN=tok-blog TELEGRAM_OWNER_ID=43 -- --project "$tmp/other" --name blog); rc2=$?
out3=$(one_run); rc3=$?
if [ "$rc$rc2$rc3" = 000 ] && grep -Fxq BACKROOM_REVIEWER_MODEL=gpt-6.1-sol "$one/profiles/pm-blog/.env" \
  && grep -Fxq BACKROOM_REVIEWER_MODEL=rev-s "$one/profiles/pm-shop/.env" \
  && [ "$(sort "$one/backroom/projects" | tr '\n' ,)" = "blog $tmp/other,shop $tmp/shop," ]; then
  ok "a second project gets its own models and its own registry line"
else
  bad "a second project gets its own models and its own registry line (got $rc$rc2$rc3)"
fi
# A checkout with uncommitted changes that is not on dev stops before any change.
mkproj "$tmp/dirty" "git@github.com:me/dirty.git"; echo more >> "$tmp/dirty/f"
refuses "uncommitted changes off dev stop the install" 'uncommitted changes' -- --project "$tmp/dirty" --name dirty
if [ "$(git -C "$tmp/dirty" rev-parse --abbrev-ref HEAD)" = main ]; then ok "the dirty checkout stays on main"; else bad "the dirty checkout stays on main"; fi
# An origin/dev is the base of a new local dev.
mkproj "$tmp/fromorigin" "git@github.com:me/fromorigin.git"
git_as -C "$tmp/fromorigin" commit -q --allow-empty -m remote-dev
git -C "$tmp/fromorigin" update-ref refs/remotes/origin/dev HEAD; git -C "$tmp/fromorigin" reset -q --hard HEAD~1
out=$(raw_out HERMES_HOME="$tmp/m-fo" -- --project "$tmp/fromorigin" --name fo); rc=$?
if [ "$rc" -eq 0 ] && [ "$(git -C "$tmp/fromorigin" rev-parse dev)" = "$(git -C "$tmp/fromorigin" rev-parse origin/dev)" ]; then
  ok "a missing local dev is created from origin/dev"
else
  bad "a missing local dev is created from origin/dev (got $rc)"
fi
if [ "$(git -C "$tmp/remote-main" rev-parse --abbrev-ref HEAD)" = dev ]; then ok "a main that is only on origin is the base of dev"; else bad "a main that is only on origin is the base of dev"; fi

# multi-project: update all
mkproj "$tmp/ablog" "git@github.com:me/ablog.git"
mkproj "$tmp/ashop" "git@github.com:me/ashop.git"
all="$tmp/all"; : > "$tmp/log"
add_proj() { # add_proj <name> <repo> <token> <owner> [VAR=value ...]
  local n=$1 r=$2 t=$3 o=$4; shift 4
  raw_out HERMES_HOME="$all" STUB_BOARDS="$tmp/boards-all" TELEGRAM_BOT_TOKEN="$t" TELEGRAM_OWNER_ID="$o" "$@" -- --project "$r" --name "$n"
}
all_run() { raw_out HERMES_HOME="$all" STUB_BOARDS="$tmp/boards-all" "$@" --; }
out=$(add_proj blog "$tmp/ablog" tok-blog 43 BACKROOM_REVIEWER_MODEL=rev-b); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq -- '-p default config set kanban.max_in_progress 2' "$tmp/log" \
  && grep -Fxq -- '-p default config set kanban.max_in_progress_per_profile 1' "$tmp/log"; then
  ok "one project: 2 running tasks in all, 1 per profile"
else
  bad "one project: 2 running tasks in all, 1 per profile (got $rc)"
fi
out=$(add_proj shop "$tmp/ashop" tok-shop 42); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq -- '-p default config set kanban.max_in_progress 4' "$tmp/log"; then
  ok "two projects: 4 running tasks in all"
else
  bad "two projects: 4 running tasks in all (got $rc)"
fi
for setting in 'kanban.auto_decompose false' 'kanban.failure_limit 2'; do
  if grep -Fxq -- "-p default config set $setting" "$tmp/log"; then ok "default keeps $setting"; else bad "default keeps $setting"; fi
done
# No flags: every project is updated from main, each keeps its own token, owner and models,
# whatever the caller's environment holds.
echo "# changed" >> "$tmp/repo/profiles/pm/SOUL.md"; git -C "$tmp/repo" add -A; git_as -C "$tmp/repo" commit -qm "pm changed"
echo 'TELEGRAM_BOT_TOKEN=leaked' > "$all/profiles/developer-blog/.env"
out=$(all_run TELEGRAM_BOT_TOKEN=env-token TELEGRAM_OWNER_ID=99 BACKROOM_REVIEWER_MODEL=env-model BACKROOM_DEVELOPER_MODEL=env-dev); rc=$?
new_pm=$(git -C "$tmp/repo" show main:profiles/pm/SOUL.md)
if [ "$rc" -eq 0 ] && [ "$(cat "$all/profiles/pm-blog/SOUL.md")" = "$new_pm" ] && [ "$(cat "$all/profiles/pm-shop/SOUL.md")" = "$new_pm" ]; then
  ok "no flags updates every project's team"
else
  bad "no flags updates every project's team (got $rc)"
fi
if grep -Fxq TELEGRAM_BOT_TOKEN=tok-blog "$all/profiles/pm-blog/.env" && grep -Fxq TELEGRAM_BOT_TOKEN=tok-shop "$all/profiles/pm-shop/.env" \
  && grep -Fxq BACKROOM_OWNER_CHAT_ID=43 "$all/profiles/pm-blog/.env" && grep -Fxq BACKROOM_OWNER_CHAT_ID=42 "$all/profiles/pm-shop/.env"; then
  ok "no flags keeps each project's own bot token and owner id"
else
  bad "no flags keeps each project's own bot token and owner id"
fi
if grep -Fxq BACKROOM_REVIEWER_MODEL=rev-b "$all/profiles/pm-blog/.env" && grep -Fxq BACKROOM_REVIEWER_MODEL=gpt-6.1-sol "$all/profiles/pm-shop/.env" \
  && grep -Fxq BACKROOM_DEVELOPER_MODEL=cliproxy/claude-sonnet-5-5 "$all/profiles/pm-shop/.env"; then
  ok "no flags keeps each project's own models"
else
  bad "no flags keeps each project's own models"
fi
if printf '%s' "$out" | grep -Eq 'tok-|env-token'; then bad "no flags prints no token"; else ok "no flags prints no token"; fi
if grep -q '^TELEGRAM_' "$all/profiles/developer-blog/.env"; then bad "no flags removes Telegram settings from developer profiles"; else ok "no flags removes Telegram settings from developer profiles"; fi
if printf '%s' "$out" | grep -q 'hermes -p default gateway restart' && printf '%s' "$out" | grep -Eq 'blog.*ablog' && printf '%s' "$out" | grep -Eq 'shop.*ashop'; then
  ok "the end message lists every project"
else
  bad "the end message lists every project"
fi
# One project fails: the rest are still updated, and the failure is named.
rm -rf "$tmp/ablog"
echo "# changed again" >> "$tmp/repo/profiles/pm/SOUL.md"; git -C "$tmp/repo" add -A; git_as -C "$tmp/repo" commit -qm "pm changed again"
out=$(all_run); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'project blog failed' \
  && [ "$(cat "$all/profiles/pm-shop/SOUL.md")" = "$(git -C "$tmp/repo" show main:profiles/pm/SOUL.md)" ] \
  && [ "$(cat "$all/backroom/projects" | wc -l | tr -d ' ')" = 2 ]; then
  ok "a failing project is named, the others are still updated, the registry is kept"
else
  bad "a failing project is named, the others are still updated, the registry is kept (got $rc)"
fi
# A hermes command that fails inside one project also counts as that project's failure.
out=$(all_run STUB_FAIL=1); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'project shop failed' && printf '%s' "$out" | grep -q 'boom from hermes'; then
  ok "a failed step in one project is reported and named"
else
  bad "a failed step in one project is reported and named (got $rc)"
fi

# profile-skills: shared and role skills go into the profiles.
dw=creative/drawio
skill_ref() { # skill_ref <ref> <path to a SKILL.md>...: a ref from main that adds each skill
  local f r=$1; shift
  git -C "$tmp/repo" checkout -q -b "$r" main
  for f in "$@"; do mkdir -p "$tmp/repo/$(dirname "$f")"; echo "# $f" > "$tmp/repo/$f"; done
  git -C "$tmp/repo" add -A; git_as -C "$tmp/repo" commit -qm "$r"
  git -C "$tmp/repo" checkout -q main
}
same_skill() { # same_skill <repo folder> <installed folder>: same files, plus the mark
  diff -r -x .installed-by-backroom "$1" "$2" >/dev/null 2>&1 && [ -f "$2/.installed-by-backroom" ]
}
out=$(install_out HERMES_HOME="$tmp/h20" OPENCODE_HOME="$tmp/oc20"); rc=$?
for r in pm developer reviewer; do
  if [ "$rc" -eq 0 ] && same_skill "profiles/shared/skills/$dw" "$tmp/h20/profiles/$r-backroom/skills/$dw"; then
    ok "$r gets the shared drawio skill, marked"
  else
    bad "$r gets the shared drawio skill, marked (got $rc)"
  fi
done
if [ ! -e "$tmp/h20/profiles/shared-backroom" ]; then ok "no shared profile is made"; else bad "no shared profile is made"; fi
snap() { find "$1" -path '*/skills/*' -type f -exec shasum {} + 2>/dev/null | sort; }
before=$(snap "$tmp/h20/profiles")
out=$(install_out HERMES_HOME="$tmp/h20" OPENCODE_HOME="$tmp/oc20"); rc=$?
if [ "$rc" -eq 0 ] && [ "$before" = "$(snap "$tmp/h20/profiles")" ]; then
  ok "a second install changes no skill file"
else
  bad "a second install changes no skill file (got $rc)"
fi

if same_skill profiles/shared/skills/creative/spec-diagrams "$tmp/h20/profiles/pm-backroom/skills/creative/spec-diagrams"; then
  ok "the pm gets the spec-diagrams guide, marked"; else bad "the pm gets the spec-diagrams guide, marked"; fi

skill_ref roleskills profiles/reviewer/skills/x/SKILL.md profiles/developer/skills/creative/drawio/SKILL.md profiles/shared/skills/creative/fresh/SKILL.md
out=$(install_out HERMES_HOME="$tmp/h21" OPENCODE_HOME="$tmp/oc21" BACKROOM_REF=roleskills); rc=$?
p21=$tmp/h21/profiles
if [ "$rc" -eq 0 ] && [ -f "$p21/reviewer-backroom/skills/x/SKILL.md" ] \
  && [ ! -e "$p21/pm-backroom/skills/x" ] && [ ! -e "$p21/developer-backroom/skills/x" ]; then
  ok "a reviewer skill goes only to the reviewer"
else
  bad "a reviewer skill goes only to the reviewer (got $rc)"
fi
if [ ! -e "$tmp/repo/profiles/shared/skills/creative/fresh" ] && [ -f "$p21/pm-backroom/skills/creative/fresh/SKILL.md" ]; then
  ok "a shared skill comes from the ref, not from an older checkout"; else bad "a shared skill comes from the ref, not from an older checkout"; fi
if [ "$(cat "$p21/developer-backroom/skills/$dw/SKILL.md" 2>/dev/null)" = "# profiles/developer/skills/creative/drawio/SKILL.md" ] \
  && [ ! -e "$p21/developer-backroom/skills/$dw/scripts" ] \
  && same_skill "profiles/shared/skills/$dw" "$p21/pm-backroom/skills/$dw"; then
  ok "a role skill at a shared path wins for that role only"
else
  bad "a role skill at a shared path wins for that role only"
fi

mkdir -p "$tmp/h23/profiles/reviewer-backroom/skills/$dw"; echo "# mine" > "$tmp/h23/profiles/reviewer-backroom/skills/$dw/SKILL.md"
mkdir -p "$tmp/h23/profiles/pm-backroom/skills/$dw"; echo "# old" > "$tmp/h23/profiles/pm-backroom/skills/$dw/SKILL.md"
echo stale > "$tmp/h23/profiles/pm-backroom/skills/$dw/stale.md"; : > "$tmp/h23/profiles/pm-backroom/skills/$dw/.installed-by-backroom"
out=$(install_out HERMES_HOME="$tmp/h23" OPENCODE_HOME="$tmp/oc23"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$tmp/h23/profiles/reviewer-backroom/skills/$dw/SKILL.md")" = "# mine" ] \
  && [ ! -e "$tmp/h23/profiles/reviewer-backroom/skills/$dw/.installed-by-backroom" ] \
  && printf '%s\n' "$out" | grep -qF "skill shared/skills/$dw: left alone, $tmp/h23/profiles/reviewer-backroom/skills/$dw is not Backroom's"; then
  ok "an unmarked profile skill is left alone, and the install says so"
else
  bad "an unmarked profile skill is left alone, and the install says so (got $rc)"
fi
if same_skill "profiles/shared/skills/$dw" "$tmp/h23/profiles/pm-backroom/skills/$dw"; then
  ok "an older marked profile skill is replaced, extra files gone"
else
  bad "an older marked profile skill is replaced, extra files gone"
fi

git -C "$tmp/repo" checkout -q -b nodrawio main
git -C "$tmp/repo" rm -rq "profiles/shared/skills/$dw"; git_as -C "$tmp/repo" commit -qm nodrawio
git -C "$tmp/repo" checkout -q main
out=$(install_out HERMES_HOME="$tmp/h24" OPENCODE_HOME="$tmp/oc24" BACKROOM_REF=nodrawio); rc=$?
if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -qxF "install.sh: nodrawio has no profiles/shared/skills/$dw/SKILL.md" && [ ! -e "$tmp/h24/profiles" ]; then
  ok "a ref without the drawio skill stops before any change"
else
  bad "a ref without the drawio skill stops before any change (got $rc)"
fi

# profile-skills: shared and developer skills go into opencode, by folder name.
if same_skill "profiles/shared/skills/$dw" "$tmp/oc20/skills/drawio"; then
  ok "opencode gets the shared drawio skill as skills/drawio, marked"
else
  bad "opencode gets the shared drawio skill as skills/drawio, marked"
fi
if [ "$(cat "$tmp/oc21/skills/drawio/SKILL.md" 2>/dev/null)" = "# profiles/developer/skills/creative/drawio/SKILL.md" ] \
  && [ ! -e "$tmp/oc21/skills/x" ]; then
  ok "opencode gets the developer copy, and no reviewer skill"
else
  bad "opencode gets the developer copy, and no reviewer skill"
fi
mkdir -p "$tmp/oc25/skills/drawio"; echo "# mine" > "$tmp/oc25/skills/drawio/SKILL.md"
out=$(install_out HERMES_HOME="$tmp/h25" OPENCODE_HOME="$tmp/oc25"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$tmp/oc25/skills/drawio/SKILL.md")" = "# mine" ] && [ ! -e "$tmp/oc25/skills/drawio/.installed-by-backroom" ]; then
  ok "an unmarked opencode skill is left alone"
else
  bad "an unmarked opencode skill is left alone (got $rc)"
fi
skill_ref clash profiles/developer/skills/other/drawio/SKILL.md
out=$(install_out HERMES_HOME="$tmp/h26" OPENCODE_HOME="$tmp/oc26" BACKROOM_REF=clash); rc=$?
if [ "$rc" -ne 0 ] && last "$out" | grep -qF "profiles/shared/skills/$dw" && last "$out" | grep -qF profiles/developer/skills/other/drawio \
  && [ ! -e "$tmp/h26/profiles" ] && [ ! -e "$tmp/oc26/skills" ]; then
  ok "two skills with one opencode name stop before any change, naming both"
else
  bad "two skills with one opencode name stop before any change, naming both (got $rc)"
fi
skill_ref clash2 profiles/shared/skills/constraint-driven-development/SKILL.md
out=$(install_out HERMES_HOME="$tmp/h27" OPENCODE_HOME="$tmp/oc27" BACKROOM_REF=clash2); rc=$?
if [ "$rc" -ne 0 ] && last "$out" | grep -qF opencode/skills/constraint-driven-development; then
  ok "a shared skill named like an opencode/skills folder stops"
else
  bad "a shared skill named like an opencode/skills folder stops (got $rc)"
fi

# profile-skills: a failed skill copy is repaired by the next install, and an
# owner's unmarked folder still is not touched. The tar stub does its work and
# then fails, as a disk-full or interrupted extraction would.
printf '#!/bin/bash\n/usr/bin/tar "$@"; [ -z "${STUB_TAR_FAIL:-}" ]\n' > "$tmp/stub/tar"; chmod +x "$tmp/stub/tar"
p28=$tmp/h28/profiles
mkdir -p "$p28/pm-backroom/skills/$dw"; echo "# old" > "$p28/pm-backroom/skills/$dw/SKILL.md"
echo stale > "$p28/pm-backroom/skills/$dw/stale.md"; : > "$p28/pm-backroom/skills/$dw/.installed-by-backroom"
mkdir -p "$p28/reviewer-backroom/skills/$dw"; echo "# mine" > "$p28/reviewer-backroom/skills/$dw/SKILL.md"
out=$(install_out HERMES_HOME="$tmp/h28" OPENCODE_HOME="$tmp/oc28" STUB_TAR_FAIL=1); rc=$?
if [ "$rc" -ne 0 ] && [ -f "$p28/pm-backroom/skills/$dw/.installed-by-backroom" ] \
  && [ -z "$(find "$p28/developer-backroom/skills" -path "*$dw*" 2>/dev/null)" ]; then
  ok "a failed skill copy stops the install and leaves no half-copied skill"
else
  bad "a failed skill copy stops the install and leaves no half-copied skill (got $rc)"
fi
out=$(install_out HERMES_HOME="$tmp/h28" OPENCODE_HOME="$tmp/oc28"); rc=$?
if [ "$rc" -eq 0 ] && same_skill "profiles/shared/skills/$dw" "$p28/pm-backroom/skills/$dw" \
  && same_skill "profiles/shared/skills/$dw" "$p28/developer-backroom/skills/$dw" \
  && same_skill "profiles/shared/skills/$dw" "$tmp/oc28/skills/drawio"; then
  ok "the install after a failed skill copy installs the whole skill"
else
  bad "the install after a failed skill copy installs the whole skill (got $rc)"
fi
if [ "$(cat "$p28/reviewer-backroom/skills/$dw/SKILL.md")" = "# mine" ] \
  && [ ! -e "$p28/reviewer-backroom/skills/$dw/.installed-by-backroom" ] \
  && [ -z "$(find "$p28" -name '*backroom-new*')" ]; then
  ok "an owner's unmarked skill survives both installs, and no staging folder is left"
else
  bad "an owner's unmarked skill survives both installs, and no staging folder is left"
fi
# A fresh target with a failed copy, then a retry.
out=$(install_out HERMES_HOME="$tmp/h29" OPENCODE_HOME="$tmp/oc29" STUB_TAR_FAIL=1); rc=$?
[ "$rc" -ne 0 ] && [ ! -e "$tmp/h29/profiles/pm-backroom/skills/$dw" ] && f1=1 || f1=0
out=$(install_out HERMES_HOME="$tmp/h29" OPENCODE_HOME="$tmp/oc29"); rc=$?
if [ "$f1" = 1 ] && [ "$rc" -eq 0 ] && same_skill "profiles/shared/skills/$dw" "$tmp/h29/profiles/pm-backroom/skills/$dw"; then
  ok "a skill whose first copy failed is installed by the next install"
else
  bad "a skill whose first copy failed is installed by the next install (got $rc)"
fi

# claude-code-support: the Claude Code runner and its files are installed
install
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
# Headless runs keep the plugin they had: no command, no script.
if [ ! -e "$d/claude-plugin/hooks" ] && [ ! -e "$d/claude-plugin/commands" ] && [ ! -e "$d/claude-plugin/bin" ]; then
  ok "developer claude-plugin has no hooks, commands or scripts"
else bad "developer claude-plugin has no hooks, commands or scripts"; fi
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

# claude-code-support: --target is checked, saved and kept
T="$tmp/h/backroom/targets"
out=$(raw_out -- --project "$tmp/repo-proj" --name backroom --target nope); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'invalid target nope'; then ok "an unknown target stops"; else bad "an unknown target stops"; fi
out=$(raw_out -- --target both); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq -- '--target goes with --project and --name'; then ok "--target alone stops"; else bad "--target alone stops"; fi
install
if [ "$(grep '^backroom ' "$T")" = "backroom hermes" ]; then ok "a project with no --target is saved as hermes"; else bad "a project with no --target is saved as hermes"; fi
# A claude that is installed and logged in, for every run with a claude part.
cat > "$tmp/stub/claude" <<'EOF'
#!/usr/bin/env bash
echo "claude $*" >> "$STUB_LOG"
[ "$1 $2" = "auth status" ] && printf '{"loggedIn": true}\n'
exit 0
EOF
chmod +x "$tmp/stub/claude"
raw_out -- --project "$tmp/repo-proj" --name backroom --target both >/dev/null
if [ "$(grep '^backroom ' "$T")" = "backroom both" ]; then ok "--target both is saved"; else bad "--target both is saved"; fi
if grep -Fxq 'TELEGRAM_BOT_TOKEN=fake-token' "$pm/.env"; then ok "both keeps the Hermes team"; else bad "both keeps the Hermes team"; fi
if [ -s "$tmp/h/backroom/claude/marketplace/backroom/commands/init.md" ]; then ok "both adds the Claude Code side"; else bad "both adds the Claude Code side"; fi
raw_out -- >/dev/null
if [ "$(grep '^backroom ' "$T")" = "backroom both" ]; then ok "install.sh with no flags keeps each target"; else bad "install.sh with no flags keeps each target"; fi
raw_out -- --project "$tmp/repo-proj" --name backroom >/dev/null
if [ "$(grep '^backroom ' "$T")" = "backroom both" ]; then ok "no --target keeps an installed project's target"; else bad "no --target keeps an installed project's target"; fi
raw_out -- --project "$tmp/repo-proj" --name backroom --target hermes >/dev/null
if [ "$(grep -c '^backroom ' "$T")" = 1 ] && [ "$(grep '^backroom ' "$T")" = "backroom hermes" ]; then ok "one line per project"; else bad "one line per project"; fi
rm -f "$tmp/stub/claude"

# claude-code-support: --target claude needs no Hermes
mkdir -p "$tmp/cstub"
# A claude that logs each call, answers auth and the plugin commands, and
# (like the real one) writes .claude/settings.local.json for a local-scope install.
mkcstub() {
  cat > "$tmp/cstub/claude" <<'EOF'
#!/usr/bin/env bash
echo "claude $*" >> "$STUB_LOG"
[ "$1 $2" = "auth status" ] && printf '{"loggedIn": %s}\n' "${STUB_CLAUDE_LOGGED_IN:-true}"
if [ "$1" = plugin ]; then
  pwd >> "${STUB_PWD_LOG:-/dev/null}"
  # STUB_FAIL_ON=<text>: any plugin command whose arguments hold the text fails, with output on stderr.
  if [ -n "${STUB_FAIL_ON:-}" ]; then case "$*" in *"$STUB_FAIL_ON"*) echo "boom from claude plugin" >&2; exit 3 ;; esac; fi
  case "$2" in
    marketplace) [ "$3" != list ] || printf '%s\n' "${STUB_MKT_LIST:-}" ;;
    list) printf '%s\n' "${STUB_PLUGIN_LIST:-}" ;;
    install)
      [ "${STUB_PLUGIN_FAIL:-0}" -eq 0 ] || { echo "boom from claude plugin"; exit "$STUB_PLUGIN_FAIL"; }
      case "$*" in *"--scope local"*) mkdir -p .claude; echo '{}' > .claude/settings.local.json ;; esac ;;
  esac
fi
exit 0
EOF
  chmod +x "$tmp/cstub/claude"
}
mkcstub
mkproj "$tmp/repo-c" "git@github.com:me/repo-c.git"
claude_out() { # claude_out [VAR=value ...]: install repo-c as "cproj", claude target, no hermes or opencode
  env -u BACKROOM_DEVELOPER_MODEL -u BACKROOM_REVIEWER_MODEL -u TELEGRAM_BOT_TOKEN -u TELEGRAM_OWNER_ID \
    PATH="$tmp/cstub:/usr/bin:/bin" HOME="$tmp/chome" HERMES_HOME="$tmp/hc" SUPERPOWERS_DIR="$tmp/sp" \
    OPENCODE_INSTRUCTIONS="$tmp/instr-c.md" STUB_LOG="$tmp/clog" BACKROOM_REF=main "$@" \
    bash "$tmp/repo/install.sh" --project "$tmp/repo-c" --name cproj --target claude 2>&1
}
mkdir -p "$tmp/chome" "$tmp/hc/backroom/claude/plugin" # a plugin folder from an older install
out=$(claude_out); rc=$?
c="$tmp/hc/backroom/claude"
if [ "$rc" -eq 0 ]; then ok "claude target installs with no Hermes, token or owner id"; else bad "claude target installs with no Hermes, token or owner id: $out"; fi
if [ ! -d "$tmp/hc/profiles" ]; then ok "claude target creates no Hermes profiles"; else bad "claude target creates no Hermes profiles"; fi
if [ ! -e "$tmp/instr-c.md" ]; then ok "claude target leaves opencode alone"; else bad "claude target leaves opencode alone"; fi
for f in marketplace/backroom/.claude-plugin/plugin.json marketplace/backroom/skills/drawio/SKILL.md marketplace/backroom/skills/constraint-driven-development/SKILL.md; do
  if [ -s "$c/$f" ]; then ok "claude home has $f"; else bad "claude home has $f"; fi
done
m="$c/marketplace"; pl="$m/backroom"
for f in .claude-plugin/marketplace.json backroom/.claude-plugin/plugin.json backroom/skills/drawio/SKILL.md \
  backroom/skills/brainstorming/SKILL.md backroom/skills/writing-plans/SKILL.md; do
  if [ -s "$m/$f" ]; then ok "plugin has $f"; else bad "plugin has $f"; fi
done
grep -q '"name": *"backroom-local"' "$m/.claude-plugin/marketplace.json" && ok "marketplace is backroom-local" || bad "marketplace is backroom-local"
grep -Fq '"source":"./backroom"' "$m/.claude-plugin/marketplace.json" && ok "marketplace points at the plugin folder" || bad "marketplace points at the plugin folder"
# remove-claude-pm: the kit is the only Claude Code flow. No PM, no launcher, no push guard.
[ "$(ls "$pl/commands" | tr '\n' ' ')" = "build.md design.md e2e.md flow.md init.md plan.md review.md ship.md tend.md " ] \
  && ok "the plugin has exactly the nine kit commands" || bad "the plugin has exactly the nine kit commands: $(ls "$pl/commands")"
[ "$(ls "$pl/agents" | tr '\n' ' ')" = "backroom-kit-builder.md backroom-kit-reviewer.md " ] \
  && ok "the plugin has exactly the two kit subagents" || bad "the plugin has exactly the two kit subagents: $(ls "$pl/agents")"
for f in hooks bin/backroom-project backroom.conf; do
  if [ ! -e "$pl/$f" ]; then ok "the plugin has no $f"; else bad "the plugin has no $f"; fi
done
if [ "$(ls "$c")" = marketplace ]; then ok "the claude home holds only the marketplace"; else bad "the claude home holds only the marketplace: $(ls "$c")"; fi
if [ ! -e "$tmp/chome/.local/bin/backroom-claude" ]; then ok "no launcher is installed"; else bad "no launcher is installed"; fi
if ! grep -Eqi 'PM|developer' "$m/.claude-plugin/marketplace.json" "$pl/.claude-plugin/plugin.json"; then ok "the plugin descriptions name the kit"; else bad "the plugin descriptions name the kit"; fi
v=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$pl/.claude-plugin/plugin.json")
case "$v" in 1.0.0+*) ok "plugin version names the install commit ($v)" ;; *) bad "plugin version names the install commit ($v)" ;; esac
[ ! -e "$c/plugin" ] && ok "the old plugin folder is gone" || bad "the old plugin folder is gone"
[ -f "$pl/skills/brainstorming/.installed-by-backroom" ] && ok "a bundled superpowers skill is marked" || bad "a bundled superpowers skill is marked"
for f in commands/init.md commands/design.md commands/plan.md commands/flow.md commands/build.md commands/review.md commands/e2e.md commands/ship.md commands/tend.md \
  agents/backroom-kit-builder.md agents/backroom-kit-reviewer.md; do
  if [ -s "$pl/$f" ]; then ok "plugin has kit file $f"; else bad "plugin has kit file $f"; fi
done
for s in backroom-kit-design backroom-kit-plan backroom-kit-review backroom-kit-deslop e2e-creation spec-diagrams; do
  if [ -s "$pl/skills/$s/SKILL.md" ] && [ -f "$pl/skills/$s/.installed-by-backroom" ]; then ok "plugin has marked kit skill $s"; else bad "plugin has marked kit skill $s"; fi
done
[ -x "$pl/bin/backroom-kit-models" ] && [ -x "$pl/bin/backroom-kit-review" ] && [ -x "$pl/bin/backroom-kit-pr-wait" ] && ok "kit scripts are executable" || bad "kit scripts are executable"
cmp -s claude-plugin/commands/ship.md "$pl/commands/ship.md" && ok "kit commands are copied as they are" || bad "kit commands are copied as they are"
# A kit skill or command that clashes with another plugin name stops the install before any change.
kit_clash() { # kit_clash <ref> <path> <expected message>: a ref adding <path> stops the install
  git -C "$tmp/repo" checkout -q -b "$1" main
  mkdir -p "$tmp/repo/$(dirname "$2")"; printf -- '---\nname: x\ndescription: x\n---\n' > "$tmp/repo/$2"
  git -C "$tmp/repo" add -A; git_as -C "$tmp/repo" commit -qm "$1"
  git -C "$tmp/repo" checkout -q main
  local kout krc
  kout=$(claude_out BACKROOM_REF="$1" HERMES_HOME="$tmp/hk-$1"); krc=$?
  if [ "$krc" -ne 0 ] && printf '%s' "$kout" | grep -Fq "$3" && [ ! -e "$tmp/hk-$1/backroom/projects" ]; then
    ok "$2 stops the install before any change"; else bad "$2 stops the install before any change: $kout"; fi
}
kit_clash kitskill claude-plugin/skills/drawio/SKILL.md 'two skills would get the same plugin name, drawio'
kit_clash kitsp claude-plugin/skills/brainstorming/SKILL.md 'two skills would get the same plugin name, brainstorming'
if grep -Fxq "cproj $tmp/repo-c" "$tmp/hc/backroom/projects" && grep -Fxq 'cproj claude' "$tmp/hc/backroom/targets"; then ok "the project is registered as claude"; else bad "the project is registered as claude"; fi
if git -C "$tmp/repo-c" show-ref --verify --quiet refs/heads/dev; then ok "claude target creates dev"; else bad "claude target creates dev"; fi
if [ "$(git -C "$tmp/repo-c" rev-parse --abbrev-ref HEAD)" = dev ]; then ok "claude target puts the checkout on dev"; else bad "claude target puts the checkout on dev"; fi
if [ ! -e "$tmp/chome/.claude" ]; then ok "nothing is written to ~/.claude"; else bad "nothing is written to ~/.claude"; fi
if printf '%s' "$out" | grep -Fq 'run /backroom:init in Claude Code to start'; then ok "the summary says how to start a session"; else bad "the summary says how to start a session"; fi
if ! printf '%s' "$out" | grep -Fq 'gateway'; then ok "no gateway note for a claude-only install"; else bad "no gateway note for a claude-only install"; fi
# No flags: the saved claude target is kept and still needs no Hermes.
out=$(env -u BACKROOM_DEVELOPER_MODEL -u BACKROOM_REVIEWER_MODEL -u TELEGRAM_BOT_TOKEN -u TELEGRAM_OWNER_ID \
  PATH="$tmp/cstub:/usr/bin:/bin" HOME="$tmp/chome" HERMES_HOME="$tmp/hc" SUPERPOWERS_DIR="$tmp/sp" \
  OPENCODE_INSTRUCTIONS="$tmp/instr-c.md" STUB_LOG="$tmp/clog" BACKROOM_REF=main bash "$tmp/repo/install.sh" 2>&1); rc=$?
if [ "$rc" -eq 0 ] && [ "$(grep '^cproj ' "$tmp/hc/backroom/targets")" = "cproj claude" ] && [ ! -d "$tmp/hc/profiles" ]; then
  ok "install.sh with no flags keeps a claude project"; else bad "install.sh with no flags keeps a claude project: $out"; fi
out=$(claude_out SUPERPOWERS_DIR="$tmp/sp-noclaude" HERMES_HOME="$tmp/hc3"); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'no .claude-plugin/plugin.json' && [ ! -e "$tmp/hc3/backroom/projects" ]; then
  ok "a fork with no Claude Code manifest stops the claude target"; else bad "a fork with no Claude Code manifest stops the claude target"; fi
out=$(claude_out STUB_CLAUDE_LOGGED_IN=false HERMES_HOME="$tmp/hc4"); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'claude auth login' && [ ! -e "$tmp/hc4/backroom/projects" ]; then ok "claude not logged in stops"; else bad "claude not logged in stops"; fi
rm "$tmp/cstub/claude"
out=$(claude_out HERMES_HOME="$tmp/hc2"); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'claude is not installed' && [ ! -e "$tmp/hc2/backroom/projects" ]; then ok "no claude stops before any change"; else bad "no claude stops before any change"; fi

# A claude-target project whose checkout is off dev with uncommitted work is refused before any change.
mkcstub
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

# global-install: --global puts the plugin into Claude Code for every repo, with `claude plugin` commands
mkcstub
cname=cproj; crepo="$tmp/repo-c"; ctarget=claude
scope_env() { # scope_env <home> [VAR=value ...] <command...>: run in the sandbox, logs reset
  local h=$1; shift
  : > "$tmp/clog"; : > "$tmp/cpwd"
  env -u BACKROOM_DEVELOPER_MODEL -u BACKROOM_REVIEWER_MODEL -u TELEGRAM_BOT_TOKEN -u TELEGRAM_OWNER_ID \
    PATH="$tmp/cstub:/usr/bin:/bin" HOME="$tmp/chome" HERMES_HOME="$h" SUPERPOWERS_DIR="$tmp/sp" \
    OPENCODE_INSTRUCTIONS="$tmp/instr-c.md" STUB_LOG="$tmp/clog" STUB_PWD_LOG="$tmp/cpwd" BACKROOM_REF=main "$@" 2>&1
}
global_out() { scope_env "$1" "${@:2}" bash "$tmp/repo/install.sh" --global; } # global_out <home> [VAR=value ...]
proj_out() { scope_env "$1" "${@:2}" bash "$tmp/repo/install.sh" --project "$crepo" --name "$cname" --target "$ctarget"; }
scope_all() { scope_env "$1" "${@:2}" bash "$tmp/repo/install.sh"; } # scope_all <home> [VAR=value ...]: no flags
plist() { printf '  ❯ backroom@backroom-local\n    Version: 1.0.0+abc\n    Read from: /x\n    Scope: %s\n    Status: ✔ enabled\n' "$1"; }
pcount() { grep -Ec "^claude plugin (install|update) backroom@backroom-local --scope $1\$" "$tmp/clog"; } # pcount <scope>
mkt="$tmp/hg1/backroom/claude/marketplace"

# 1. --global with an empty home: user scope, run from the home folder, no project
out=$(global_out "$tmp/hg1"); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq "claude plugin marketplace add $mkt --scope user" "$tmp/clog" \
  && grep -Fxq 'claude plugin install backroom@backroom-local --scope user' "$tmp/clog" \
  && [ "$(grep -v '^$' "$tmp/cpwd" | sort -u)" = "$tmp/chome" ]; then
  ok "--global adds the marketplace and installs the plugin at user scope, from the home folder"
else bad "--global adds the marketplace and installs the plugin at user scope, from the home folder: $out"; fi
[ "$(cat "$tmp/hg1/backroom/claude-global" 2>/dev/null)" = user ] && ok "--global writes the marker" || bad "--global writes the marker"
[ ! -e "$tmp/hg1/backroom/projects" ] && [ ! -e "$tmp/hg1/profiles" ] && ok "--global registers no project and creates no profile" \
  || bad "--global registers no project and creates no profile"
[ -s "$mkt/backroom/commands/init.md" ] && ok "--global builds the marketplace with the kit" || bad "--global builds the marketplace with the kit"
printf '%s' "$out" | grep -Fq 'Installed' && printf '%s' "$out" | grep -Fq 'Claude Code plugin installed for every repo' \
  && ok "--global says it is installed for every repo" || bad "--global says it is installed for every repo: $out"
[ ! -e "$tmp/chome/.claude" ] && ok "--global writes nothing into ~/.claude" || bad "--global writes nothing into ~/.claude"
[ ! -e "$tmp/instr-c.md" ] && ok "--global leaves opencode alone" || bad "--global leaves opencode alone"
# 2. again, with the plugin and marketplace known: update
out=$(global_out "$tmp/hg1" STUB_MKT_LIST=backroom-local "STUB_PLUGIN_LIST=$(plist user)"); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq 'claude plugin marketplace update backroom-local' "$tmp/clog" \
  && grep -Fxq 'claude plugin update backroom@backroom-local --scope user' "$tmp/clog" && ! grep -Fq 'marketplace add' "$tmp/clog" \
  && ! grep -Fq 'plugin install' "$tmp/clog"; then
  ok "a known marketplace and an installed plugin are updated"
else bad "a known marketplace and an installed plugin are updated: $out"; fi
# 2b. installed at another scope only: install, not update
out=$(global_out "$tmp/hg1" STUB_MKT_LIST=backroom-local "STUB_PLUGIN_LIST=$(plist local)"); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq 'claude plugin install backroom@backroom-local --scope user' "$tmp/clog" && ! grep -Fq 'plugin update' "$tmp/clog"; then
  ok "a plugin installed at another scope is installed here"
else bad "a plugin installed at another scope is installed here: $out"; fi
# 3. --global with any other option stops before any change
for a in "--project $crepo --name y" "--migrate" "--target claude"; do
  # shellcheck disable=SC2086 # the options are split on purpose
  out=$(scope_env "$tmp/hg3" bash "$tmp/repo/install.sh" --global $a); rc=$?
  if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq -- '--global takes no other option' && [ ! -e "$tmp/hg3" ]; then
    ok "--global $a stops before any change"
  else bad "--global $a stops before any change: $out"; fi
done
out=$(scope_env "$tmp/hg3" bash "$tmp/repo/install.sh" --migrate --global); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq -- '--global takes no other option' && [ ! -e "$tmp/hg3" ]; then
  ok "--migrate --global stops before any change"
  else bad "--migrate --global stops before any change: $out"; fi
# 3b. an option given with an empty value still counts, in either order
for args in "--global|--target|" "--target||--global" "--global|--project||--name|" "--project||--name||--global"; do
  IFS='|' read -r -a argv <<< "$args|"
  out=$(scope_env "$tmp/hg3" bash "$tmp/repo/install.sh" "${argv[@]}"); rc=$?
  if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq -- '--global takes no other option' && [ ! -e "$tmp/hg3" ]; then
    ok "${argv[*]} (empty values) stops before any change"
  else bad "${argv[*]} (empty values) stops before any change: $out"; fi
done
# 4. claude not logged in: stop, no marker
out=$(global_out "$tmp/hg4" STUB_CLAUDE_LOGGED_IN=false); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'claude auth login' && [ ! -e "$tmp/hg4/backroom/claude-global" ]; then
  ok "--global with claude logged out stops before the marker"
else bad "--global with claude logged out stops before the marker: $out"; fi
# 5. a failed claude plugin command stops the installer
out=$(global_out "$tmp/hg6" STUB_PLUGIN_FAIL=3); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'claude plugin install' && printf '%s' "$out" | grep -Fq 'boom from claude plugin'; then
  ok "a failed claude plugin command stops the installer"
else bad "a failed claude plugin command stops the installer: $out"; fi
# 5b. every claude plugin command, listings included, stops the installer with its output and the step
# (a failed listing must not read as an empty one: later add/install commands succeed in the stub)
for f in 'plugin list' 'plugin marketplace list' 'plugin marketplace add' 'plugin marketplace update' 'plugin update'; do
  out=$(global_out "$tmp/hg6b" STUB_FAIL_ON="$f" STUB_MKT_LIST=backroom-local "STUB_PLUGIN_LIST=$(plist user)"); rc=$?
  case "$f" in 'plugin marketplace add') # needs an unknown marketplace to reach add
    out=$(global_out "$tmp/hg6b" STUB_FAIL_ON="$f"); rc=$? ;;
  esac
  if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq "claude $f" && printf '%s' "$out" | grep -Fq 'boom from claude plugin' \
    && ! printf '%s' "$out" | grep -Fq 'Claude Code plugin backroom'; then
    ok "a failed '$f' stops the installer with its output"
  else bad "a failed '$f' stops the installer with its output: $out"; fi
done

# global-install: no flags refreshes the global install; a repo install only without it
# 6. marker, empty registry, no flags: the global plugin is refreshed
out=$(scope_all "$tmp/hg1"); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq 'claude plugin install backroom@backroom-local --scope user' "$tmp/clog" \
  && ! printf '%s' "$out" | grep -Fq 'no projects installed'; then
  ok "install.sh with no flags refreshes the global install with no project"
else bad "install.sh with no flags refreshes the global install with no project: $out"; fi
# 7. no marker, empty registry: stop, and the action names --global
out=$(scope_all "$tmp/hg7"); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq 'no projects installed' && printf '%s' "$out" | grep -Fq 'install.sh --global'; then
  ok "no project and no global install stops, naming --global"
else bad "no project and no global install stops, naming --global: $out"; fi
# 8. no marker: a claude project gets a repo (local scope) install, run from the repo
out=$(proj_out "$tmp/hr1"); rc=$?
if [ "$rc" -eq 0 ] && grep -Fxq "claude plugin marketplace add $tmp/hr1/backroom/claude/marketplace --scope local" "$tmp/clog" \
  && grep -Fxq 'claude plugin install backroom@backroom-local --scope local' "$tmp/clog" && ! grep -Fq -- '--scope user' "$tmp/clog" \
  && [ "$(grep -v '^$' "$tmp/cpwd" | sort -u)" = "$tmp/repo-c" ]; then
  ok "without a global install a claude project gets a local-scope install, run from the repo"
else bad "without a global install a claude project gets a local-scope install, run from the repo: $out"; fi
# The owner's global git ignore must not hide a missing rule: look with a clean HOME.
if [ -f "$tmp/repo-c/.claude/settings.local.json" ] \
  && HOME="$tmp/chome" XDG_CONFIG_HOME="$tmp/chome/.config" git -C "$tmp/repo-c" check-ignore -q .claude/settings.local.json; then
  ok "the repo's .claude/settings.local.json is ignored by git"
else bad "the repo's .claude/settings.local.json is ignored by git"; fi
rm -rf "$tmp/repo-c/.claude"
# 9. marker: the same project gets no repo install, and the global one is refreshed once
out=$(proj_out "$tmp/hg1"); rc=$?
if [ "$rc" -eq 0 ] && ! grep -Fq -- '--scope local' "$tmp/clog" && printf '%s' "$out" | grep -Fq 'plugin: global install covers cproj' \
  && [ "$(pcount user)" = 1 ]; then
  ok "with a global install a claude project gets no repo install"
else bad "with a global install a claude project gets no repo install: $out"; fi
[ ! -e "$tmp/repo-c/.claude" ] && ok "with a global install the repo gets no .claude" || bad "with a global install the repo gets no .claude"
# 10. marker and two claude projects, no flags: one user install per run
mkproj "$tmp/repo-c3" "git@github.com:me/repo-c3.git"
cname=cproj3; crepo="$tmp/repo-c3"
proj_out "$tmp/hg1" >/dev/null
cname=cproj; crepo="$tmp/repo-c"
out=$(scope_all "$tmp/hg1"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(pcount user)" = 1 ] && ! grep -Fq -- '--scope local' "$tmp/clog" \
  && printf '%s' "$out" | grep -Fq 'plugin: global install covers cproj3'; then
  ok "two claude projects make one user install per run"
else bad "two claude projects make one user install per run: $out"; fi
# 11. a hermes project runs no claude plugin command, even with a global install
cp "$tmp/cstub/claude" "$tmp/stub/claude"
mkdir -p "$tmp/h/backroom"; echo user > "$tmp/h/backroom/claude-global"
: > "$tmp/log"
out=$(raw_out -- --project "$tmp/repo-proj" --name backroom --target hermes); rc=$?
if [ "$rc" -eq 0 ] && ! grep -q '^claude plugin' "$tmp/log"; then
  ok "a hermes project runs no claude plugin command"
else bad "a hermes project runs no claude plugin command: $out"; fi
rm -f "$tmp/stub/claude" "$tmp/h/backroom/claude-global"

# global-install: --claude-scope is gone; a saved scope is migrated
# 12. --claude-scope stops before any change, alone or with a project
for a in "--claude-scope user" "--project $crepo --name cproj --target claude --claude-scope user" "--claude-scope"; do
  # shellcheck disable=SC2086 # the options are split on purpose
  out=$(scope_env "$tmp/hm0" bash "$tmp/repo/install.sh" $a); rc=$?
  if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Fq -- '--claude-scope was removed' \
    && printf '%s' "$out" | grep -Fq 'Use install.sh --global for every repo' && [ ! -e "$tmp/hm0" ]; then
    ok "$a stops before any change"
  else bad "$a stops before any change: $out"; fi
done
mkscopes() { # mkscopes <home> <scope line>: cproj registered as claude, with an old saved scope
  mkdir -p "$1/backroom"
  printf 'cproj %s\n' "$tmp/repo-c" > "$1/backroom/projects"
  echo 'cproj claude' > "$1/backroom/targets"
  printf '%s\n' "$2" > "$1/backroom/claude-scopes"
}
# 13. a saved user scope becomes the global install: the plugin is updated, not installed again
mkscopes "$tmp/hm1" 'cproj user'
out=$(scope_all "$tmp/hm1" STUB_MKT_LIST=backroom-local "STUB_PLUGIN_LIST=$(plist user)"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$tmp/hm1/backroom/claude-global" 2>/dev/null)" = user ] && [ ! -e "$tmp/hm1/backroom/claude-scopes" ] \
  && grep -Fxq 'claude plugin update backroom@backroom-local --scope user' "$tmp/clog" \
  && ! grep -Fq 'plugin install' "$tmp/clog" && ! grep -Fq -- '--scope local' "$tmp/clog"; then
  ok "a saved user scope becomes the global install"
else bad "a saved user scope becomes the global install: $out"; fi
# 14. a saved repo or none scope becomes a repo install
for s in repo none; do
  mkscopes "$tmp/hm-$s" "cproj $s"
  out=$(scope_all "$tmp/hm-$s"); rc=$?
  if [ "$rc" -eq 0 ] && [ ! -e "$tmp/hm-$s/backroom/claude-global" ] && [ ! -e "$tmp/hm-$s/backroom/claude-scopes" ] \
    && grep -Fxq 'claude plugin install backroom@backroom-local --scope local' "$tmp/clog" && ! grep -Fq -- '--scope user' "$tmp/clog"; then
    ok "a saved $s scope becomes a repo install"
  else bad "a saved $s scope becomes a repo install: $out"; fi
  rm -rf "$tmp/repo-c/.claude"
done

# remove-claude-pm: an upgrade clears the old PM session's files, and only Backroom's own launcher
old_pm() { # old_pm <home>: the files an install with the Claude Code PM left behind
  local o="$1/backroom/claude" b="$tmp/chome/.local/bin"
  mkdir -p "$o/marketplace/backroom/commands" "$o/marketplace/backroom/hooks" "$b"
  for f in pm.md session-settings.json settings.json superpowers-dir backroom-home \
    marketplace/backroom/commands/pm.md marketplace/backroom/hooks/push-guard marketplace/backroom/backroom.conf; do echo old > "$o/$f"; done
  printf '#!/usr/bin/env bash\n# Starts a Backroom Claude Code session in a project repo, or (--open-pr)\n' > "$b/backroom-claude"
}
launcher="$tmp/chome/.local/bin/backroom-claude"
clean_home() { # clean_home <home>: nothing of the PM is left, and the kit is there
  [ "$(ls "$1/backroom/claude")" = marketplace ] && [ ! -e "$launcher" ] \
    && [ ! -e "$1/backroom/claude/marketplace/backroom/commands/pm.md" ] && [ ! -e "$1/backroom/claude/marketplace/backroom/hooks" ] \
    && [ ! -e "$1/backroom/claude/marketplace/backroom/backroom.conf" ] && [ -s "$1/backroom/claude/marketplace/backroom/commands/init.md" ]
}
old_pm "$tmp/hu1"
out=$(global_out "$tmp/hu1"); rc=$?
if [ "$rc" -eq 0 ] && clean_home "$tmp/hu1"; then ok "a global upgrade clears the old PM"; else bad "a global upgrade clears the old PM: $out"; fi
out=$(global_out "$tmp/hu1"); rc=$?
if [ "$rc" -eq 0 ] && clean_home "$tmp/hu1" && ! printf '%s' "$out" | grep -Fq 'removed'; then
  ok "a second run has nothing left to clear"; else bad "a second run has nothing left to clear: $out"; fi
old_pm "$tmp/hu2"
out=$(proj_out "$tmp/hu2"); rc=$?
if [ "$rc" -eq 0 ] && clean_home "$tmp/hu2"; then ok "a claude project's upgrade clears the old PM"; else bad "a claude project's upgrade clears the old PM: $out"; fi
rm -rf "$tmp/repo-c/.claude"
echo 'my own script' > "$launcher"
out=$(global_out "$tmp/hu1"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$launcher")" = 'my own script' ] && printf '%s' "$out" | grep -Fq "left alone, $launcher is not Backroom's"; then
  ok "a backroom-claude that is not Backroom's is left alone"; else bad "a backroom-claude that is not Backroom's is left alone: $out"; fi
rm -f "$launcher"

exit "$fail"
