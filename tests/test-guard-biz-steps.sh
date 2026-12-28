#!/usr/bin/env bash

REPOSITORY="$(cd "$(dirname "$0")/.." && pwd)"
BUILT="${BIZ_REF_BUILT:-$REPOSITORY/distributions}"
GUARD="$BUILT/claude/hooks/guard-biz-steps.sh"
RULES="$BUILT/claude/rules/biz-steps.md"

pass=0
fail=0

verdict() {
  jq --null-input --arg content "$1" \
    '{tool_name:"Write",tool_input:{file_path:"/steps.md",content:$content}}' |
    bash "$GUARD"
}

assert_refuses() {
  local label="$1" content="$2"
  if verdict "$content" | grep --quiet --fixed-strings '"deny"'; then
    printf "  OK  %s\n" "$label"
    pass=$((pass + 1))
  else
    printf "  KO  %s — the guard let it through\n" "$label"
    fail=$((fail + 1))
  fi
}

assert_allows() {
  local label="$1" content="$2"
  if verdict "$content" | grep --quiet --fixed-strings '"deny"'; then
    printf "  KO  %s — the guard refused it for '%s'\n" "$label" \
      "$(verdict "$content" | jq --raw-output '.hookSpecificOutput.permissionDecisionReason')"
    fail=$((fail + 1))
  else
    printf "  OK  %s\n" "$label"
    pass=$((pass + 1))
  fi
}

assert_names() {
  local label="$1" file="$2" needle="$3"
  if grep --quiet --fixed-strings -e "$needle" "$file"; then
    printf "  OK  %s\n" "$label"
    pass=$((pass + 1))
  else
    printf "  KO  %s — no '%s' in %s\n" "$label" "$needle" "$file"
    fail=$((fail + 1))
  fi
}

GOLDEN='- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card for each subscription
	- [ ] And each card shows the renewal date'

DEFECT='- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button
- [ ] Then the app crashes **(bug)**
- [ ] Instead of saving my changes and showing a confirmation **(fix)**'

DEFECT_PLAIN='- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button
- [ ] Then the app crashes (bug)
- [ ] Instead of saving my changes and showing a confirmation (fix)'

MULTI='- [ ] AaUser
- [ ] Given I have a new note
- [ ] When I write its summary
- [ ] Then I see the summary first
- [ ] When I write its body
- [ ] Then the note reads Summary, then Body
	- [ ] And a heading shows only when it has text'

printf "Test group: a scenario in the format passes\n"

assert_allows "the golden path" "$GOLDEN"
assert_allows "a defect, with its fix right after the bug, both in bold" "$DEFECT"
assert_allows "a defect with the plain marks older pages carry" "$DEFECT_PLAIN"
assert_allows "a defect with an And under its bug, the fix after it" '- [ ] AaUser
- [ ] Given a note that holds a fenced code block
- [ ] When I select that text and comment on it
- [ ] Then the comment is saved with the text it is on **(bug)**
	- [ ] And the text in the code block shows no highlight
- [ ] Instead of the same highlight a comment on plain text shows **(fix)**'
assert_allows "two Whens, each Then level with its When, an And under its Then" "$MULTI"
assert_allows "two Whens and a defect, the fix level with its bug" '- [ ] AaUser
- [ ] Given I have a new note
- [ ] When I write its summary
- [ ] Then I see the summary last **(bug)**
- [ ] Instead of the summary first **(fix)**
- [ ] When I write its body
- [ ] Then the note reads Summary, then Body'
assert_allows "prose carrying no steps" "Some notes about the work, naming no scenario."

printf "\nTest group: one scenario to a piece of work\n"

assert_refuses "a second actor line" "$GOLDEN
- [ ] AaUser
- [ ] Given I am signed out
- [ ] When I open the dashboard
- [ ] Then I see the sign-in page"

printf "\nTest group: the clauses and their nesting\n"

assert_refuses "a When before any Given" '- [ ] AaUser
- [ ] When I open the dashboard
- [ ] Then I see a summary card'

assert_refuses "a Then before any When" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] Then I see a summary card'

assert_refuses "a Given nested under the actor" '- [ ] AaUser
	- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card'

assert_refuses "an And at the top level" "$GOLDEN
- [ ] And each card shows the renewal date"

assert_refuses "a checklist line opening on none of the keywords" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] Open the dashboard
- [ ] Then I see a summary card'

printf "\nTest group: every step is a checkbox\n"

refusal() { verdict "$1" | jq --raw-output '.hookSpecificOutput.permissionDecisionReason // empty'; }

PLAIN_UNDER_ACTOR='- [ ] AaUser
  - Given I have active subscriptions
  - When I open the dashboard
  - Then I see a summary card
    - And each card shows the renewal date'
assert_refuses "plain bullets under an actor that has its checkbox" "$PLAIN_UNDER_ACTOR"
said="$(refusal "$PLAIN_UNDER_ACTOR")"
named=0
for word in Given When Then And; do
  printf '%s' "$said" | grep --quiet --extended-regexp -e "^  - +- $word " && named=$((named + 1))
done
if [ "$named" -eq 4 ]; then
  printf "  OK  the refusal names each of the four\n"
  pass=$((pass + 1))
else
  printf "  KO  the refusal names %s of the four: %s\n" "$named" "$said"
  fail=$((fail + 1))
fi

assert_refuses "steps with no checkbox at all" "${GOLDEN//- \[ \] /- }"
assert_refuses "steps with stars for bullets" "${GOLDEN//- \[ \] /* }"

ONE_PLAIN='- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card
	- And each card shows the renewal date'
said="$(refusal "$ONE_PLAIN")"
if [ "$(printf '%s' "$said" | grep --count "no checkbox")" -eq 1 ] && [ "$(printf '%s' "$said" | grep --count '^  - ')" -eq 1 ]; then
  printf "  OK  one plain And is refused, and it alone\n"
  pass=$((pass + 1))
else
  printf "  KO  one plain And is refused, and it alone: %s\n" "$said"
  fail=$((fail + 1))
fi

assert_allows "steps already ticked" "${GOLDEN//- \[ \] /- [x] }"
assert_allows "a plain bullet in a fold under the steps" "$GOLDEN

<details>
<summary>Details</summary>
	- When the page is slow, the cards load one by one
</details>"
assert_allows "a plain bullet under the next heading" "$GOLDEN

## Notes

- Given the time left, the filter waits"
assert_allows "a sketch of steps in a code block" "$GOLDEN

\`\`\`
- Given I open a lesson
\`\`\`"
assert_allows "a list of titles that name the actor" "- AaUser, on the View menu, I can fold columns
- AaUser, on the dashboard, I can filter cards"

printf "\nTest group: a Then is always level with its When\n"

assert_allows "a Then after a When that has an example" '- [ ] AaUser
- [ ] Given I have a new note
- [ ] When I write its summary
	- [ ] (e.g. one line on what it is for)
- [ ] Then I see the summary first
	- [ ] And I see no other heading'

assert_refuses "a Then nested under its When" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
	- [ ] Then I see a summary card for each subscription'

assert_refuses "a Then nested under the second of two Whens" '- [ ] AaUser
- [ ] Given I have a new note
- [ ] When I write its summary
- [ ] Then I see the summary first
- [ ] When I write its body
	- [ ] Then the note reads Summary, then Body'

assert_refuses "an And level with its Then" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card for each subscription
- [ ] And each card shows the renewal date'

assert_refuses "an And two levels under its Then" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card for each subscription
		- [ ] And each card shows the renewal date'

nested='- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
	- [ ] Then I see a summary card'
if verdict "$nested" | jq --raw-output '.hookSpecificOutput.permissionDecisionReason' | grep --quiet --fixed-strings -e '- [ ] Then I see a summary card'; then
  printf "  OK  the refusal names the line\n"
  pass=$((pass + 1))
else
  printf "  KO  the refusal does not name the line\n"
  fail=$((fail + 1))
fi

printf "\nTest group: one requirement to a line\n"

assert_refuses "a comma-separated list with an and" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card
	- [ ] And each card shows the name, the price and the renewal date'

assert_refuses "a comma-separated list with no and" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card
	- [ ] And each card shows the name, the price, the renewal date'

assert_allows "a plain and between two things" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card
	- [ ] And each card shows the name and the price'

assert_allows "one requirement to each And" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card
	- [ ] And each card shows the name
	- [ ] And each card shows the price
	- [ ] And each card shows the renewal date'

printf "\nTest group: an example on a line of its own\n"

assert_allows "an example nested under a Given" '- [ ] AaUser
- [ ] Given a page whose summary is written in this format
	- [ ] (e.g. the onboarding page, written again)
- [ ] When I open the page
- [ ] Then I see the summary first'

assert_allows "a Given with no example" '- [ ] AaUser
- [ ] Given a page whose summary is written in this format
- [ ] When I open the page
- [ ] Then I see the summary first'

assert_allows "an example nested under a When, with a list in it" '- [ ] AaUser
- [ ] Given a page whose summary is written in this format
- [ ] When its summary joins three requirements in one line
	- [ ] (e.g. the budget, the target and what is out of scope)
- [ ] Then I see the line it is refused for'

assert_allows "an example nested under a Then and under its And" '- [ ] AaUser
- [ ] Given a page whose summary is written in this format
- [ ] When I open the page
- [ ] Then I see the summary first
	- [ ] (e.g. the onboarding page)
	- [ ] And I see its owner
		- [ ] (e.g. Dana)'

assert_refuses "an example level with the Then it shows" '- [ ] AaUser
- [ ] Given a page whose summary is written in this format
- [ ] When I open the page
- [ ] Then I see the summary first
- [ ] (e.g. the onboarding page)'

assert_refuses "a second example under one step" '- [ ] AaUser
- [ ] Given a page whose summary is written in this format
	- [ ] (e.g. the onboarding page)
	- [ ] (e.g. the billing page)
- [ ] When I open the page
- [ ] Then I see the summary first'

for words in "such as the onboarding page" "for example the onboarding page" "(e.g. the onboarding page)"; do
  assert_refuses "an example inside a step, as $words" "- [ ] AaUser
- [ ] Given a page whose summary is written in this format, $words
- [ ] When I open the page
- [ ] Then I see the summary first"
done

assert_refuses "an example that does not close" '- [ ] AaUser
- [ ] Given a page whose summary is written in this format
	- [ ] (e.g. the onboarding page, written again
- [ ] When I open the page
- [ ] Then I see the summary first'

assert_refuses "an example at the top level" '- [ ] AaUser
- [ ] Given a page whose summary is written in this format
- [ ] (e.g. the onboarding page)
- [ ] When I open the page
- [ ] Then I see the summary first'

printf "\nTest group: the first person\n"

assert_refuses "a clause naming the user" '- [ ] AaUser
- [ ] Given the user has active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card'

assert_refuses "a clause naming the system" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then the system returns a summary card'

printf "\nTest group: a defect says what should happen instead\n"

assert_refuses "a bug with no fix under it" '- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button
- [ ] Then the app crashes (bug)'

assert_refuses "a bold bug with no fix under it" '- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button
- [ ] Then the app crashes **(bug)**'

assert_refuses "a bold Instead of with no (fix) in it" '- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button
- [ ] Then the app crashes **(bug)**
	- [ ] Instead of saving my changes **(fixed)**'

assert_refuses "a bold (bug) on a clause that is not a Then" '- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button **(bug)**
- [ ] Then the app crashes **(bug)**
- [ ] Instead of saving my changes **(fix)**'

assert_refuses "an Instead of that is not marked (fix)" '- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button
- [ ] Then the app crashes (bug)
- [ ] Instead of saving my changes'

assert_refuses "an Instead of nested under the bug Then" '- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button
- [ ] Then the app crashes **(bug)**
	- [ ] Instead of saving my changes and showing a confirmation **(fix)**'

assert_refuses "an Instead of after a Then that is not marked (bug)" '- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button
- [ ] Then the app crashes
- [ ] Instead of saving my changes and showing a confirmation (fix)'

assert_refuses "an Instead of that does not follow the bug Then" '- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button
- [ ] Instead of the cancel button (fix)
- [ ] Then the app crashes (bug)
- [ ] Instead of saving my changes and showing a confirmation (fix)'

assert_refuses "a (bug) on a clause that is not a Then" '- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button (bug)
- [ ] Then the app crashes (bug)
- [ ] Instead of saving my changes and showing a confirmation (fix)'

printf "\nTest group: the actor sits on its own line\n"

assert_refuses "an actor line carrying a clause" '- [ ] AaUser, Given I have active subscriptions
- [ ] Given I am signed in
- [ ] When I open the dashboard
- [ ] Then I see a summary card'

printf "\nTest group: the steps are the whole of the file\n"

assert_allows "the steps under their own heading" "## Validation Steps

$GOLDEN"

assert_allows "a defect under its own heading" "## Replication/Validation Steps

$DEFECT"

for heading in "User Story" "Risks" "Complexity" "Implementation Notes"; do
  assert_refuses "a $heading heading beside the steps" "## $heading

Some words.

## Validation Steps

$GOLDEN"
done

assert_allows "one of those headings in prose carrying no steps" "## Risks

Some notes about the work, naming no scenario."

printf "\nTest group: a yes or no, not a judgement\n"

assert_refuses "a Then settled by a judgement" '- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then the cards are clearly laid out'

printf "\nTest group: the guard states none of the rules itself\n"

assert_names "the rules carry the actor line" "$RULES" '- [ ] AaUser'
assert_names "the rules say every line is a checkbox" "$RULES" 'Every line is a checkbox'
assert_names "the rules carry the heading" "$RULES" '## Validation Steps'
assert_names "the rules carry a defect's heading" "$RULES" '## Replication/Validation Steps'
assert_names "the rules carry the heading for work boxed by its duration" "$RULES" '## Expected Outcome'
assert_names "the rules name the headings never added" "$RULES" '## User Story'
assert_names "the rules cover steps that are already there" "$RULES" '## Steps that are already there'
assert_names "the rules carry a user-facing title as a short user story" "$RULES" \
  '"AaUser, on the View menu, I can fold and unfold columns"'
assert_names "the rules keep the outcome as the title of work no person uses" "$RULES" \
  'the outcome, not an instruction to build it'
assert_names "the rules write a defect's marks in bold" "$RULES" '**(bug)**'
assert_names "the rules write the fix's mark in bold" "$RULES" '**(fix)**'
assert_names "the rules title a user-facing defect as a short user story" "$RULES" \
  'AaUser, on <where the person is>, I see'
assert_names "the rules keep the defect as the title of one no person sees" "$RULES" \
  'Nightly import skips the last row'
assert_names "the rules keep an area out of a title" "$RULES" \
  'A title carries no area'
assert_names "the rules put the area in the labels" "$RULES" \
  'labels instead'
assert_names "the guard points a refusal back at the rules" \
  "$GUARD" '/biz-steps.md states'

printf "\n%d passed, %d failed\n" "$pass" "$fail"
[ "$fail" -eq 0 ]
