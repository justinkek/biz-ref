# Validation steps

(audience: agents)

Validation steps say what a person does and sees when a piece of work is
done. They are written before the work starts, and they are what the work is
checked against when it is finished.

Write them to `.biz-steps/<name>.md`, one file per piece of work.

## The shape

One scenario, as a checklist. `AaUser` on its own line, then `Given`, `When`
and `Then` at the same level as `AaUser`, and an `And` nested one level under
the clause it belongs to:

```
- [ ] AaUser
- [ ] Given I have active subscriptions
- [ ] When I open the dashboard
- [ ] Then I see a summary card for each subscription
	- [ ] And each card shows the renewal date
```

The first person throughout: `I open`, not `the user opens`.

## A defect

The same shape, with two additions: the `Then` carries `(bug)` and states
what happens today, and an `Instead of` nested under it carries `(fix)` and
states what should happen:

```
- [ ] AaUser
- [ ] Given I am on the settings page
- [ ] When I tap the save button
- [ ] Then the app crashes (bug)
	- [ ] Instead of saving my changes and showing a confirmation (fix)
```

## Work with no user-facing outcome

Work boxed by its duration rather than its result carries an expected
outcome instead: numbered items saying what the time should produce. No
scenario, no `AaUser`.

```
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

## The title

The outcome, not an instruction to build it: "Agents understand validation
steps", not "Teach agents to write validation steps". For a defect, the
defect: "App crashes on save", not "Fix the crash when saving".

## Before it is done

1. One scenario, on the golden path, with `AaUser` on its own line.
2. Every `When` is something a person can do on a surface they reach. A
   command only an agent runs fails this, whether or not it names anything
   from the list above.
3. Every `And` under a `Then` adds only what I see after that same `When`.
   One that needs its own action, surface or state is a second scenario and is
   split out - and that holds when the change is only implied: "in both
   themes" needs a theme switched, "on the full page" needs that page opened.
4. Every `Then` and every `And` under it is a yes or no two people answer
   alike. A judgement word such as "clearly" or "nicely" fails it.
5. An `And` under a `Given` or a `When` adds a precondition or a step to that
   clause, and is held to that clause's checks instead.
