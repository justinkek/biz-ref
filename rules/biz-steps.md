# Validation steps

(audience: agents)

Validation steps say what a person does and sees when a piece of work is
done. They are written before the work starts, and they are what the work is
checked against when it is finished.

Write them to `.biz-steps/<name>.md`, one file per piece of work.

## The shape

The file carries one heading, and the steps sit under it:

```
## Validation Steps
```

Never add `## User Story`, `## Risks`, `## Complexity`,
`## Implementation Notes`, or any other heading. The title carries the
summary and the steps carry what it is accepted against, so a user story
adds nothing to them.

One scenario, as a checklist. With one `When`, `AaUser` on its own line, then
`Given`, `When` and `Then` at the same level as `AaUser`, and an `And` nested
one level under the clause it belongs to:

```
- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card for each subscription
	- [ ] And each card shows the renewal date
```

With more than one `When`, each `Then` is nested one level under the `When` it
follows, and its `And` one level under that `Then`, so it reads which action
each outcome belongs to. A `Then` at the top level is refused here, and a nested
`Then` is refused when there is one `When`:

```
- [ ] AaUser
- [ ] Given I have a new note
- [ ] When I write its summary
	- [ ] Then I see the summary first
- [ ] When I write its body
	- [ ] Then the note reads Summary, then Body
		- [ ] And a heading shows only when it has text
```

The first person throughout: `I open`, not `the user opens`.

## A defect

The heading is `## Replication/Validation Steps`, and under it sits one
scenario that reproduces the defect and states the fix. The same shape, with
two additions: the `Then` carries a bold `**(bug)**` and states
what happens today, and an `Instead of` right after it, at the same level as
that `Then` and after any `And` under it, carries a bold `**(fix)**` and states
what should happen:

```
- [ ] AaUser
- [ ] Given a note that holds a fenced code block
- [ ] When I select that text and comment on it
- [ ] Then the comment is saved with the text it is on **(bug)**
	- [ ] And the text in the code block shows no highlight
- [ ] Instead of the same highlight a comment on plain text shows **(fix)**
```

`**(bug)**` goes on the `Then` and nowhere else, and an `Instead of` is only ever
written right after a `Then` that carries it, never nested under it. With more
than one `When`, the bug `Then` and its `Instead of` both sit one level under
their `When`. Everything below about the golden path
and about what a clause may name holds for a defect too.

## Work with no user-facing outcome

Work boxed by its duration rather than its result carries an expected
outcome instead, under the heading `## Expected Outcome`: numbered items
saying what the time should produce, never how it is spent. No scenario, no
`AaUser`.

```
## Expected Outcome

1. A written comparison of the three queue libraries
2. A recommendation, with the reason it wins
```

## One scenario, on the golden path

A piece of work carries the single most important journey through it and
nothing else. An edge case, an error state or a secondary flow is a piece of
work of its own, and the scenario stays where it is.

Wrong - three journeys on one piece of work:

```
- [ ] AaUser
- [ ] Given the sign-in screen is showing a QR code
- [ ] When I scan it with my phone
- [ ] Then the TV transitions to the home screen
- [ ] AaUser
- [ ] Given I pressed "Trouble signing in?"
- [ ] When I reach the fallback sign-in screen
- [ ] Then I see a user code and instructions
- [ ] AaUser
- [ ] Given the fallback screen is showing a user code
- [ ] When I enter the code on the website
- [ ] Then the TV transitions to the home screen
```

Right - the golden path, with the fallback split out:

```
- [ ] AaUser
- [ ] Given I am on the sign-in screen
- [ ] When I scan the QR code with my phone
- [ ] Then the TV transitions to the home screen
```

Where the subject is two-sided by nature - create and delete, open and
close - both sides are the golden path, and neither is split out.

## One requirement to a line

Each line holds one requirement. A line that joins several - a list such as "A, B and C", or "X and Y" naming two things to see - is split into one `And` each, nested under the clause they extend. The guard refuses a line holding a comma-separated list of three or more items and leaves a plain "and" to the reader.

Wrong:

```
- [ ] Then I see a summary of the note
	- [ ] And it names the value for the user and for the business, the budget and what is out of scope
```

Right:

```
- [ ] Then I see a summary of the note
	- [ ] And it names the value and target for the user
	- [ ] And it names the value and target for the business
	- [ ] And it names the budget
	- [ ] And it names what is out of scope
```

## A Given states the requirement, an example shows it

A `Given` states the requirement in general terms. A concrete example of it nests one level under the `Given`, as a step that opens with `(e.g.` and closes with `)`. The example is optional, and a `Given` without one is fine. It is never nested under any other clause.

```
- [ ] AaUser
- [ ] Given a page whose summary is written in this format
	- [ ] (e.g. the onboarding page, written again)
- [ ] When I open the page
- [ ] Then I see the summary first
```

## What a person sees, never how it is built

Every clause describes something a person does or sees.

Wrong:

```
- [ ] AaUser
- [ ] Given I have set region filters in the config
- [ ] When the system calls the ListFoundationModels API
- [ ] Then it filters results by the configured region and returns matching models
```

Right:

```
- [ ] AaUser
- [ ] Given I have set region filters
- [ ] When I open the model selection page
- [ ] Then I see only models available in the configured region
```

None of these belongs in a clause:

- The name of an API or a service
- A file path or a configuration key
- A configuration value, such as an indentation setting or a strict mode flag
- A function, class or component name
- A library or framework name
- A code pattern or an algorithm
- A database query or a schema
- A technical error code

The name of a format a person writes or reads - markdown, CSV, a calendar
invitation - is something they see, not a library, and it stays in the clause.

What turns up about how to build the work while the steps are being written -
which API to call, which approach to take - is not a validation step, and
stays out of the file. The steps say that I see a filtered list, never how the
list is filtered.

## The title

A user-facing feature's title is a short user story:
`AaUser, on <where the person is>, I can <what they can do>`, as in
"AaUser, on the View menu, I can fold and unfold columns". It is a quick
summary, not a copy of the steps, so a minor detail such as a wording tweak is left out of it.

Work that is not user-facing (tech, developer experience, internal) takes
the outcome, not an instruction to build it: "Agents understand
validation steps", not "Teach agents to write validation steps". For work
boxed by its duration, the duration then the topic: `[duration] topic`.

A user-facing defect's title is a short user story too, saying what the person
should see once it is fixed: `AaUser, on <where the person is>, I see <what
should happen>`, as in "AaUser, on a notes page, I see the text stay where it
is while I select it". A defect that is not user-facing keeps the defect as its
title: "Nightly import skips the last row", not "Fix the import".

A title carries no area: not "Menu: ..." and not a "[Menu] ..." prefix. The
area goes in the work's labels instead.

Keep it succinct.

## Steps that are already there

When the file already holds steps, read them before writing. Steps a person
wrote are not reworded unasked:

1. Leave what is there unchanged.
2. Draft the steps this file would have, to every rule here.
3. Offer the draft whole, quoted rather than summarised, since a summary is a
   draft nobody can accept.

When the person's own words already say what changes, make that change and
ask nothing. Their words cover a change when acting on them has one reading:
"move the second scenario out" says that scenario leaves the file, and "have
a look at the second scenario" names no change at all. A change their words
are silent on is still not made unasked.

## Before it is done

1. One heading, the one this kind of work takes, and no other.
2. One scenario, on the golden path, in the first person, with `AaUser` on its
   own line.
3. No clause names anything from the list above. Read each one against it.
4. A defect's `Then` carries `**(bug)**`, with an `Instead of ... **(fix)**` right
   after it and its `And`s, at the same level.
5. An expected outcome says what the time should produce, not how.
6. With more than one `When`, every `Then` is nested under its own, and its `And`
   one level under that. With one `When`, the `Then` stays level with it.
7. Every `When` is something a person can do on a surface they reach. A
   command only an agent runs fails this, whether or not it names anything
   from the list above.
8. Every `And` under a `Then` adds only what I see after that same `When`.
   One that needs its own action, surface or state is a second scenario and is
   split out - and that holds when the change is only implied: "in both
   themes" needs a theme switched, "on the full page" needs that page opened.
9. Every `Then` and every `And` under it is a yes or no two people answer
   alike. A judgement word such as "clearly" or "nicely" fails it.
10. An `And` under a `Given` or a `When` adds a precondition or a step to that
   clause, and is held to that clause's checks instead.
11. Each line holds one requirement, and a list is split into one `And` each.
12. The title matches its kind: a user-facing feature's is `AaUser, on <where>,
    I can <what>`, other work keeps its outcome, a user-facing
    defect's is `AaUser, on <where>, I see <what should happen>`, any other
    defect keeps its defect, boxed work `[duration] topic`, and none opens with an area.
13. A `Given` states the requirement in general terms, and any concrete example of it is one `(e.g. ...)` step nested directly under that `Given`.
