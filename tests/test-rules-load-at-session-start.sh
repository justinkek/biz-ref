#!/usr/bin/env bash

REPOSITORY="$(cd "$(dirname "$0")/.." && pwd)"
BUILT="${BIZ_REF_BUILT:-$REPOSITORY/distributions}"
LOADER="$BUILT/claude/hooks/load-rules.sh"
RULES="$BUILT/claude/rules"
TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT

pass=0
fail=0

assert() {
  local label="$1" outcome="$2" detail="$3"
  if [ "$outcome" = "0" ]; then
    printf "  OK  %s\n" "$label"
    pass=$((pass + 1))
  else
    printf "  KO  %s — %s\n" "$label" "$detail"
    fail=$((fail + 1))
  fi
}

payload="$(jq --null-input --compact-output \
  '{hook_event_name:"SessionStart",session_id:"test-load",source:"startup"}')"
printed="$(printf '%s' "$payload" | bash "$LOADER" 2>/dev/null)"

printf "Test group: the pointer reaches the session\n"

printf '%s' "$printed" | grep --quiet --fixed-strings "Validation steps"
assert "the loader prints the heading" "$?" "no such heading on stdout"

printf '%s' "$printed" | grep --quiet --fixed-strings "$RULES/biz-steps.md"
assert "the pointer carries an absolute path" "$?" \
  "it printed '$(printf '%s' "$printed" | grep 'biz-steps.md')', and an installed copy is unpacked elsewhere"

printf '%s' "$printed" | grep --quiet --extended-regexp '(^| )rules/biz-steps\.md'
[ "$?" = "1" ]
assert "and no relative one is left beside it" "$?" "a relative path reached the session too"

printf '%s' "$printed" | grep --quiet --fixed-strings '{biz-steps}'
[ "$?" = "1" ]
assert "the placeholder is filled in" "$?" "the placeholder reached the session unfilled"

printf "\nTest group: no rules file, no output\n"

mkdir -p "$TMPDIR/hooks"
cp -R "$BUILT/claude/hooks/." "$TMPDIR/hooks/"
absent="$(cd "$TMPDIR" && printf '%s' "$payload" | bash "$TMPDIR/hooks/load-rules.sh" 2>/dev/null)"
status="$?"

[ "$status" = "0" ]
assert "it exits 0 with no rules beside it" "$?" "exited $status"

[ -z "$absent" ]
assert "it prints nothing with no rules beside it" "$?" "printed '$absent'"

printf "\n%d passed, %d failed\n" "$pass" "$fail"
[ "$fail" -eq 0 ]
