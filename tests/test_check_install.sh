#!/usr/bin/env bash
# Regression tests for the reviewer-model line of tests/check_install.sh, in a
# sandbox: a temporary Hermes home and a stub `hermes`. The real install is
# never touched.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }

mkdir -p "$tmp/stub" "$tmp/h/profiles/pm" "$tmp/oc"
cat > "$tmp/stub/hermes" <<'EOF'
#!/bin/sh
[ "$*" = "-p reviewer config get model.default" ] && printf '%s\n' "${STUB_REV_MODEL-}"
exit 0
EOF
chmod +x "$tmp/stub/hermes"

# rev_line <pm reviewer model> <reviewer's model.default>: the live check's line
# for the reviewer model.
rev_line() {
  printf 'BACKROOM_DEVELOPER_MODEL=d/m\nBACKROOM_REVIEWER_MODEL=%s\n' "$1" > "$tmp/h/profiles/pm/.env"
  HERMES_HOME="$tmp/h" OPENCODE_HOME="$tmp/oc" PATH="$tmp/stub:$PATH" STUB_REV_MODEL="$2" \
    bash tests/check_install.sh 2>&1 | grep -F 'reviewer model is the pm'
}
expect() { # expect <ok|FAIL> <pm model> <reviewer model>
  local line
  line=$(rev_line "$2" "$3")
  case "$line" in
    "$1 "*) ok "reviewer '$3' vs pm '$2' is $1" ;;
    *) bad "reviewer '$3' vs pm '$2' should be $1, got: $line" ;;
  esac
}

expect ok   gpt-6.1-sol gpt-6.1-sol
expect FAIL gpt-6.1-sol gpt-6X1-sol-other
expect FAIL gpt-6.1-sol gpt-6.1-sol-other
expect FAIL gpt-6.1-sol GPT-6.1-SOL
expect ok   'provider/model[fast]' 'provider/model[fast]'
expect FAIL 'provider/model[fast]' 'provider/modelf'

if [ "$fail" -eq 0 ]; then echo "check_install tests passed"; else exit 1; fi
