#!/usr/bin/env bash
# Checks the live Backroom install. Run by the owner, not by tests/run.sh.
# With --rerun, also runs install.sh again and checks that nothing changed.
set -uo pipefail
cd "$(dirname "$0")/.."
REPO=$(pwd)
REF="${BACKROOM_REF:-main}"
H="${HERMES_HOME:-$HOME/.hermes}"
# Same rule as install.sh: where the headless section lives.
OC="${OPENCODE_HOME:-$HOME/.config/opencode}"
if [ -n "${OPENCODE_INSTRUCTIONS:-}" ]; then INSTR=$OPENCODE_INSTRUCTIONS
elif grep -qs 'BACKROOM_HEADLESS_START' "$OC/instructions.md"; then INSTR="$OC/instructions.md"
else INSTR="$OC/AGENTS.md"
fi
fail=0
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
check() { # check <description> <command...>
  local d=$1; shift
  if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi
}
same_as_ref() { # same_as_ref <repo path> <installed file>
  [ -f "$2" ] && [ "$(git -C "$REPO" show "$REF:$1")" = "$(cat "$2")" ]
}
cfg_is() { # cfg_is <profile> <key> <value>
  hermes -p "$1" config get "$2" 2>/dev/null | grep -qiw -- "$3"
}

for p in pm developer reviewer; do
  check "$p SOUL.md matches $REF" same_as_ref "profiles/$p/SOUL.md" "$H/profiles/$p/SOUL.md"
done
check "runner matches $REF" same_as_ref bin/run-opencode.sh "$H/profiles/developer/bin/run-opencode.sh"
check "runner is executable" test -x "$H/profiles/developer/bin/run-opencode.sh"

check "pm has a Telegram token" grep -q '^TELEGRAM_BOT_TOKEN=.' "$H/profiles/pm/.env"
check "pm is locked to one user" grep -qE '^TELEGRAM_ALLOWED_USERS=[0-9]+$' "$H/profiles/pm/.env"
check "pm knows the owner's chat id" grep -qE '^BACKROOM_OWNER_CHAT_ID=[0-9]+$' "$H/profiles/pm/.env"
check "pm uses the backroom board" grep -q '^HERMES_KANBAN_BOARD=backroom$' "$H/profiles/pm/.env"
check "pm does not let everyone in" grep -Fxq 'TELEGRAM_ALLOW_ALL_USERS=false' "$H/profiles/pm/.env"
check "pm knows the repo" grep -Fxq -- "BACKROOM_REPO=$REPO" "$H/profiles/pm/.env"
for p in developer reviewer; do
  if grep -q '^TELEGRAM_' "$H/profiles/$p/.env" 2>/dev/null; then
    bad "$p has no Telegram settings"
  else
    ok "$p has no Telegram settings"
  fi
done

check "pm clarify timeout is 180" cfg_is pm agent.clarify_timeout 180
check "pm auto-subscribe is off" cfg_is pm kanban.auto_subscribe_on_create false
for v in BACKROOM_REPO BACKROOM_OWNER_CHAT_ID BACKROOM_DEVELOPER_MODEL BACKROOM_REVIEWER_MODEL; do
  check "pm shell is given $v" cfg_is pm terminal.env_passthrough "$v"
done
for p in pm developer reviewer; do
  check "$p self-improvement is off" cfg_is "$p" auxiliary.background_review.enabled false
done
# The dispatcher runs in the default profile's gateway and reads these there.
check "default auto-decompose is off" cfg_is default kanban.auto_decompose false
check "default runs 2 tasks at once" cfg_is default kanban.max_in_progress 2
check "default failure limit is 2" cfg_is default kanban.failure_limit 2
if hermes -p pm config get gateway.standalone 2>/dev/null | grep -qiw true; then
  bad "pm is served by the default gateway (gateway.standalone is true)"
else
  ok "pm is served by the default gateway"
fi
dev=$(grep '^BACKROOM_DEVELOPER_MODEL=' "$H/profiles/pm/.env" 2>/dev/null | tail -n 1 | cut -d= -f2-)
rev=$(grep '^BACKROOM_REVIEWER_MODEL=' "$H/profiles/pm/.env" 2>/dev/null | tail -n 1 | cut -d= -f2-)
check "pm has the developer and reviewer models" test -n "$dev" -a -n "$rev"
# Model names are compared whole, literally and case-sensitively (cfg_is is a regex word match).
rev_matches() { [ -n "$rev" ] && [ "$(hermes -p reviewer config get model.default 2>/dev/null | tr -d '[:space:]')" = "$rev" ]; }
check "reviewer model is the pm's reviewer model ($rev)" rev_matches
# No grep -q: it would end the listing early and pipefail would call that a failure.
check "opencode lists the developer model ($dev)" sh -c 'opencode models 2>/dev/null | grep -Fx -- "$1" >/dev/null' _ "$dev"

for s in brainstorming writing-plans; do
  check "pm has the $s skill" test -f "$H/profiles/pm/skills/$s/SKILL.md"
done
check "backroom board exists" sh -c 'hermes kanban boards list | grep -qE "^[^[:alnum:]]*backroom([[:space:]]|\$)"'
check "dev branch exists" git -C "$REPO" show-ref --verify --quiet refs/heads/dev
check "checkout is on dev" test "$(git -C "$REPO" rev-parse --abbrev-ref HEAD)" = dev
check "headless exception is present once" test "$(grep -c BACKROOM_HEADLESS_START "$INSTR")" = 1
# Never in more than one of the two files opencode reads for it.
check "headless exception is in only one file" test "$(printf '%s\n' "$INSTR" "$OC/AGENTS.md" "$OC/instructions.md" | sort -u | while read -r f; do grep -qs BACKROOM_HEADLESS_START "$f" && echo "$f"; done | wc -l | tr -d ' ')" = 1
check "a superpowers plugin is loaded by opencode" sh -c '[ -e "$1/plugins/superpowers.js" ] || grep -qs "superpowers\.js" "$1/opencode.json"' _ "$OC"

if [ "${1:-}" = "--rerun" ]; then
  snapshot() {
    for f in "$INSTR" "$OC/AGENTS.md" "$OC/instructions.md" "$H/config.yaml" "$H"/profiles/{pm,developer,reviewer}/{SOUL.md,.env,config.yaml} \
      "$H/profiles/developer/bin/run-opencode.sh"; do
      [ -f "$f" ] && shasum "$f"
    done
    find "$H/profiles/pm/skills/brainstorming" "$H/profiles/pm/skills/writing-plans" \
      -type f -exec shasum {} + 2>/dev/null | sort
  }
  before=$(snapshot)
  TELEGRAM_BOT_TOKEN=$(grep '^TELEGRAM_BOT_TOKEN=' "$H/profiles/pm/.env" | cut -d= -f2-) \
  TELEGRAM_OWNER_ID=$(grep '^TELEGRAM_ALLOWED_USERS=' "$H/profiles/pm/.env" | cut -d= -f2-) \
    bash install.sh >/dev/null 2>&1 || bad "second install.sh run exits 0"
  if [ "$before" = "$(snapshot)" ]; then
    ok "second install.sh run changes nothing"
  else
    bad "second install.sh run changes nothing"
  fi
fi

if [ "$fail" -eq 0 ]; then echo "INSTALL OK"; else echo "INSTALL BROKEN"; exit 1; fi
