#!/usr/bin/env bash
# Tests for tests/check_install.sh, in a sandbox: a temporary Hermes home with a
# project registry and a stub `hermes`. The real install is never touched.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }

H=$tmp/h
mkdir -p "$tmp/stub" "$tmp/cfg" "$tmp/oc" "$H/backroom"
# `hermes -p <profile> config get <key>` prints the file $STUB_CFG/<profile>/<key>.
cat > "$tmp/stub/hermes" <<'EOF'
#!/bin/sh
if [ "$1" = -p ] && [ "$3 $4" = "config get" ]; then cat "$STUB_CFG/$2/$5" 2>/dev/null; fi
exit 0
EOF
chmod +x "$tmp/stub/hermes"

cfg() { mkdir -p "$tmp/cfg/$1"; printf '%s\n' "$3" > "$tmp/cfg/$1/$2"; } # cfg <profile> <key> <value>
mkrepo_on_dev() { # a project repo whose checkout is on dev
  git init -q -b dev "$1"; echo x > "$1/f"; git -C "$1" add -A
  git -C "$1" -c user.name=t -c user.email=t@t commit -qm init
}
# project <name> <pm's reviewer model> <reviewer's model.default>: a project's
# pm .env and reviewer model; its path is the registry's second column.
project() {
  mkdir -p "$H/profiles/pm-$1"
  printf 'BACKROOM_PROJECT=%s\nBACKROOM_DEVELOPER_MODEL=d/m\nBACKROOM_REVIEWER_MODEL=%s\n' "$1" "$2" > "$H/profiles/pm-$1/.env"
  cfg "reviewer-$1" model.default "$3"
  printf '%s %s\n' "$1" "$tmp/$1" >> "$H/backroom/projects"
}
run_check() { # run_check [args]: the live check against the sandbox
  HERMES_HOME="$H" OPENCODE_HOME="$tmp/oc" BACKROOM_REF=HEAD PATH="$tmp/stub:$PATH" STUB_CFG="$tmp/cfg" \
    bash tests/check_install.sh "$@" 2>&1
}
line() { grep -F -- "$1" <<<"$out" | head -n 1; } # the output line holding a label
expect() { # expect <ok|FAIL> <label> [why]
  local l
  l=$(line "$2")
  case "$l" in
    "$1 "*) ok "$2 is $1" ;;
    *) bad "$2 should be $1, got: ${l:-no such line}" ;;
  esac
}

# The reviewer model is compared whole, literally and case-sensitively.
rev_case() { # rev_case <ok|FAIL> <pm model> <reviewer model>
  : > "$H/backroom/projects"
  project shop "$2" "$3"
  out=$(run_check)
  case "$(line 'shop: reviewer model is the pm')" in
    "$1 "*) ok "reviewer '$3' vs pm '$2' is $1" ;;
    *) bad "reviewer '$3' vs pm '$2' should be $1" ;;
  esac
}
rev_case ok   gpt-6.1-sol gpt-6.1-sol
rev_case FAIL gpt-6.1-sol gpt-6X1-sol-other
rev_case FAIL gpt-6.1-sol gpt-6.1-sol-other
rev_case FAIL gpt-6.1-sol GPT-6.1-SOL
rev_case ok   'provider/model[fast]' 'provider/model[fast]'
rev_case FAIL 'provider/model[fast]' 'provider/modelf'

# An empty registry is a broken install.
: > "$H/backroom/projects"
out=$(run_check)
expect FAIL "a project is registered"

# Two projects: every line names its project, and one project's fault does not
# hide the other's good lines. shop is complete; blog has no runner and no
# BACKROOM_PROJECT in its pm .env.
rm -rf "$H/profiles" "$tmp/cfg"; : > "$H/backroom/projects"
mkrepo_on_dev "$tmp/shop"; mkdir "$tmp/blog"
project shop gpt-6.1-sol gpt-6.1-sol
project blog gpt-6.1-sol gpt-6.1-sol
mkdir -p "$H/profiles/developer-shop/bin"
cp bin/run-opencode.sh "$H/profiles/developer-shop/bin/run-opencode.sh"
chmod +x "$H/profiles/developer-shop/bin/run-opencode.sh"
sed -i.bak '/^BACKROOM_PROJECT=/d' "$H/profiles/pm-blog/.env"; rm -f "$H/profiles/pm-blog/.env.bak"
printf 'BACKROOM_REPO=%s\nHERMES_KANBAN_BOARD=shop\n' "$tmp/shop" >> "$H/profiles/pm-shop/.env"
cfg default kanban.max_in_progress 4
cfg default kanban.max_in_progress_per_profile 1
out=$(run_check)
expect ok   "shop: developer runner matches HEAD"
expect ok   "shop: developer runner is executable"
expect FAIL "blog: developer runner is executable"
expect ok   "shop: pm knows its project"
expect FAIL "blog: pm knows its project"
expect ok   "shop: pm knows the repo"
expect FAIL "blog: pm knows the repo"
expect ok   "shop: pm uses the shop board"
expect FAIL "blog: pm uses the blog board"
expect ok   "shop: checkout is on dev"
expect FAIL "blog: checkout is on dev"
expect ok   "default runs 4 tasks at once"
expect ok   "default runs 1 task per profile"
case "$out" in *"INSTALL BROKEN"*) ok "a broken project makes the install broken" ;; *) bad "a broken project makes the install broken" ;; esac

expect FAIL "opencode has the constraint-driven-development skill from HEAD"
expect FAIL "shop: reviewer has the drawio skill from HEAD"
expect FAIL "opencode has the drawio skill from HEAD"
mkdir -p "$tmp/oc/skills"; cp -R opencode/skills/constraint-driven-development "$tmp/oc/skills/"
for r in pm developer reviewer; do
  mkdir -p "$H/profiles/$r-shop/skills/creative"
  cp -R profiles/shared/skills/creative/drawio "$H/profiles/$r-shop/skills/creative/"
done
cp -R profiles/shared/skills/creative/drawio "$tmp/oc/skills/"
out=$(run_check)
expect ok   "opencode has the constraint-driven-development skill from HEAD"
expect ok   "shop: pm has the drawio skill from HEAD"
expect ok   "shop: developer has the drawio skill from HEAD"
expect ok   "shop: reviewer has the drawio skill from HEAD"
expect ok   "opencode has the drawio skill from HEAD"

# The limit follows the number of registered projects: two projects, not 2.
cfg default kanban.max_in_progress 2
out=$(run_check)
expect FAIL "default runs 4 tasks at once"

if [ "$fail" -eq 0 ]; then echo "check_install tests passed"; else exit 1; fi
