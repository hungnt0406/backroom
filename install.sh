#!/usr/bin/env bash
# Installs or updates the three Backroom profiles in Hermes. Safe to run again.
# Reads repo files from the `main` branch (override with BACKROOM_REF), so a
# change the agents make on `dev` goes live only after the owner promotes it.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
REF="${BACKROOM_REF:-main}"
H="${HERMES_HOME:-$HOME/.hermes}"
SUPERPOWERS="${SUPERPOWERS_DIR:-$HOME/superpowers-fork}"
INSTR="${OPENCODE_INSTRUCTIONS:-$HOME/.config/opencode/instructions.md}"
: "${TELEGRAM_BOT_TOKEN:?set TELEGRAM_BOT_TOKEN (from @BotFather)}"
: "${TELEGRAM_OWNER_ID:?set TELEGRAM_OWNER_ID (your numeric Telegram user ID)}"

from_ref() { git -C "$REPO" show "$REF:$1"; }

# Check every source before changing anything, so that a wrong ref or a
# missing skills folder cannot leave a half-written install.
for f in profiles/pm/SOUL.md profiles/developer/SOUL.md profiles/reviewer/SOUL.md \
  bin/run-opencode.sh opencode/headless-exception.md; do
  git -C "$REPO" cat-file -e "$REF:$f" || { echo "install.sh: $REF has no $f" >&2; exit 1; }
done
for s in brainstorming writing-plans; do
  [ -f "$SUPERPOWERS/skills/$s/SKILL.md" ] || { echo "install.sh: no $s skill in $SUPERPOWERS/skills" >&2; exit 1; }
done

set_env() { # set_env <file> <KEY> <value>: replace or append KEY=value
  local file=$1 key=$2 value=$3 tmp
  touch "$file"
  chmod 600 "$file"
  tmp=$(mktemp)
  grep -v "^$key=" "$file" > "$tmp" || true
  printf '%s=%s\n' "$key" "$value" >> "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp"
}

echo "1/7 profiles"
for p in pm developer reviewer; do
  [ -d "$H/profiles/$p" ] || hermes profile create "$p" --clone-from default --no-alias
  from_ref "profiles/$p/SOUL.md" > "$H/profiles/$p/SOUL.md"
done

echo "2/7 developer runner"
mkdir -p "$H/profiles/developer/bin"
from_ref bin/run-opencode.sh > "$H/profiles/developer/bin/run-opencode.sh"
chmod +x "$H/profiles/developer/bin/run-opencode.sh"

echo "3/7 only pm may have Telegram"
for p in developer reviewer; do
  f="$H/profiles/$p/.env"
  if [ -f "$f" ] && grep -q '^TELEGRAM_' "$f"; then
    tmp=$(mktemp)
    grep -v '^TELEGRAM_' "$f" > "$tmp" || true
    cat "$tmp" > "$f"
    rm -f "$tmp"
  fi
done

echo "4/7 settings"
hermes -p reviewer config set model.default gpt-6.1-sol
hermes -p pm config set agent.clarify_timeout 180
hermes -p pm config set kanban.auto_subscribe_on_create false
hermes -p pm config set kanban.auto_decompose false
hermes -p pm config set kanban.max_in_progress 2
hermes -p pm config set kanban.failure_limit 2
hermes -p pm tools enable kanban --platform telegram
pm_env="$H/profiles/pm/.env"
set_env "$pm_env" TELEGRAM_BOT_TOKEN "$TELEGRAM_BOT_TOKEN"
set_env "$pm_env" TELEGRAM_ALLOWED_USERS "$TELEGRAM_OWNER_ID"
# Hermes lets everyone in when this is true, whatever the list above says.
set_env "$pm_env" TELEGRAM_ALLOW_ALL_USERS false
set_env "$pm_env" HERMES_KANBAN_BOARD backroom
set_env "$pm_env" BACKROOM_REPO "$REPO"
# Hermes hides TELEGRAM_* from commands the agent runs, so the PM gets the
# owner's chat id under a name of our own.
set_env "$pm_env" BACKROOM_OWNER_CHAT_ID "$TELEGRAM_OWNER_ID"

echo "5/7 pm skills"
mkdir -p "$H/profiles/pm/skills"
for s in brainstorming writing-plans; do
  rm -rf "$H/profiles/pm/skills/$s"
  cp -R "$SUPERPOWERS/skills/$s" "$H/profiles/pm/skills/$s"
done

echo "6/7 board and dev branch"
hermes kanban boards list | grep -qE '(^|[[:space:]])backroom([[:space:]]|$)' || hermes kanban boards create backroom --name Backroom
hermes kanban boards set-default-workdir backroom "$REPO"
git -C "$REPO" show-ref --verify --quiet refs/heads/dev || git -C "$REPO" branch dev "$REF"
[ "$(git -C "$REPO" rev-parse --abbrev-ref HEAD)" = dev ] || git -C "$REPO" checkout dev

echo "7/7 opencode headless exception"
# shortcut: an existing block is left as it is; delete it by hand to refresh it.
if ! grep -q 'BACKROOM_HEADLESS_START' "$INSTR"; then
  printf '\n' >> "$INSTR"
  from_ref opencode/headless-exception.md >> "$INSTR"
fi

echo "Installed. Start the PM's gateway with:"
echo "  hermes -p pm gateway install && hermes -p pm gateway start"
