#!/usr/bin/env bash
# Behaviour tests for install.sh --migrate, in a sandbox: a temporary repo, a
# temporary Hermes home with the old pm, developer and reviewer, and a stub
# `hermes`. The real install is never touched.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
check() { # check <name> <command...>
  local n=$1; shift
  if "$@"; then ok "$n"; else bad "$n"; fi
}
git_as() { git -c user.name=test -c user.email=test@example.invalid "$@"; }

H="$tmp/h"
mkdir "$tmp/repo" "$tmp/stub" "$H" "$tmp/home"
cp -R install.sh profiles bin opencode claude claude-plugin superpowers.pin "$tmp/repo/"
# The Backroom repo is a GitHub project too: it needs an origin and main.
git -C "$tmp/repo" init -q -b main
git -C "$tmp/repo" remote add origin git@github.com:me/backroom.git
git -C "$tmp/repo" add -A; git_as -C "$tmp/repo" commit -qm init
for s in brainstorming writing-plans; do
  mkdir -p "$tmp/sp/skills/$s"; echo "# $s" > "$tmp/sp/skills/$s/SKILL.md"
done
mkdir -p "$tmp/sp/.opencode/plugins"; echo "// plugin" > "$tmp/sp/.opencode/plugins/superpowers.js"
echo "existing instructions" > "$tmp/instr.md"

# `hermes kanban list --json` and `notify-list --json` print this shape.
tasks_json() { # tasks_json <id:assignee:status>...  (assignee null = none)
  local first=1 t i a s
  printf '[\n'
  for t in "$@"; do
    IFS=: read -r i a s <<< "$t"
    [ "$a" = null ] || a="\"$a\""
    [ "$first" -eq 1 ] || printf ',\n'
    first=0
    printf '  {\n    "id": "%s",\n    "title": "task %s",\n    "body": null,\n    "assignee": %s,\n    "status": "%s",\n    "priority": 0,\n    "skills": [],\n    "last_failure_error": null\n  }' "$i" "$i" "$a" "$s"
  done
  printf '\n]\n'
}

# The stub keeps subscriptions in $STUB_SUBS, one
# "task:platform:chat:thread:type:notifier:mode" per line, and keys them like the
# real CLI: by task, platform, chat and thread. A second subscribe on a key that
# exists keeps its owner.
cat > "$tmp/stub/hermes" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "$STUB_LOG"
sub_args() { # sets t p c th ct np m from: <task> [--platform P] --chat-id C [--thread-id T] [--chat-type X] [--notifier-profile N] [--delivery-mode M]
  t=$1; shift; p=telegram; c=''; th=''; ct=null; np=''; m=''
  while [ $# -gt 0 ]; do
    case "$1" in
      --platform) p=$2 ;; --chat-id) c=$2 ;; --thread-id) th=$2 ;; --chat-type) ct=$2 ;;
      --notifier-profile) np=$2 ;; --delivery-mode) m=$2 ;;
    esac
    shift
  done
}
sub_list() {
  local first=1 i p c th ct np m
  printf '[\n'
  while IFS=: read -r i p c th ct np m; do
    [ -n "$i" ] || continue
    [ "$first" -eq 1 ] || printf ',\n'
    first=0
    printf '  {\n    "task_id": "%s",\n    "platform": "%s",\n    "chat_id": "%s",\n    "thread_id": "%s",\n    "user_id": null,\n    "user_id_alt": null,\n    "chat_type": "%s",\n    "notifier_profile": "%s",\n    "delivery_mode": "%s",\n    "delivery_metadata": {},\n    "created_at": 1,\n    "last_event_id": 1,\n    "last_ping_event_id": 0\n  }' "$i" "$p" "$c" "$th" "$ct" "$np" "$m"
  done < "$STUB_SUBS"
  printf '\n]\n'
}
case "$*" in
  "kanban --board backroom notify-list --json") sub_list ;;
  "kanban --board backroom notify-unsubscribe "*)
    sub_args "${@:5}"
    grep -v "^$t:$p:$c:$th:" "$STUB_SUBS" > "$STUB_SUBS.new"; mv "$STUB_SUBS.new" "$STUB_SUBS" ;;
  "kanban --board backroom notify-subscribe "*)
    sub_args "${@:5}"
    if [ -n "${STUB_FAIL_SUBSCRIBE:-}" ]; then
      # The value is the owner whose subscribe fails, or "any".
      case "$STUB_FAIL_SUBSCRIBE:$*" in any:*|*:*"--notifier-profile $STUB_FAIL_SUBSCRIBE "*) echo "boom from subscribe" >&2; exit 38 ;; esac
    fi
    grep -q "^$t:$p:$c:$th:" "$STUB_SUBS" || echo "$t:$p:$c:$th:$ct:$np:$m" >> "$STUB_SUBS" ;;
esac
case "$*" in
  "profile create "*"--clone-from "*)
    src=''; prev=''
    for a in "$@"; do [ "$prev" = --clone-from ] && src=$a; prev=$a; done
    cp -R "$HERMES_HOME/profiles/$src" "$HERMES_HOME/profiles/$3" ;;
  "profile create "*) mkdir -p "$HERMES_HOME/profiles/$3" ;;
  "kanban boards list") cat "$STUB_BOARDS" ;;
  "kanban --board backroom list --json") cat "$STUB_TASKS" ;;
  "kanban --board backroom assign "*) [ -z "${STUB_FAIL_ASSIGN:-}" ] || { echo "boom from assign" >&2; exit 37; } ;;
  # Task bodies live in $STUB_BODIES/<id>; show prints {"task": {...}} like the real CLI.
  "kanban --board backroom show "*" --json")
    [ -z "${STUB_FAIL_SHOW:-}" ] || { echo "boom from show" >&2; exit 39; }
    [ -n "$5" ] || { echo "show needs a task id" >&2; exit 41; } # the real CLI cannot read a task with no id
    if [ -f "$STUB_BODIES/$5" ]; then
      b=$(cat "$STUB_BODIES/$5"; printf x); b=${b%x}
      b=${b//\\/\\\\}; b=${b//\"/\\\"}; b=${b//$'\n'/\\n}; b=\"$b\"
    else b=null; fi
    printf '{\n  "task": {\n    "id": "%s",\n    "body": %s,\n    "status": "ready"\n  },\n  "comments": []\n}\n' "$5" "$b" ;;
  "kanban --board backroom edit "*)
    [ -z "${STUB_FAIL_EDIT:-}" ] || { echo "boom from edit" >&2; exit 40; }
    [ "$6" = --body ] && printf '%s' "$7" > "$STUB_BODIES/$5" ;;
  "-p default gateway restart") [ -z "${STUB_FAIL_RESTART:-}" ] || { echo "restart declined" >&2; exit 1; } ;;
  "-p default config get model.default") echo claude-test ;;
esac
exit 0
EOF
cat > "$tmp/stub/opencode" <<'EOF'
#!/usr/bin/env bash
echo "opencode $*" >> "$STUB_LOG"
[ "$1" = models ] && echo cliproxy/claude-sonnet-5-5
exit 0
EOF
chmod +x "$tmp/stub/hermes" "$tmp/stub/opencode"
echo "    backroom    Backroom    (3)" > "$tmp/boards"

# The migration tests below mean nothing unless the stub keys subscriptions like the
# real CLI, so the stub is checked on its own first.
stubcli() { # stubcli <kanban args...>: one stub call against $tmp/stubsubs
  STUB_LOG="$tmp/stublog" STUB_SUBS="$tmp/stubsubs" HERMES_HOME="$H" PATH="$tmp/stub:/usr/bin:/bin" \
    hermes kanban --board backroom "$@" > /dev/null 2>&1
}
: > "$tmp/stubsubs"
stubcli notify-subscribe t_1 --platform telegram --chat-id 5 --chat-type dm --notifier-profile a --delivery-mode wake
stubcli notify-subscribe t_1 --platform discord --chat-id 5 --chat-type dm --notifier-profile b --delivery-mode wake
check "stub: the same task, chat and thread on two platforms are two rows" \
  bash -c "grep -Fxq t_1:telegram:5::dm:a:wake '$tmp/stubsubs' && grep -Fxq t_1:discord:5::dm:b:wake '$tmp/stubsubs'"
stubcli notify-subscribe t_1 --platform telegram --chat-id 5 --chat-type dm --notifier-profile c --delivery-mode notify
check "stub: a second subscribe on an existing key keeps its owner and mode" \
  bash -c "grep -Fxq t_1:telegram:5::dm:a:wake '$tmp/stubsubs' && [ \"\$(wc -l < '$tmp/stubsubs' | tr -d ' ')\" = 2 ]"
stubcli notify-unsubscribe t_1 --platform discord --chat-id 5
check "stub: unsubscribe removes only the row on that platform" \
  bash -c "grep -Fxq t_1:telegram:5::dm:a:wake '$tmp/stubsubs' && [ \"\$(wc -l < '$tmp/stubsubs' | tr -d ' ')\" = 1 ]"
stubcli notify-subscribe t_1 --platform telegram --chat-id 5 --thread-id 9 --chat-type group --notifier-profile d --delivery-mode wake
check "stub: another thread is another row" [ "$(wc -l < "$tmp/stubsubs" | tr -d ' ')" = 2 ]

# A body the old PM wrote: seven header lines, no project: line.
legacy_body() {
  printf '%s\n' "repo: $tmp/repo" "branch: feature/x" "spec: docs/superpowers/specs/x.md" \
    "plan: docs/superpowers/plans/x.md" "mode: split" "plan_task: 1" "developer_model: m" \
    "" "### Task 1: something" "text that must survive"
}

# The old install: pm, developer and reviewer, with the bot and the memory on pm.
old_install() {
  rm -rf "$H" "$tmp/log" "$tmp/bodies"; : > "$tmp/log"; mkdir "$tmp/bodies"
  # t_2 t_3 t_5 are open legacy tasks, t_4 is done, t_6 already has project: shop, t_7 has no repo: line.
  for i in t_2 t_3 t_4 t_5; do legacy_body > "$tmp/bodies/$i"; done
  { printf 'project: shop\n'; legacy_body; } > "$tmp/bodies/t_6"
  printf 'branch: feature/y\nno repo line here\n' > "$tmp/bodies/t_7"
  mkdir -p "$H/profiles/pm/memories" "$H/profiles/developer/bin" "$H/profiles/reviewer"
  echo "old pm soul" > "$H/profiles/pm/SOUL.md"
  echo "old developer soul" > "$H/profiles/developer/SOUL.md"
  echo "old reviewer soul" > "$H/profiles/reviewer/SOUL.md"
  echo "remembered" > "$H/profiles/pm/memories/MEMORY.md"
  printf 'TELEGRAM_BOT_TOKEN=tok-old\nTELEGRAM_ALLOWED_USERS=42\nBACKROOM_OWNER_CHAT_ID=42\nBACKROOM_DEVELOPER_MODEL=cliproxy/claude-sonnet-5-5\nBACKROOM_REVIEWER_MODEL=old-reviewer-model\nBACKROOM_REPO=%s\n' "$tmp/repo" > "$H/profiles/pm/.env"
  tasks_json t_2:developer:ready t_3:reviewer:review t_4:developer:done t_5:null:todo t_6:developer:ready t_7:reviewer:review > "$tmp/tasks"
  # The discord rows share task, chat and thread with pm's telegram rows: only the platform differs.
  printf '%s\n' t_2:telegram:42::dm:pm:wake t_3:telegram:42:7:group:pm:notify+wake t_2:telegram:99::dm:other:wake \
    t_2:discord:42::dm:other:wake t_3:discord:42:7:group:pm:wake > "$tmp/subs"
}
migrate() { # migrate [VAR=value ...]: run the sandboxed installer with --migrate
  # The agent that runs these tests has HERMES_* variables of its own.
  env -u HERMES_PROFILE -u HERMES_KANBAN_TASK -u BACKROOM_DEVELOPER_MODEL -u BACKROOM_REVIEWER_MODEL \
    PATH="$tmp/stub:/usr/bin:/bin" HOME="$tmp/home" HERMES_HOME="$H" SUPERPOWERS_DIR="$tmp/sp" \
    OPENCODE_INSTRUCTIONS="$tmp/instr.md" STUB_LOG="$tmp/log" STUB_BOARDS="$tmp/boards" \
    STUB_TASKS="$tmp/tasks" STUB_SUBS="$tmp/subs" STUB_BODIES="$tmp/bodies" BACKROOM_REF=main "$@" \
    bash "$tmp/repo/install.sh" --migrate 2>&1
}
unchanged() { # nothing was created or registered, and no hermes command changed anything
  [ ! -d "$H/profiles/pm-backroom" ] && [ ! -e "$H/backroom/projects" ] && ! grep -Eq 'profile create|assign|notify-|config set|gateway|backroom edit ' "$tmp/log"
}
hermes_lines() { grep -v '^opencode ' "$tmp/log"; }
pm="$H/profiles/pm-backroom"

# An agent must not run it: it replaces the profile the agent runs in.
old_install
out=$(migrate HERMES_PROFILE=pm); rc=$?
check "inside an agent: exits non-zero" [ "$rc" -ne 0 ]
check "inside an agent: says to run --migrate from a terminal" grep -q 'run --migrate from a terminal' <<< "$out"
check "inside an agent: nothing changed" unchanged
old_install
out=$(migrate HERMES_KANBAN_TASK=t_9); rc=$?
check "inside a board task: refused" [ "$rc" -ne 0 ]

# The old team must be there.
old_install; rm -rf "$H/profiles/reviewer"
out=$(migrate); rc=$?
check "no old reviewer: exits non-zero" [ "$rc" -ne 0 ]
check "no old reviewer: names the profile" grep -q 'reviewer' <<< "$out"
check "no old reviewer: nothing changed" unchanged

# A running task stops it.
old_install; tasks_json t_1:developer:running t_2:developer:ready > "$tmp/tasks"
out=$(migrate); rc=$?
check "running task: exits non-zero" [ "$rc" -ne 0 ]
check "running task: names it" grep -q 'task t_1 is running' <<< "$out"
check "running task: nothing changed" unchanged

# Another project may not already use the name backroom.
old_install; mkdir -p "$H/backroom"; echo "backroom $tmp/elsewhere" > "$H/backroom/projects"
out=$(migrate); rc=$?
check "name taken by another repo: refused" [ "$rc" -ne 0 ]
check "name taken by another repo: says so" grep -q 'already used by' <<< "$out"
check "name taken by another repo: no profile copied" [ ! -d "$pm" ]

# A dirty Backroom checkout that is not on dev stops it before any copy.
old_install; echo dirty >> "$tmp/repo/install.sh"
out=$(migrate); rc=$?
check "uncommitted changes: refused" [ "$rc" -ne 0 ]
check "uncommitted changes: says so" grep -q 'uncommitted changes' <<< "$out"
check "uncommitted changes: no profile copied" [ ! -d "$pm" ]
git -C "$tmp/repo" checkout -q install.sh

# The normal run.
old_install
out=$(migrate); rc=$?
check "migrate exits 0" [ "$rc" -eq 0 ]
for r in pm developer reviewer; do
  check "$r-backroom exists" [ -d "$H/profiles/$r-backroom" ]
  check "old $r still exists" [ -d "$H/profiles/$r" ]
  check "$r-backroom was copied with Hermes' own full copy" grep -Fxq "profile create $r-backroom --clone-all --clone-from $r --no-alias" "$tmp/log"
  check "$r-backroom SOUL.md is the one on main" cmp -s "profiles/$r/SOUL.md" "$H/profiles/$r-backroom/SOUL.md"
done
check "memory was copied to pm-backroom" [ "$(cat "$pm/memories/MEMORY.md")" = remembered ]
check "old pm keeps its memory" [ "$(cat "$H/profiles/pm/memories/MEMORY.md")" = remembered ]
for line in TELEGRAM_BOT_TOKEN=tok-old TELEGRAM_ALLOWED_USERS=42 BACKROOM_OWNER_CHAT_ID=42 \
  BACKROOM_PROJECT=backroom "BACKROOM_REPO=$tmp/repo" "BACKROOM_HOME=$tmp/repo" HERMES_KANBAN_BOARD=backroom \
  BACKROOM_DEVELOPER_MODEL=cliproxy/claude-sonnet-5-5 BACKROOM_REVIEWER_MODEL=old-reviewer-model; do
  check "pm-backroom .env has ${line%%=*}" grep -Fxq -- "$line" "$pm/.env"
done
check "old pm .env has no bot token" bash -c "! grep -q '^TELEGRAM_BOT_TOKEN=' '$H/profiles/pm/.env'"
check "old pm .env keeps its other lines" grep -Fxq BACKROOM_OWNER_CHAT_ID=42 "$H/profiles/pm/.env"
check "the token is not printed" bash -c '! grep -q tok-old <<< "$1"' _ "$out"
check "registry lists backroom with the Backroom repo" [ "$(cat "$H/backroom/projects")" = "backroom $tmp/repo" ]
check "open developer task moved" grep -Fxq 'kanban --board backroom assign t_2 developer-backroom' "$tmp/log"
check "open reviewer task moved" grep -Fxq 'kanban --board backroom assign t_3 reviewer-backroom' "$tmp/log"
check "done task left alone" bash -c "! grep -q 'assign t_4' '$tmp/log'"
check "unassigned task left alone" bash -c "! grep -q 'assign t_5' '$tmp/log'"
check "pm's chat subscription moved" bash -c "grep -Fxq 'kanban --board backroom notify-unsubscribe t_2 --platform telegram --chat-id 42' '$tmp/log' && grep -Fxq 'kanban --board backroom notify-subscribe t_2 --platform telegram --chat-id 42 --chat-type dm --notifier-profile pm-backroom --delivery-mode wake' '$tmp/log'"
check "a topic subscription keeps its thread" bash -c "grep -Fxq 'kanban --board backroom notify-unsubscribe t_3 --platform telegram --chat-id 42 --thread-id 7' '$tmp/log' && grep -Fxq 'kanban --board backroom notify-subscribe t_3 --platform telegram --chat-id 42 --thread-id 7 --chat-type group --notifier-profile pm-backroom --delivery-mode notify+wake' '$tmp/log'"
check "another profile's subscription left alone" bash -c "! grep -q 'chat-id 99' '$tmp/log'"
check "board limits applied" grep -Fxq -- '-p default config set kanban.max_in_progress 2' "$tmp/log"
check "gateway restart is the last hermes call" [ "$(hermes_lines | tail -n 1)" = '-p default gateway restart' ]
check "no profile was deleted" bash -c "! grep -q 'profile delete' '$tmp/log'"
check "says how to delete the old profiles by hand" grep -q 'hermes profile delete pm' <<< "$out"
check "nothing was pushed" bash -c "! grep -qi push '$tmp/log'"

# Open legacy tasks get project: backroom as line 2 and nothing else changes (FR-024).
only_project_added() { # only_project_added <id>: line 2 is the new line, the rest is the legacy body
  [ "$(sed -n 2p "$tmp/bodies/$1")" = 'project: backroom' ] && sed 2d "$tmp/bodies/$1" | cmp -s - <(legacy_body)
}
for i in t_2 t_3 t_5; do
  check "$i body: project: backroom is line 2, every other line unchanged" only_project_added "$i"
  check "$i body: exactly one project: line, right after repo:" \
    bash -c "[ \"\$(grep -c '^project: ' '$tmp/bodies/$i')\" = 1 ] && [ \"\$(grep -n '^repo:' '$tmp/bodies/$i' | cut -d: -f1)\" = 1 ] && [ \"\$(grep -n '^project: ' '$tmp/bodies/$i' | cut -d: -f1)\" = 2 ]"
done
check "done task body unchanged" cmp -s "$tmp/bodies/t_4" <(legacy_body)
check "done task body was not edited" bash -c "! grep -q 'edit t_4' '$tmp/log'"
check "a body that already has project: shop is unchanged" cmp -s "$tmp/bodies/t_6" <({ printf 'project: shop\n'; legacy_body; })
check "a body with no repo: line is unchanged" [ "$(cat "$tmp/bodies/t_7")" = "$(printf 'branch: feature/y\nno repo line here')" ]
check "a body with no repo: line: the run says which task it skipped" grep -Fq 'skipped t_7' <<< "$out"
check "bodies are edited only when they change" [ "$(grep -c 'backroom edit ' "$tmp/log")" = 3 ]
check "a body is edited before its task is assigned" bash -c "[ \"\$(grep -n 'edit t_2 ' '$tmp/log' | head -n 1 | cut -d: -f1)\" -lt \"\$(grep -n 'assign t_2 ' '$tmp/log' | cut -d: -f1)\" ]"
check "no body is printed" bash -c '! grep -q "text that must survive" <<< "$1"' _ "$out"

# A second run changes nothing.
before=$(cat "$tmp/log" "$H/backroom/projects" "$H/profiles/pm/.env" "$pm/.env" | shasum)
out=$(migrate); rc=$?
check "second run exits 0" [ "$rc" -eq 0 ]
check "second run says already migrated" grep -q 'already migrated' <<< "$out"
check "second run changes nothing" [ "$before" = "$(cat "$tmp/log" "$H/backroom/projects" "$H/profiles/pm/.env" "$pm/.env" | shasum)" ]
# Once the owner removes the old profiles by hand, it is still migrated.
rm -rf "$H/profiles/pm" "$H/profiles/developer" "$H/profiles/reviewer"
out=$(migrate); rc=$?
check "old profiles removed by hand: exits 0" [ "$rc" -eq 0 ]
check "old profiles removed by hand: still already migrated" grep -q 'already migrated' <<< "$out"

# A failure part way leaves the old bot working, and a rerun finishes the job.
old_install
out=$(migrate STUB_FAIL_ASSIGN=1); rc=$?
check "failure at assign: exits non-zero" [ "$rc" -ne 0 ]
check "failure at assign: old pm still has its bot token" grep -Fxq TELEGRAM_BOT_TOKEN=tok-old "$H/profiles/pm/.env"
check "failure at assign: no gateway restart" bash -c "! grep -q 'gateway restart' '$tmp/log'"
check "failure at assign: pm-backroom was copied" [ -d "$pm" ]
out=$(migrate); rc=$?
check "rerun after the failure exits 0" [ "$rc" -eq 0 ]
check "rerun does not say already migrated" bash -c '! grep -q "already migrated" <<< "$1"' _ "$out"
check "rerun copies no profile twice" [ "$(grep -c '^profile create pm-backroom' "$tmp/log")" = 1 ]
check "rerun removes the old bot token" bash -c "! grep -q '^TELEGRAM_BOT_TOKEN=' '$H/profiles/pm/.env'"
check "rerun restarts the gateway last" [ "$(hermes_lines | tail -n 1)" = '-p default gateway restart' ]
check "rerun after a failure at assign: each open body has one project: line" \
  bash -c "for i in t_2 t_3 t_5; do [ \"\$(grep -c '^project: ' '$tmp/bodies'/\$i)\" = 1 ] || exit 1; done"
check "rerun after a failure at assign: the bodies are still the legacy body plus one line" only_project_added t_2
check "rerun after a failure at assign: each body was edited once" [ "$(grep -c 'backroom edit t_2 ' "$tmp/log")" = 1 ]

# A legacy install whose board has no tasks still migrates: no task command runs.
old_install; tasks_json > "$tmp/tasks"; : > "$tmp/subs"
out=$(migrate); rc=$?
check "empty board: exits 0" [ "$rc" -eq 0 ]
check "empty board: no task is read, edited or assigned" bash -c "! grep -Eq 'backroom (show|edit|assign) ' '$tmp/log'"
check "empty board: the old pm loses its bot token" bash -c "! grep -q '^TELEGRAM_BOT_TOKEN=' '$H/profiles/pm/.env'"
check "empty board: gateway restart is the last hermes call" [ "$(hermes_lines | tail -n 1)" = '-p default gateway restart' ]
old_install; echo '[]' > "$tmp/tasks"; : > "$tmp/subs"
out=$(migrate); rc=$?
check "empty board ([] from hermes): exits 0" [ "$rc" -eq 0 ]
check "empty board ([] from hermes): no task is read" bash -c "! grep -q 'backroom show ' '$tmp/log'"

# A task body that cannot be read or written stops the run before the old pm loses its token.
for f in SHOW EDIT; do
  old_install
  out=$(migrate STUB_FAIL_$f=1); rc=$?
  lf=$(echo "$f" | tr 'A-Z' 'a-z')
  check "failure at $lf: exits non-zero" [ "$rc" -ne 0 ]
  check "failure at $lf: says what failed" grep -q "boom from $lf" <<< "$out"
  check "failure at $lf: names the task" grep -Eq 'task t_[0-9]' <<< "$out"
  check "failure at $lf: old pm still has its bot token" grep -Fxq TELEGRAM_BOT_TOKEN=tok-old "$H/profiles/pm/.env"
  check "failure at $lf: no gateway restart" bash -c "! grep -q 'gateway restart' '$tmp/log'"
  check "failure at $lf: no task assigned" bash -c "! grep -q 'assign' '$tmp/log'"
  check "failure at $lf: no body printed" bash -c '! grep -q "text that must survive" <<< "$1"' _ "$out"
  out=$(migrate); rc=$?
  check "rerun after a failure at $lf exits 0" [ "$rc" -eq 0 ]
  check "rerun after a failure at $lf: bodies fixed" only_project_added t_3
done

# add_project_line, on its own.
. bin/migrate.sh
apl() { printf '%s' "$1" | add_project_line; }
NL=$'\n'
check "add_project_line: puts project: backroom right after repo:" \
  [ "$(apl "repo: /r${NL}branch: b${NL}${NL}text")" = "repo: /r${NL}project: backroom${NL}branch: b${NL}${NL}text" ]
check "add_project_line: repo: need not be the first line" \
  [ "$(apl "title${NL}repo: /r${NL}branch: b")" = "title${NL}repo: /r${NL}project: backroom${NL}branch: b" ]
check "add_project_line: repo: as the only line" [ "$(apl "repo: /r")" = "repo: /r${NL}project: backroom" ]
check "add_project_line: only the first repo: line" \
  [ "$(apl "repo: /r${NL}repo: /s")" = "repo: /r${NL}project: backroom${NL}repo: /s" ]
check "add_project_line: a body with project: shop is unchanged" \
  [ "$(apl "repo: /r${NL}project: shop${NL}branch: b")" = "repo: /r${NL}project: shop${NL}branch: b" ]
check "add_project_line: a project: line anywhere counts" \
  [ "$(apl "repo: /r${NL}branch: b${NL}project: shop")" = "repo: /r${NL}branch: b${NL}project: shop" ]
check "add_project_line: a body with no repo: line is unchanged" [ "$(apl "branch: b${NL}text")" = "branch: b${NL}text" ]
check "add_project_line: an empty body is unchanged" [ -z "$(apl '')" ]
check "add_project_line: a repo: that is not at the start of a line is ignored" \
  [ "$(apl "see repo: /r")" = "see repo: /r" ]
check "add_project_line: running it twice adds one line" \
  [ "$(apl "$(apl "repo: /r${NL}branch: b")")" = "repo: /r${NL}project: backroom${NL}branch: b" ]
printf 'repo: /r\nbranch: b\n' | add_project_line > "$tmp/apl1"
check "add_project_line: a trailing newline is kept" cmp -s "$tmp/apl1" <(printf 'repo: /r\nproject: backroom\nbranch: b\n')
printf 'repo: /r\nbranch: b' | add_project_line > "$tmp/apl2"
check "add_project_line: no trailing newline is not added" cmp -s "$tmp/apl2" <(printf 'repo: /r\nproject: backroom\nbranch: b')

# The stub keeps the old owner on a second subscribe, as the real CLI does, so the
# move is an unsubscribe and then a subscribe. Both owners' rows must come out right.
old_install
out=$(migrate); rc=$?
check "subscriptions: pm's moved to pm-backroom, same chat type and mode" grep -Fxq t_2:telegram:42::dm:pm-backroom:wake "$tmp/subs"
check "subscriptions: a topic one keeps thread, type and mode" grep -Fxq t_3:telegram:42:7:group:pm-backroom:notify+wake "$tmp/subs"
check "subscriptions: another profile's is untouched" grep -Fxq t_2:telegram:99::dm:other:wake "$tmp/subs"
check "subscriptions: none left on the old pm" bash -c "! grep -q ':pm:' '$tmp/subs'"
# Same task, chat and thread on another platform is another subscription.
check "subscriptions: another owner's row on a second platform is untouched" grep -Fxq t_2:discord:42::dm:other:wake "$tmp/subs"
check "subscriptions: pm's row on a second platform moved and kept its platform" grep -Fxq t_3:discord:42:7:group:pm-backroom:wake "$tmp/subs"
check "subscriptions: no row was lost or added" [ "$(wc -l < "$tmp/subs" | tr -d ' ')" = 5 ]

# A subscribe that fails puts the old row back, stops, and a rerun finishes.
old_install
out=$(migrate STUB_FAIL_SUBSCRIBE=pm-backroom); rc=$?
check "failure at subscribe: exits non-zero" [ "$rc" -ne 0 ]
check "failure at subscribe: old row restored with owner pm, same type and mode" grep -Fxq t_2:telegram:42::dm:pm:wake "$tmp/subs"
check "failure at subscribe: restored with the old owner on the command line" grep -Fxq 'kanban --board backroom notify-subscribe t_2 --platform telegram --chat-id 42 --chat-type dm --notifier-profile pm --delivery-mode wake' "$tmp/log"
check "failure at subscribe: no row was lost" [ "$(wc -l < "$tmp/subs" | tr -d ' ')" = 5 ]
check "failure at subscribe: the other rows were not touched" bash -c "grep -Fxq t_3:telegram:42:7:group:pm:notify+wake '$tmp/subs' && grep -Fxq t_2:telegram:99::dm:other:wake '$tmp/subs' && grep -Fxq t_2:discord:42::dm:other:wake '$tmp/subs'"
check "failure at subscribe: old pm still has its bot token" grep -Fxq TELEGRAM_BOT_TOKEN=tok-old "$H/profiles/pm/.env"
check "failure at subscribe: no gateway restart" bash -c "! grep -q 'gateway restart' '$tmp/log'"
check "failure at subscribe: says what failed" grep -q 'boom from subscribe' <<< "$out"
out=$(migrate); rc=$?
check "rerun after a subscribe failure exits 0" [ "$rc" -eq 0 ]
check "rerun after a subscribe failure moves every row" bash -c "grep -Fxq t_2:telegram:42::dm:pm-backroom:wake '$tmp/subs' && grep -Fxq t_3:telegram:42:7:group:pm-backroom:notify+wake '$tmp/subs' && grep -Fxq t_3:discord:42:7:group:pm-backroom:wake '$tmp/subs' && ! grep -q ':pm:' '$tmp/subs'"
check "rerun after a subscribe failure removes the old bot token" bash -c "! grep -q '^TELEGRAM_BOT_TOKEN=' '$H/profiles/pm/.env'"

# If the old row cannot be put back either, the run says how to restore it by hand.
old_install
out=$(migrate STUB_FAIL_SUBSCRIBE=any); rc=$?
check "restore also fails: exits non-zero" [ "$rc" -ne 0 ]
check "restore also fails: old pm still has its bot token" grep -Fxq TELEGRAM_BOT_TOKEN=tok-old "$H/profiles/pm/.env"
# The printed command must bring back the exact row, not one with the CLI's defaults.
# The lost row is a topic one on a second platform: thread, type and mode all differ from the defaults.
restore_check() { # restore_check <row>: after a double failure, the printed command restores <row>
  old_install; printf '%s\n' "$1" > "$tmp/subs"
  out=$(migrate STUB_FAIL_SUBSCRIBE=any); rc=$?
  line=$(grep -E '^  hermes kanban ' <<< "$out")
  [ "$rc" -ne 0 ] && [ -n "$line" ] && ! grep -Fxq "$1" "$tmp/subs" || return 1
  env PATH="$tmp/stub:/usr/bin:/bin" HERMES_HOME="$H" STUB_LOG="$tmp/log" STUB_SUBS="$tmp/subs" bash -c "$line" > /dev/null 2>&1
  grep -Fxq "$1" "$tmp/subs" && [ "$(wc -l < "$tmp/subs" | tr -d ' ')" = 1 ]
}
check "restore also fails: the printed command restores a telegram topic row exactly" restore_check t_3:telegram:42:7:group:pm:notify+wake
check "restore also fails: the printed command restores a discord topic row exactly" restore_check t_3:discord:42:7:group:pm:notify+wake
check "restore also fails: the printed command restores a DM row exactly" restore_check t_2:telegram:42::dm:pm:wake

# A declined or failed gateway restart still finishes the migration (FR-026).
old_install
out=$(migrate STUB_FAIL_RESTART=1); rc=$?
check "failed restart: exits 0" [ "$rc" -eq 0 ]
check "failed restart: prints the restart command" grep -Fq 'hermes -p default gateway restart' <<< "$out"
check "failed restart: old pm has no bot token" bash -c "! grep -q '^TELEGRAM_BOT_TOKEN=' '$H/profiles/pm/.env'"
out=$(migrate); rc=$?
check "after a failed restart a rerun says already migrated" grep -q 'already migrated' <<< "$out"

if [ "$fail" -eq 0 ]; then echo "migrate tests passed"; else exit 1; fi
