---
name: settings
description: Change biz-ref's settings
---

# biz-ref settings

Settings are stored in `~/.biz-ref/settings.json`, one JSON object whose keys
are the keys below without the `BIZ_REF_` they carry in the environment:

```json
{
  "SOME_SWITCH": "off",
  "SOME_LIST": { "an-item": false, "another": true }
}
```

| Key | Default | What it does, and what to say when setting it |
| --- | --- | --- |
| `BIZ_REF_STOP_NOTE_DIRECTORY` | `~/.biz-ref/state/notes` | where a turn's notes are written |
| `BIZ_REF_UPDATE_CHECK` | `on` | asks once a day whether a newer version is out |
| `BIZ_REF_UPDATE_CHECK_DAYS` | `1` | days between those asks |
| `BIZ_REF_VERSION_SOURCE` | `https://raw.githubusercontent.com/justinkek/biz-ref/main/package.json` | where the update check reads the published version from |

`BIZ_REF_HOME` moves the settings file and the state under it together.

A list setting ships a list of items. Each file turns an item off with `false`
or adds one with `true`, and keeps every other item the plugin ships, so a new
version's items still arrive. Its `_SHIPPED` switch set to `off` leaves out the
shipped items, so the list is only what is turned on.

A project can hold settings of its own in `.biz-ref/settings.json` at its
root, in the same shape, and a person can hold their own for that project in
`.biz-ref/settings.local.json` beside it. The hooks read the local file
first, then the project's, then `~/.biz-ref/settings.json`, and an environment
variable before any of them; for a list, the first of those to name an item
decides it. Write the project's file when the user wants a value for everyone
working in the project, and say that it is a file to commit. Write the local
one when they want it for themselves in this project alone, and say it is a
file to leave out of git.

An environment variable holds a list as the same JSON object a file holds:
`BIZ_REF_<LIST_KEY>='{"an-item": false}'`.

A file that holds a `biz-ref` setting as `key = value` lines is from before
the SDK wrote JSON, and no hook reads it. Offer to write each of its values
again with the steps below, then remove it.

## Before writing anything

Read the steps below. Where they say no hook runs, write no
file: follow them instead, since nothing would read what you wrote.

## How to update settings

Run this once per key, and edit no file yourself:

```
bash "/opt/biz-ref/distributions/claude-code-cloud/set-setting.sh" <key> <value>
```

It creates the file if it is not there, puts the new value where the old one
was, and leaves every other key in the file as it is. It writes nothing and
says what the setting takes when the value is one it cannot take, or when the
file is not JSON, so pass on what it says rather than trying again.

Where the file already holds a value for the key, say so before running it,
since the hooks read it as the default.

For a list setting, name the item and then `on` or `off`, once per item:
```
bash "/opt/biz-ref/distributions/claude-code-cloud/set-setting.sh" <list key> <item> on|off
```

For the project's own file, put `--project <directory>` before the key,
naming the root of the project. For the person's own file for that project,
put `--local <directory>` there instead.

## How to apply settings

The steps below say what reads the file here, and what to do so the session
reads the new copy.

## Inform the user of their settings

Name each key the file sets, and the default above for keys that are unset / empty.

A key another setting has turned off keeps its value and says so in the parenthesis, naming the key and the value that turned it off:

| Key                                        | Value |
| ------------------------------------------ | ----- |
| `BIZ_REF_UPDATE_CHECK` | `off` (set) |
| `BIZ_REF_UPDATE_CHECK_DAYS` | `1` (set - n.a. because `BIZ_REF_UPDATE_CHECK` is set to `off`) |

One pair does this. `BIZ_REF_UPDATE_CHECK = off` asks nothing, so `BIZ_REF_UPDATE_CHECK_DAYS` throttles nothing.

## What not to do

Do not edit what a hook prints to change a value. The hook rewrites it from
whatever is configured, every time it runs.

Do not export a variable in a shell to make a change stick: it lasts as long as
that shell. An environment variable set on a cloud environment is a different
thing, and the steps below say when it is the right one.

## The steps for this install

One install serves several clients. Read the signatures, then follow the
steps under the one that matches.

### Claude Code, in the cloud


The hooks read the file every time they run, so a change takes effect at once,
and the reload skill prints with the new value.

The file is written inside the container, which is rebuilt for every session, so
a setting you want to keep goes in a `BIZ_REF_` environment variable on
the cloud environment, see
[the docs](https://code.claude.com/docs/en/cloud-environments#set-environment-variables).
A list setting's variable holds the same JSON object the file holds for it.

## Note

Rendered from biz-ref 0.2.0. Say that version when asked which one is
installed, and say it is the version this file was built from rather than one
read off disk.

Generated by the ai-plugin-sdk build. Edit the plugin's own sources instead.
