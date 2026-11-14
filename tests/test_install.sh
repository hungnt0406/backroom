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
esac
exit 0
EOF
chmod +x "$tmp/stub/hermes"

install() { # install [VAR=value ...]: run the sandboxed installer
  env PATH="$tmp/stub:$PATH" HERMES_HOME="$tmp/h" SUPERPOWERS_DIR="$tmp/sp" \
    OPENCODE_INSTRUCTIONS="$tmp/instr.md" STUB_LOG="$tmp/log" STUB_BOARDS="$tmp/boards" \
    TELEGRAM_BOT_TOKEN=fake-token TELEGRAM_OWNER_ID=12345 BACKROOM_REF=main "$@" \
    bash "$tmp/repo/install.sh" >/dev/null 2>&1
}
pm="$tmp/h/profiles/pm"

# A profile that already lets everyone in, and a board with a similar name.
mkdir -p "$pm"
echo "TELEGRAM_ALLOW_ALL_USERS=true" > "$pm/.env"
echo "    backroom-old    Old    (empty)" > "$tmp/boards"

if install; then ok "first install exits 0"; else bad "first install exits 0"; fi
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

# Bad inputs must fail before anything installed is touched.
if install BACKROOM_REF=no-such-ref; then bad "a missing ref fails"; else ok "a missing ref fails"; fi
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
