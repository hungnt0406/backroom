#!/usr/bin/env bash
# Installs or updates the three Backroom profiles in Hermes. Safe to run again.
# Reads repo files from the `main` branch (override with BACKROOM_REF), so a
# change the agents make on `dev` goes live only after the owner promotes it.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
REF="${BACKROOM_REF:-main}"
H="${HERMES_HOME:-$HOME/.hermes}"
SUPERPOWERS="${SUPERPOWERS_DIR:-$HOME/superpowers-fork}"
# The headless section goes in one file: OPENCODE_INSTRUCTIONS, else the
# instructions.md that already has it, else opencode's global AGENTS.md.
OC="${OPENCODE_HOME:-$HOME/.config/opencode}"
if [ -n "${OPENCODE_INSTRUCTIONS:-}" ]; then INSTR=$OPENCODE_INSTRUCTIONS
elif grep -qs 'BACKROOM_HEADLESS_START' "$OC/instructions.md"; then INSTR="$OC/instructions.md"
else INSTR="$OC/AGENTS.md"
fi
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
step() { current="$1"; printf '\n%s%s%s\n' "$bold$cyan" "$1" "$off"; } # step "<n>/9 <title>"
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

# Every stop ends with this one line, so a person or an agent reads one cause
# and one action. Phases 1 and 2 stop before any Backroom setting changes.
stop() { on_exit; finished=1; printf 'install.sh: %s. %s.\n' "$1" "$2" >&2; exit 1; }

# Phase 1: programs. The official installers put their commands here.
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

from_ref() { git -C "$REPO" show "$REF:$1"; }

# Check every source before changing anything, so that a wrong ref or a
# missing skills folder cannot leave a half-written install.
for f in profiles/pm/SOUL.md profiles/developer/SOUL.md profiles/reviewer/SOUL.md \
  bin/run-opencode.sh opencode/headless-exception.md superpowers.pin; do
  git -C "$REPO" cat-file -e "$REF:$f" || { echo "install.sh: $REF has no $f" >&2; exit 1; }
done
# A fork folder that exists is used as it is. A missing one is cloned at the
# pinned commit; a failed clone is removed so the next run clones again. Any
# other existing path (a file, a dangling link) is never cloned over or removed.
if [ -e "$SUPERPOWERS" ] || [ -L "$SUPERPOWERS" ]; then
  [ -d "$SUPERPOWERS" ] || stop "$SUPERPOWERS exists and is not a folder" "Move it aside or point SUPERPOWERS_DIR at the superpowers fork, then run install.sh again"
else
  sp_url=$(from_ref superpowers.pin | sed -n 1p); sp_rev=$(from_ref superpowers.pin | sed -n 2p)
  echo "  cloning superpowers at ${sp_rev:0:7}"
  { git clone -q "$sp_url" "$SUPERPOWERS" && git -C "$SUPERPOWERS" -c advice.detachedHead=false checkout -q "$sp_rev"; } \
    || { rm -rf "$SUPERPOWERS"; stop "could not clone superpowers from $sp_url at $sp_rev" "Check the network and the URL in superpowers.pin, then run install.sh again"; }
  did "cloned superpowers"
fi
for s in brainstorming writing-plans; do
  [ -f "$SUPERPOWERS/skills/$s/SKILL.md" ] || stop "no $s skill in $SUPERPOWERS/skills" "Point SUPERPOWERS_DIR at the superpowers fork, then run install.sh again"
done
[ -f "$SUPERPOWERS/.opencode/plugins/superpowers.js" ] \
  || stop "no .opencode/plugins/superpowers.js in $SUPERPOWERS" "Point SUPERPOWERS_DIR at the superpowers fork, then run install.sh again"

# Phase 2: models. A value given now wins, then the one the pm already has.
kept() { [ -f "$H/profiles/pm/.env" ] && grep "^$1=" "$H/profiles/pm/.env" | tail -n 1 | cut -d= -f2- || true; }
DEV_MODEL=${BACKROOM_DEVELOPER_MODEL:-$(kept BACKROOM_DEVELOPER_MODEL)}; DEV_MODEL=${DEV_MODEL:-cliproxy/claude-sonnet-5-5}
REV_MODEL=${BACKROOM_REVIEWER_MODEL:-$(kept BACKROOM_REVIEWER_MODEL)}; REV_MODEL=${REV_MODEL:-gpt-6.1-sol}
# Hermes prints "not set" on stderr, so only stdout is read.
m=$(hermes -p default config get model.default 2>/dev/null | tr -d '[:space:]') || m=''
[ -n "$m" ] || stop "Hermes has no model" "Run hermes setup, then run install.sh again"
# No grep -q: it exits at the first match, the listing then dies of SIGPIPE
# and pipefail reports that as a failure. Read it all; a real failure still counts.
opencode models 2>/dev/null | grep -Fx -- "$DEV_MODEL" >/dev/null \
  || stop "opencode does not list the developer model $DEV_MODEL" "Run opencode auth login, or set BACKROOM_DEVELOPER_MODEL to a model opencode models lists, then run install.sh again"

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

step "1/9 profiles"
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

step "2/9 developer runner"
mkdir -p "$H/profiles/developer/bin"
from_ref bin/run-opencode.sh > "$H/profiles/developer/bin/run-opencode.sh"
chmod +x "$H/profiles/developer/bin/run-opencode.sh"
did "bin/run-opencode.sh"

step "3/9 only pm may have Telegram"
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

step "4/9 settings"
quiet hermes -p reviewer config set model.default "$REV_MODEL"
did "reviewer model $REV_MODEL"
quiet hermes -p pm config set agent.clarify_timeout 180
quiet hermes -p pm config set kanban.auto_subscribe_on_create false
quiet hermes -p pm tools enable kanban --platform telegram
did "pm question timeout and kanban tools"
# The gateway serves several profiles, so a profile's .env never reaches its
# shell. This forwards these names, and nothing else, from the pm's .env.
quiet hermes -p pm config set terminal.env_passthrough '[BACKROOM_REPO, BACKROOM_OWNER_CHAT_ID, BACKROOM_DEVELOPER_MODEL, BACKROOM_REVIEWER_MODEL]'
did "pm shell gets the repo, the owner chat id and both models"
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
set_env "$pm_env" BACKROOM_DEVELOPER_MODEL "$DEV_MODEL"
set_env "$pm_env" BACKROOM_REVIEWER_MODEL "$REV_MODEL"
did "pm Telegram bot, locked to user $TELEGRAM_OWNER_ID"

step "5/9 pm skills"
mkdir -p "$H/profiles/pm/skills"
for s in brainstorming writing-plans; do
  rm -rf "$H/profiles/pm/skills/$s"
  cp -R "$SUPERPOWERS/skills/$s" "$H/profiles/pm/skills/$s"
  did "$s"
done

step "6/9 board and dev branch"
# The slug is the first column; a board whose display name is "backroom" must not match.
hermes kanban boards list | grep -qE '^[^[:alnum:]]*backroom([[:space:]]|$)' \
  || quiet hermes kanban boards create backroom --name Backroom
did "board backroom"
quiet hermes kanban boards set-default-workdir backroom "$REPO"
git -C "$REPO" show-ref --verify --quiet refs/heads/dev || git -C "$REPO" branch dev "$REF"
[ "$(git -C "$REPO" rev-parse --abbrev-ref HEAD)" = dev ] || quiet git -C "$REPO" checkout dev
did "repo checkout on dev"

step "7/9 opencode headless exception"
# shortcut: an existing block is left as it is; delete it by hand to refresh it.
mkdir -p "$(dirname "$INSTR")"; touch "$INSTR"
if grep -q 'BACKROOM_HEADLESS_START' "$INSTR"; then
  did "already in $INSTR"
else
  printf '\n' >> "$INSTR"
  from_ref opencode/headless-exception.md >> "$INSTR"
  did "added to $INSTR"
fi

step "8/9 opencode superpowers plugin"
# opencode loads every file in plugins/ with no opencode.json, which is never edited.
if [ -e "$OC/plugins/superpowers.js" ] || [ -L "$OC/plugins/superpowers.js" ] || grep -qs 'superpowers\.js' "$OC/opencode.json"; then
  did "already loaded by opencode"
else
  mkdir -p "$OC/plugins"
  ln -s "$SUPERPOWERS/.opencode/plugins/superpowers.js" "$OC/plugins/superpowers.js"
  did "linked $OC/plugins/superpowers.js"
fi

step "9/9 gateway"
# Set up only when none is installed or running; a running one is never restarted.
# The pattern is from docs/superpowers/decisions/2026-11-15-fresh-install-probes.md.
gw=$(hermes -p default gateway status 2>&1) || true
if printf '%s\n' "$gw" | grep -Eq 'Gateway is running|Gateway is supervised|Gateway service is (registered|not loaded)|[Gg]ateway service is (running|stopped)|Launchd plist:'; then
  did "already set up"
  need_restart=1
else
  quiet hermes -p default gateway install
  quiet hermes -p default gateway start
  did "installed and started"
  need_restart=0
fi

finished=1
if [ "$need_restart" -eq 1 ]; then
  printf '\n%s✓ Installed.%s The default gateway serves the PM. Restart it to load the settings:\n' "$green$bold" "$off"
  echo "  hermes -p default gateway restart"
else
  printf '\n%s✓ Installed.%s The default gateway is running and serves the PM.\n' "$green$bold" "$off"
fi
printf '%s  Check the install with: bash tests/check_install.sh%s\n' "$dim" "$off"
