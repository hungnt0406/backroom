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

mkdir "$tmp/repo" "$tmp/stub" "$tmp/h"
cp -R install.sh profiles bin opencode "$tmp/repo/"
git -C "$tmp/repo" init -q -b main
git -C "$tmp/repo" add -A
git -C "$tmp/repo" -c user.name=test -c user.email=test@example.invalid commit -qm init
for s in brainstorming writing-plans; do
  mkdir -p "$tmp/sp/skills/$s"
  echo "# $s" > "$tmp/sp/skills/$s/SKILL.md"
done
echo "existing instructions" > "$tmp/instr.md"

cat > "$tmp/stub/hermes" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "$STUB_LOG"
case "$*" in
  "profile create "*) mkdir -p "$HERMES_HOME/profiles/$3" ;;
  "kanban boards list") cat "$STUB_BOARDS" 2>/dev/null ;;
  "kanban boards create "*) echo "    $4    Backroom    (empty)" >> "$STUB_BOARDS" ;;
  "kanban boards set-default-workdir "*) [ -z "${STUB_FAIL:-}" ] || { echo "boom from hermes"; exit 37; } ;;
esac
exit 0
EOF
chmod +x "$tmp/stub/hermes"

install_out() { # install_out [VAR=value ...]: run the sandboxed installer
  env PATH="$tmp/stub:$PATH" HERMES_HOME="$tmp/h" SUPERPOWERS_DIR="$tmp/sp" \
    OPENCODE_INSTRUCTIONS="$tmp/instr.md" STUB_LOG="$tmp/log" STUB_BOARDS="$tmp/boards" \
    TELEGRAM_BOT_TOKEN=fake-token TELEGRAM_OWNER_ID=12345 BACKROOM_REF=main "$@" \
    bash "$tmp/repo/install.sh" 2>&1
}
install() { install_out "$@" >/dev/null; }
pm="$tmp/h/profiles/pm"

# A profile that already lets everyone in, and a board with a similar name.
mkdir -p "$pm"
echo "TELEGRAM_ALLOW_ALL_USERS=true" > "$pm/.env"
echo "    backroom-old    Old    (empty)" > "$tmp/boards"
echo "    other    backroom    (empty)" >> "$tmp/boards"

out=$(install_out); rc=$?
if [ "$rc" -eq 0 ]; then ok "first install exits 0"; else bad "first install exits 0"; fi
if printf '%s\n' "$out" | grep -q '7/7' && printf '%s\n' "$out" | grep -q 'Installed'; then
  ok "output shows all seven steps and the result"
else
  bad "output shows all seven steps and the result"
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
  if grep -Fxq -- "-p default config set $setting" "$tmp/log" && ! grep -Fq -- "-p pm config set $setting" "$tmp/log"; then
    ok "default gets $setting"
  else
    bad "default gets $setting"
  fi
done
for setting in 'agent.clarify_timeout 180' 'kanban.auto_subscribe_on_create false'; do
  if grep -Fxq -- "-p pm config set $setting" "$tmp/log"; then ok "pm gets $setting"; else bad "pm gets $setting"; fi
done
# The pm's shell gets its two variables by name, never by reading .env.
if grep -Fxq -- "-p pm config set terminal.env_passthrough [BACKROOM_REPO, BACKROOM_OWNER_CHAT_ID]" "$tmp/log"; then
  ok "pm shell is given BACKROOM_REPO and BACKROOM_OWNER_CHAT_ID"
else
  bad "pm shell is given BACKROOM_REPO and BACKROOM_OWNER_CHAT_ID"
fi
# No profile rewrites its own skills.
for p in pm developer reviewer; do
  if grep -Fxq -- "-p $p config set auxiliary.background_review.enabled false" "$tmp/log"; then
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
  if cmp -s "profiles/$p/SOUL.md" "$tmp/h/profiles/$p/SOUL.md"; then
    ok "$p SOUL.md is installed"
  else
    bad "$p SOUL.md is installed"
  fi
done
if [ -x "$tmp/h/profiles/developer/bin/run-opencode.sh" ]; then ok "runner is executable"; else bad "runner is executable"; fi
for line in TELEGRAM_BOT_TOKEN=fake-token TELEGRAM_ALLOWED_USERS=12345 \
  BACKROOM_OWNER_CHAT_ID=12345 HERMES_KANBAN_BOARD=backroom "BACKROOM_REPO=$tmp/repo" \
  TELEGRAM_ALLOW_ALL_USERS=false; do
  if grep -Fxq -- "$line" "$pm/.env"; then ok "pm .env has ${line%%=*}"; else bad "pm .env has $line"; fi
done
if grep -q '^TELEGRAM_ALLOW_ALL_USERS=true' "$pm/.env"; then bad "allow-all is switched off"; else ok "allow-all is switched off"; fi
if [ "$(ls -l "$pm/.env" | cut -c1-10)" = "-rw-------" ]; then ok "pm .env is private"; else bad "pm .env is private"; fi
if grep -q '^kanban boards create backroom ' "$tmp/log"; then
  ok "a similarly named board does not count as backroom"
else
  bad "a similarly named board does not count as backroom"
fi
if [ "$(git -C "$tmp/repo" rev-parse --abbrev-ref HEAD)" = dev ]; then ok "repo is on dev"; else bad "repo is on dev"; fi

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
if [ "$rc" -eq 37 ] && printf '%s' "$out" | grep -q 'Stopped at: 6/7' && printf '%s' "$out" | grep -q 'boom from hermes'; then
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
if install SUPERPOWERS_DIR="$tmp/nowhere"; then bad "a missing skills folder fails"; else ok "a missing skills folder fails"; fi
if [ -f "$pm/skills/brainstorming/SKILL.md" ]; then
  ok "a missing skills folder leaves the skills alone"
else
  bad "a missing skills folder leaves the skills alone"
fi

exit "$fail"
