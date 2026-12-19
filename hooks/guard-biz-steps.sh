#!/usr/bin/env bash

payload="$(cat)"

. "$(dirname "$0")/lib/tool.sh"
. "$(dirname "$0")/lib/permission.sh"

command -v jq >/dev/null 2>&1 || exit 0

# Every client's write reaches here in the same shape, so the rules below read
# the text added and never a client's own field names.
written="$(tool_entries "$payload" | jq --raw-output '.added // empty')"
[ -n "$written" ] || exit 0

refusals=""

refuse() {
  refusals="${refusals}
  - ${1}
    ${2}"
}

# The words a clause cannot be checked against, because two people reading the
# same screen would not answer the same way.
JUDGEMENT='clearly|nicely|properly|correctly|easily|intuitively|seamlessly|appropriately|gracefully'

# A write is validation steps when it carries the actor line or a Given clause.
# Anything else is prose, and the guard says nothing about it.
is_steps=0
while IFS= read -r line; do
  case "$line" in
  *"- [ ] AaUser"* | *"- [ ] Given "*) is_steps=1; break ;;
  esac
done <<EOF
$written
EOF
[ "$is_steps" -eq 1 ] || exit 0

# The steps are the whole of the file, so these headings never sit beside them.
while IFS= read -r line; do
  case "$line" in
  "## User Story"* | "## Risks"* | "## Complexity"* | "## Implementation Notes"*)
    refuse "$line" "is a heading the steps are never written beside"
    ;;
  esac
done <<EOF
$written
EOF

actors=0
clause=""
then_is_bug=0
bug_line=""
bug_answered=0

indented() {
  case "$1" in
  "	"*) return 0 ;;
  "  "*) return 0 ;;
  *) return 1 ;;
  esac
}

keyword_of() {
  case "${1#*- \[ \] }" in
  AaUser*) printf 'AaUser' ;;
  Given*) printf 'Given' ;;
  When*) printf 'When' ;;
  Then*) printf 'Then' ;;
  And*) printf 'And' ;;
  "Instead of"*) printf 'Instead of' ;;
  *) printf '' ;;
  esac
}

while IFS= read -r line; do
  case "$line" in
  *"- [ ] "*) ;;
  *) continue ;;
  esac

  word="$(keyword_of "$line")"
  if [ -z "$word" ]; then
    refuse "$line" "opens on none of AaUser, Given, When, Then, And or Instead of"
    continue
  fi

  case "$word" in
  AaUser | Given | When | Then)
    if indented "$line"; then
      refuse "$line" "is nested, and ${word} sits at the same level as AaUser"
    fi
    ;;
  And | "Instead of")
    if ! indented "$line"; then
      refuse "$line" "sits at the top level, and ${word} is nested under the clause it belongs to"
    fi
    ;;
  esac

  case "$word" in
  AaUser)
    rest="${line#*- \[ \] AaUser}"
    [ -z "${rest//[[:space:]]/}" ] ||
      refuse "$line" "carries more than the actor, and AaUser sits on its own line"
    actors=$((actors + 1))
    [ "$actors" -gt 1 ] && refuse "$line" "opens a second scenario, and one piece of work carries one"
    clause="AaUser"
    ;;
  Given)
    [ "$clause" = "AaUser" ] || [ "$clause" = "Given" ] ||
      refuse "$line" "follows ${clause:-nothing}, and Given follows AaUser"
    clause="Given"
    ;;
  When)
    [ "$clause" = "Given" ] || [ "$clause" = "When" ] ||
      refuse "$line" "follows ${clause:-nothing}, and When follows Given"
    clause="When"
    ;;
  Then)
    [ "$clause" = "When" ] || [ "$clause" = "Then" ] ||
      refuse "$line" "follows ${clause:-nothing}, and Then follows When"
    clause="Then"
    then_is_bug=0
    ;;
  esac

  # A clause says what I do and see, so it opens in the first person.
  case "$line" in
  *" the user "* | *" a user "* | *" the system "* | *" users "*)
    refuse "$line" "names a third person, and a clause is written as I"
    ;;
  esac

  # A defect states what happens today and what should happen instead.
  case "$line" in
  *"(bug)"*)
    if [ "$word" = "Then" ]; then
      bug_line="$line"
      bug_answered=0
      then_is_bug=1
    else
      refuse "$line" "is marked (bug), and only a Then says what happens today"
    fi
    ;;
  esac
  if [ "$word" = "Instead of" ]; then
    case "$line" in
    *"(fix)"*) bug_answered=1 ;;
    *) refuse "$line" "states what should happen instead without marking it (fix)" ;;
    esac
    [ "$clause" = "Then" ] && [ "$then_is_bug" -eq 1 ] ||
      refuse "$line" "answers no Then marked (bug), and Instead of is nested under one"
  fi

  # A Then, and an And under one, is a yes or no two people answer alike.
  case "$word" in
  Then | And | "Instead of")
    judged="$(printf '%s' "$line" | grep --extended-regexp --only-matching --ignore-case "\b($JUDGEMENT)\b" | head -n 1)"
    [ -n "$judged" ] && refuse "$line" "is settled by a judgement of '${judged}', not by a yes or no two people answer alike"
    ;;
  esac
done <<EOF
$written
EOF

if [ -n "$bug_line" ] && [ "$bug_answered" -eq 0 ]; then
  refuse "$bug_line" "marks what happens today (bug) with no Instead of ... (fix) nested under it"
fi

[ -n "$refusals" ] || exit 0

hook_permission deny "This write breaks a rule $(plugin_folder rules)/biz-steps.md states:${refusals}

Read that file, fix each line named above, and write again."
exit 0
