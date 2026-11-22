# Sourced by install.sh for --migrate; it only defines functions. It moves the
# old single-project team (pm, developer, reviewer) to the project "backroom".
# It uses install.sh's helpers: stop, step, did, quiet, check_project,
# check_dev_ready, install_project, apply_limits, reg_names. Nothing is deleted
# and nothing is pushed. The old pm keeps its bot token until the last step, so
# the current bot works if anything stops half way.

old_env() { # old_env <KEY>: the value in the old pm's .env
  [ -f "$H/profiles/pm/.env" ] && grep "^$1=" "$H/profiles/pm/.env" | tail -n 1 | cut -d= -f2- || true
}

# Hermes prints these lists as indented JSON, one key per line, so awk reads them
# without a new dependency. A task becomes "<id> <assignee> <status>"; a
# subscription "<task> <platform> <chat> <thread|-> <chat type> <notifier> <mode>".
task_rows() {
  awk '
    function val(s) { sub(/^[^:]*: */, "", s); sub(/,$/, "", s); gsub(/^"|"$/, "", s); return s }
    /^    "id":/ { id = val($0) }
    /^    "assignee":/ { who = val($0) }
    /^    "status":/ { print id, who, val($0) }'
}
sub_rows() {
  awk '
    function val(s) { sub(/^[^:]*: */, "", s); sub(/,$/, "", s); gsub(/^"|"$/, "", s); return s }
    /^    "task_id":/ { t = val($0) }
    /^    "platform":/ { p = val($0) }
    /^    "chat_id":/ { c = val($0) }
    /^    "thread_id":/ { th = val($0); if (th == "") th = "-" }
    /^    "chat_type":/ { ct = val($0) }
    /^    "notifier_profile":/ { np = val($0) }
    /^    "delivery_mode":/ { print t, p, c, th, ct, np, val($0) }'
}

sub_args() { # sub_args <task> <platform> <chat> <thread|-> <chat type> <notifier> <mode>: sets SUB_ARGS
  SUB_ARGS=(notify-subscribe "$1" --platform "$2" --chat-id "$3")
  [ "$4" = - ] || SUB_ARGS+=(--thread-id "$4")
  [ "$5" = null ] || SUB_ARGS+=(--chat-type "$5")
  SUB_ARGS+=(--notifier-profile "$6" --delivery-mode "$7")
}
sub_add() { # same arguments as sub_args
  sub_args "$@"
  quiet hermes kanban --board backroom "${SUB_ARGS[@]}"
}

add_project_line() { # body on stdin; prints it with "project: backroom" under the first repo: line
  local b full pre tail line rest pat nl=$'\n'
  pat=${nl}repo:
  b=$(cat; printf x); b=${b%x} # the x keeps a trailing newline through $(...)
  full=$nl$b
  case "$full" in
    *"${nl}project:"*) printf '%s' "$b"; return ;; # already there: never twice
    *"$pat"*) ;;
    *) printf '%s' "$b"; return ;;                 # no repo: line to put it under
  esac
  pre=${full%%"$pat"*}; tail=${full#"$pre$nl"}; line=${tail%%"$nl"*}; rest=${tail#"$line"}
  [ -z "$pre" ] || pre=${pre#"$nl"}$nl
  printf '%s%s\nproject: backroom%s' "$pre" "$line" "$rest"
}

# Open legacy tasks lack the project: line the new workers need. Reads the body,
# and writes it back only if it changed. Never prints the body.
task_add_project() { # task_add_project <id>
  local id=$1 out body new
  # </dev/null: this runs inside a read loop, and hermes must not eat its input.
  out=$(hermes kanban --board backroom show "$id" --json 2>&1 </dev/null) \
    || { printf '%s\n' "$out" >&2; stop "could not read task $id" "Fix the error above, then run install.sh --migrate again"; }
  # The trailing x keeps the body's last newline through $(...).
  body=$(printf '%s\n' "$out" | python3 -c 'import json,sys; sys.stdout.write((json.load(sys.stdin)["task"]["body"] or "") + "x")') \
    || stop "could not read the body of task $id" "Check that python3 works and that hermes kanban show --json prints a task, then run install.sh --migrate again"
  body=${body%x}
  new=$(printf '%s' "$body" | add_project_line; printf x); new=${new%x}
  if [ "$new" = "$body" ]; then
    printf '%s\n' "$body" | grep -q '^project:' || echo "  - skipped $id: its body has no repo: line, so project: backroom was not added"
    return 0
  fi
  quiet hermes kanban --board backroom edit "$id" --body "$new" </dev/null \
    || stop "could not update the body of task $id" "Fix the error above, then run install.sh --migrate again"
  did "$id body gets project: backroom"
}

# Checks that need no Hermes command, run before anything else.
migrate_check() {
  local r
  if [ -n "${HERMES_PROFILE:-}${HERMES_KANBAN_TASK:-}" ]; then
    stop "--migrate replaces the profile this agent runs in" "Ask the owner to run --migrate from a terminal"
  fi
  # Migrated once the last step took the bot off the old pm (or the old pm is gone).
  # A copy that stopped part way still has the token on the old pm, and a rerun finishes it.
  if [ -d "$H/profiles/pm-backroom" ] && ! grep -q '^TELEGRAM_BOT_TOKEN=' "$H/profiles/pm/.env" 2>/dev/null; then
    finished=1
    echo "install.sh: already migrated. Nothing was changed." >&2
    exit 0
  fi
  for r in pm developer reviewer; do
    [ -d "$H/profiles/$r" ] || stop "there is no old $r profile in $H/profiles" "Nothing to migrate: install a project with install.sh --project <path> --name <name>"
  done
}

migrate_run() {
  local tasks id who st subs t p c th ct np m a cmd role rows tok owner tmp
  # Every check comes before the first change.
  tasks=$(hermes kanban --board backroom list --json 2>&1) \
    || { printf '%s\n' "$tasks" >&2; stop "could not list the tasks on board backroom" "Fix the error above, then run install.sh --migrate again"; }
  id=$(printf '%s\n' "$tasks" | task_rows | awk '$3 == "running" { print $1; exit }')
  [ -z "$id" ] || stop "task $id is running" "Wait until it is done or blocked, then run install.sh --migrate again"
  tok=$(old_env TELEGRAM_BOT_TOKEN)
  owner=$(old_env BACKROOM_OWNER_CHAT_ID); owner=${owner:-$(old_env TELEGRAM_ALLOWED_USERS)}
  [ -n "$tok" ] || stop "the old pm has no bot token" "Set TELEGRAM_BOT_TOKEN in the old pm's .env, then run install.sh --migrate again"
  [ -n "$owner" ] || stop "the old pm has no owner id" "Set BACKROOM_OWNER_CHAT_ID in the old pm's .env, then run install.sh --migrate again"
  # install_project reads these; the old pm's values are the project's.
  TELEGRAM_BOT_TOKEN=$tok; TELEGRAM_OWNER_ID=$owner
  BACKROOM_DEVELOPER_MODEL=$(old_env BACKROOM_DEVELOPER_MODEL); BACKROOM_REVIEWER_MODEL=$(old_env BACKROOM_REVIEWER_MODEL)
  check_project backroom "$HOME_REPO"
  check_dev_ready "$P_PATH"

  step "migrate 1/6 copy the three profiles"
  for role in pm developer reviewer; do
    if [ -d "$H/profiles/$role-backroom" ]; then
      did "$role-backroom (already copied)"
    else
      # --clone-all brings memory, skills, config and .env; Telegram settings and chat history stay behind.
      quiet hermes profile create "$role-backroom" --clone-all --clone-from "$role" --no-alias
      did "$role-backroom (copied from $role)"
    fi
  done

  step "migrate 2/6 project backroom"
  install_project backroom "$P_PATH"

  step "migrate 3/6 move open tasks"
  rows=$(printf '%s\n' "$tasks" | task_rows)
  while read -r id who st; do
    [ -n "$id" ] || continue # an empty board still feeds the loop one empty line
    case "$st" in done|archived) continue ;; esac
    task_add_project "$id"
    case "$who" in
      developer|reviewer) quiet hermes kanban --board backroom assign "$id" "$who-backroom"; did "$id to $who-backroom" ;;
    esac
  done <<< "$rows"

  step "migrate 4/6 move notifications to pm-backroom"
  # Subscribing again would keep the old owner, so each one is removed and made anew.
  # If the new one cannot be made, the old row goes back and the run stops; a rerun
  # moves the rest. shortcut: a kill between the two commands loses that one
  # subscription (the task stays on the board); upgrade to a state file if that matters.
  subs=$(hermes kanban --board backroom notify-list --json 2>&1) \
    || { printf '%s\n' "$subs" >&2; stop "could not list the notifications on board backroom" "Fix the error above, then run install.sh --migrate again"; }
  rows=$(printf '%s\n' "$subs" | sub_rows)
  while read -r t p c th ct np m; do
    [ "$np" = pm ] || continue
    a=(notify-unsubscribe "$t" --platform "$p" --chat-id "$c")
    [ "$th" = - ] || a+=(--thread-id "$th")
    quiet hermes kanban --board backroom "${a[@]}"
    if ! sub_add "$t" "$p" "$c" "$th" "$ct" pm-backroom "$m"; then
      if sub_add "$t" "$p" "$c" "$th" "$ct" pm "$m"; then
        stop "could not subscribe pm-backroom to task $t; the old subscription was put back" "Fix the error above, then run install.sh --migrate again"
      fi
      # The same arguments sub_add used, quoted for the shell, so the row comes back whole.
      sub_args "$t" "$p" "$c" "$th" "$ct" pm "$m"
      printf -v cmd '%q ' hermes kanban --board backroom "${SUB_ARGS[@]}"
      printf 'To put the old subscription back, run:\n  %s\n' "${cmd% }" >&2
      stop "could not subscribe pm-backroom to task $t, and the old subscription was not put back ($p chat $c)" "Run the command printed above, then run install.sh --migrate again"
    fi
    did "$t ($p $c)"
  done <<< "$rows"

  step "migrate 5/6 board limits"
  apply_limits

  step "migrate 6/6 the bot moves to pm-backroom"
  grep -q '^TELEGRAM_BOT_TOKEN=' "$H/profiles/pm-backroom/.env" \
    || stop "pm-backroom has no bot token" "Run install.sh --migrate again"
  tmp=$(mktemp)
  grep -v '^TELEGRAM_BOT_TOKEN=' "$H/profiles/pm/.env" > "$tmp" || true
  cat "$tmp" > "$H/profiles/pm/.env"
  rm -f "$tmp"
  did "the old pm no longer has the bot token"
  # Not quiet: with live chats Hermes asks y/N on the terminal. Saying no is allowed.
  if hermes -p default gateway restart; then
    did "gateway restarted"
  else
    echo "  The gateway was not restarted. The bot stays quiet until you run: hermes -p default gateway restart"
  fi

  finished=1
  printf '\n%s✓ Migrated.%s Same bot and chat, now served by pm-backroom, with the project backroom.\n' "$green$bold" "$off"
  echo "The old pm, developer and reviewer are still there as a backup. When you are happy, remove them by hand:"
  echo "  hermes profile delete pm"
  echo "  hermes profile delete developer"
  echo "  hermes profile delete reviewer"
  exit 0
}
