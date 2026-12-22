<h1 align="center">biz-ref</h1>

<p align="center">validation steps for humans</p>

## 1. What it is

`rules/biz-steps.md` states one format for validation steps: one scenario on the golden path, written in the first person, in what a person does and sees rather than in how the system delivers it. A defect and work boxed by its duration each have a shape of their own, and steps a person already wrote are not reworded unasked. It goes to `.biz-steps/<name>.md`, one file per piece of work.

`hooks/guard-biz-steps.sh` holds a write to that format. It reads the text a session is about to write and denies the write when a clause breaks a rule the file states, naming each line it refused.

## 2. How it works

| File                       | When it runs              | What it does                                                      |
| -------------------------- | ------------------------- | ----------------------------------------------------------------- |
| `rules/biz-ref.md`         | session start             | points the session at `rules/biz-steps.md`, by its installed path |
| `hooks/guard-biz-steps.sh` | before an edit or a write | denies a write whose steps break the format                       |

The guard checks what a machine can check: one scenario to a piece of work, the order of the Given, When and Then clauses, what sits at the top level and what is nested under it (with more than one `When`, each `Then` nests under its `When`), `AaUser` on its own line, the first person, a defect's `**(bug)**` on a `Then` (plain `(bug)` on older pages passes too) and answered by an `Instead of ... **(fix)**` right after it at the same level, a judgement word where a yes or no belongs, and a `## User Story`, `## Risks`, `## Complexity` or `## Implementation Notes` heading written beside the steps. Everything else stays a rule in the file.

## 3. Install

<!-- ai-plugin-sdk install -->

Copy/paste into your CLI prompt:

```text
Install the biz-ref plugin from https://github.com/justinkek/biz-ref, refer to the repo's INSTALL.md for instructions.
```

Or 🔗 [check the installation instructions](INSTALL.md).

See 🔗 [product compatibility](COMPATIBILITY.md) for what installation,
hooks and reloads support on each product and surface.

<!-- ai-plugin-sdk install end -->

## 4. Tests

    tests/run-tests

The plugin's own behaviour is above. The SDK's suite runs against it too:

    ../ai-plugin-sdk/tests/run-tests "$PWD"
