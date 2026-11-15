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
# With no token given, keep the bot token the pm already has, so the PM can
# reinstall after a promotion without reading its .env. Never printed.
if [ -z "${TELEGRAM_BOT_TOKEN:-}" ] && [ -f "$H/profiles/pm/.env" ]; then
  TELEGRAM_BOT_TOKEN=$(grep '^TELEGRAM_BOT_TOKEN=' "$H/profiles/pm/.env" | tail -n 1 | cut -d= -f2-) || true
fi
: "${TELEGRAM_BOT_TOKEN:?set TELEGRAM_BOT_TOKEN (from @BotFather)}"
: "${TELEGRAM_OWNER_ID:?set TELEGRAM_OWNER_ID (your numeric Telegram user ID)}"

# Output. Colour only on a terminal, and never when NO_COLOR is set.
if [ -t 1 ] && [ -z "${NO_COLOR+x}" ]; then
  bold=$(printf '\033[1m'); dim=$(printf '\033[2m'); green=$(printf '\033[32m')
  red=$(printf '\033[31m'); cyan=$(printf '\033[36m'); off=$(printf '\033[0m')
else
  bold=''; dim=''; green=''; red=''; cyan=''; off=''
fi
current=''
finished=0
step() { current="$1"; printf '\n%s%s%s\n' "$bold$cyan" "$1" "$off"; } # step "<n>/7 <title>"
did() { printf '  %s✓%s %s\n' "$green" "$off" "$1"; }
quiet() { # quiet <command...>: show the command's output only if it fails
  local out rc
  out=$("$@" 2>&1) || { rc=$?; printf '%s\n' "$out" >&2; return "$rc"; }
}
on_exit() {
  [ "$finished" -eq 1 ] && return
  if [ -z "$current" ]; then
    printf '\n%s✗ Not installed.%s Nothing was changed.\n' "$red$bold" "$off" >&2
  else
    printf '\n%s✗ Stopped at: %s%s\n' "$red$bold" "$current" "$off" >&2
    echo "  Earlier steps are done. Fix the error above and run install.sh again." >&2
  fi
}
trap on_exit EXIT

printf '%sBackroom installer%s\n' "$bold" "$off"
printf '  %srepo%s    %s (%s)\n' "$dim" "$off" "$REPO" "$REF"
printf '  %shermes%s  %s\n' "$dim" "$off" "$H"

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

step "1/7 profiles"
for p in pm developer reviewer; do
  if [ -d "$H/profiles/$p" ]; then
    note=updated
  else
    quiet hermes profile create "$p" --clone-from default --no-alias
    note=created
  fi
  from_ref "profiles/$p/SOUL.md" > "$H/profiles/$p/SOUL.md"
  did "$p ($note)"
done

step "2/7 developer runner"
mkdir -p "$H/profiles/developer/bin"
from_ref bin/run-opencode.sh > "$H/profiles/developer/bin/run-opencode.sh"
chmod +x "$H/profiles/developer/bin/run-opencode.sh"
did "bin/run-opencode.sh"

step "3/7 only pm may have Telegram"
for p in developer reviewer; do
  f="$H/profiles/$p/.env"
  if [ -f "$f" ] && grep -q '^TELEGRAM_' "$f"; then
    tmp=$(mktemp)
    grep -v '^TELEGRAM_' "$f" > "$tmp" || true
    cat "$tmp" > "$f"
    rm -f "$tmp"
    did "$p: Telegram settings removed"
  else
    did "$p: none"
  fi
done

step "4/7 settings"
quiet hermes -p reviewer config set model.default gpt-6.1-sol
did "reviewer model gpt-6.1-sol"
quiet hermes -p pm config set agent.clarify_timeout 180
quiet hermes -p pm config set kanban.auto_subscribe_on_create false
quiet hermes -p pm tools enable kanban --platform telegram
did "pm question timeout and kanban tools"
# The gateway serves several profiles, so a profile's .env never reaches its
# shell. This forwards these two names, and nothing else, from the pm's .env.
quiet hermes -p pm config set terminal.env_passthrough '[BACKROOM_REPO, BACKROOM_OWNER_CHAT_ID]'
did "pm shell gets BACKROOM_REPO and BACKROOM_OWNER_CHAT_ID"
# Hermes would otherwise let each agent rewrite its own skills after a turn,
# so the live profiles would drift from what main installs.
for p in pm developer reviewer; do
  quiet hermes -p "$p" config set auxiliary.background_review.enabled false
done
did "self-improvement off for pm, developer and reviewer"
# One dispatcher works every board on this machine. It runs in the default
# profile's gateway and reads these three from the default profile, so they
# go there and apply to every board, not only backroom.
quiet hermes -p default config set kanban.auto_decompose false
quiet hermes -p default config set kanban.max_in_progress 2
quiet hermes -p default config set kanban.failure_limit 2
did "default profile: board limits (2 running, 2 failures, no auto-decompose)"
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
did "pm Telegram bot, locked to user $TELEGRAM_OWNER_ID"

step "5/7 pm skills"
mkdir -p "$H/profiles/pm/skills"
for s in brainstorming writing-plans; do
  rm -rf "$H/profiles/pm/skills/$s"
  cp -R "$SUPERPOWERS/skills/$s" "$H/profiles/pm/skills/$s"
  did "$s"
done

step "6/7 board and dev branch"
# The slug is the first column; a board whose display name is "backroom" must not match.
hermes kanban boards list | grep -qE '^[^[:alnum:]]*backroom([[:space:]]|$)' \
  || quiet hermes kanban boards create backroom --name Backroom
did "board backroom"
quiet hermes kanban boards set-default-workdir backroom "$REPO"
git -C "$REPO" show-ref --verify --quiet refs/heads/dev || git -C "$REPO" branch dev "$REF"
[ "$(git -C "$REPO" rev-parse --abbrev-ref HEAD)" = dev ] || quiet git -C "$REPO" checkout dev
did "repo checkout on dev"

step "7/7 opencode headless exception"
# shortcut: an existing block is left as it is; delete it by hand to refresh it.
if grep -q 'BACKROOM_HEADLESS_START' "$INSTR"; then
  did "already in $INSTR"
else
  printf '\n' >> "$INSTR"
  from_ref opencode/headless-exception.md >> "$INSTR"
  did "added to $INSTR"
fi

finished=1
printf '\n%s✓ Installed.%s The default gateway serves the PM. Restart it to load the settings:\n' "$green$bold" "$off"
echo "  hermes -p default gateway restart"
printf '%s  If it is not installed yet: hermes -p default gateway install && hermes -p default gateway start%s\n' "$dim" "$off"
printf '%s  Check the install with: bash tests/check_install.sh%s\n' "$dim" "$off"
