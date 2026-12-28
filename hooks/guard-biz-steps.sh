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

# Whether a line is a plain bullet that opens on one of the words a step opens
# on. The actor stands alone, so a list of titles is not read as steps.
plain_step='^[[:space:]]*[-*] (AaUser[[:space:]]*$|(Given|When|Then|And|Instead of) |\(e\.g\.)'
plain_actor='^[[:space:]]*[-*] AaUser[[:space:]]*$'

# A write is validation steps when it carries the actor line or a Given clause.
# Anything else is prose, and the guard says nothing about it.
is_steps=0
while IFS= read -r line; do
  case "$line" in
  *"- [ ] AaUser"* | *"- [ ] Given "*) is_steps=1; break ;;
  esac
  [[ "$line" =~ $plain_actor ]] && { is_steps=1; break; }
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

# Every step is a checkbox. A plain bullet is a step from the actor line to the
# next heading or fold, code blocks left out, and is read below as if it had its
# checkbox, so one refusal names everything there is to fix.
boxed=""
in_steps=0
in_code=0
while IFS= read -r line; do
  case "$line" in
  *"- [ ] AaUser"* | *"- [x] AaUser"*) in_steps=1 ;;
  *'```'*) in_code=$((1 - in_code)) ;;
  "#"* | *"<details"*) [ "$in_code" -eq 1 ] || in_steps=0 ;;
  esac
  if [ "$in_code" -eq 0 ]; then
    [[ "$line" =~ $plain_actor ]] && in_steps=1
    if [ "$in_steps" -eq 1 ] && [[ "$line" =~ $plain_step ]]; then
      refuse "$line" "has no checkbox, and every step is one, written - [ ]"
      indent="${line%%[-*] *}"
      line="${indent}- [ ] ${line#"$indent"??}"
    fi
  fi
  boxed="${boxed}${line}
"
done <<EOF
$written
EOF
written="$boxed"

actors=0
clause=""
bug_line=""
bug_answered=0
bug_depth=0
after_bug=0
# The level of the step above, and -1 where no example may follow.
above=-1

# How many levels a line is nested: a tab or two spaces is one level.
depth_of() {
  local rest="${1%%- \[ \] *}" tabs=0 spaces=0
  while [ -n "$rest" ]; do
    case "$rest" in
    "	"*) tabs=$((tabs + 1)); rest="${rest#?}" ;;
    " "*) spaces=$((spaces + 1)); rest="${rest#?}" ;;
    *) break ;;
    esac
  done
  printf '%d' $((tabs + spaces / 2))
}

keyword_of() {
  case "${1#*- \[ \] }" in
  AaUser*) printf 'AaUser' ;;
  Given*) printf 'Given' ;;
  When*) printf 'When' ;;
  Then*) printf 'Then' ;;
  And*) printf 'And' ;;
  "Instead of"*) printf 'Instead of' ;;
  "(e.g."*) printf 'Example' ;;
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
    refuse "$line" "opens on none of AaUser, Given, When, Then, And, Instead of or (e.g. ...)"
    continue
  fi

  depth="$(depth_of "$line")"
  case "$word" in
  Example)
    # An example shows the step right above it, and nothing else.
    [ "$above" -ge 0 ] && [ "$depth" -eq $((above + 1)) ] ||
      refuse "$line" "is an example, and (e.g. ...) nests one level directly under the step it shows"
    case "$line" in
    *")") ;;
    *) refuse "$line" "opens with (e.g. and does not close with )" ;;
    esac
    ;;
  AaUser | Given | When | Then)
    if [ "$depth" -ne 0 ]; then
      refuse "$line" "is nested, and ${word} sits at the same level as AaUser"
    fi
    ;;
  And)
    [ "$depth" -eq 1 ] ||
      refuse "$line" "is at the wrong level, and And sits one level under the clause it extends"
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
    [ "$clause" = "Given" ] || [ "$clause" = "When" ] || [ "$clause" = "Then" ] ||
      refuse "$line" "follows ${clause:-nothing}, and When follows Given or the Then of the When before it"
    clause="When"
    ;;
  Then)
    [ "$clause" = "When" ] || [ "$clause" = "Then" ] ||
      refuse "$line" "follows ${clause:-nothing}, and Then follows When"
    clause="Then"
    after_bug=0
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
      bug_depth="$depth"
      after_bug=1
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
    if [ "$after_bug" -ne 1 ]; then
      refuse "$line" "does not follow a Then marked (bug) and its Ands, and Instead of comes right after them"
    elif [ "$depth" -gt "$bug_depth" ]; then
      refuse "$line" "is nested under the Then marked (bug), and Instead of sits at the same level as it"
    elif [ "$depth" -lt "$bug_depth" ]; then
      refuse "$line" "sits above the Then marked (bug), and Instead of sits at the same level as it"
    fi
    after_bug=0
  elif [ "$word" != "And" ] && [ "$word" != "Then" ]; then
    after_bug=0
  fi

  # A line holds one requirement, so a list of three or more is split into one
  # And each. A plain "and" is left alone, since a machine cannot tell two
  # things to see from one thing with two parts.
  text="${line#*- \[ \] }"
  commas="${text//[^,]/}"
  if [ "$word" = "Example" ]; then
    :
  elif [ "${#commas}" -ge 2 ] || { [ "${#commas}" -eq 1 ] && [[ "$text" == *", "*" and "* ]]; }; then
    refuse "$line" "joins three or more items in a list, and a line holds one requirement, so each is an And of its own"
  fi

  # An example sits on a line of its own, so the step reads as the requirement.
  if [ "$word" != "Example" ]; then
    case "$text" in
    *" such as "* | *" for example"* | *"e.g."*)
      refuse "$line" "holds an example, and an example is a step of its own, (e.g. ...), one level under this one"
      ;;
    esac
  fi

  case "$word" in
  Example | AaUser) above=-1 ;;
  *) above="$depth" ;;
  esac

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
  refuse "$bug_line" "marks what happens today (bug) with no Instead of ... (fix) right after it"
fi

[ -n "$refusals" ] || exit 0

hook_permission deny "This write breaks a rule $(plugin_folder rules)/biz-steps.md states:${refusals}

Read that file, fix each line named above, and write again."
exit 0
