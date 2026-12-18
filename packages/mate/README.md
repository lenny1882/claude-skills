# mate

Type `mate`, `bruv` or `dude` after an answer that missed the point, and
Claude answers again with that fault fixed. Each word is its own skill for one
kind of miss, so Claude checks for that fault alone:

- **`mate`** — several questions or decisions bundled into one reply.
- **`bruv`** — off on a tangent: out of the session's mode or subject.
- **`dude`** — not a plain answer: a page for a yes/no question, or the
  mechanism when the question asks about the outcome.

One word asks for the redo, in place of several messages.

Part of [claude-skills](https://github.com/lenny1882/claude-skills), which holds several packages
that are each versioned, released and installed on their own.

## What you actually see

`mate`, `bruv` or `dude` as the whole message, with or without a slash, any
case, trailing punctuation allowed. The reply's first line names what went
wrong, for example "That went off into build work; the question was what is
left to plan." Then:

- **`mate`:** the first question or decision only, laid out as what it is,
  what happens now, and the options with a recommendation. Claude waits for
  your answer before giving the next. A run of commands meant to be pasted
  together is never split. The item layout is the same as `/again`'s and
  `/one-by-one`'s, kept in step by the tests.
- **`bruv`:** the answer to the question, inside the session's mode. If the
  tangent changed files or ran commands, they are listed first; nothing is
  undone unless you say so.
- **`dude`:** the yes/no or the fact, plus at most one line on why; or, for
  an answer that explained the mechanism, the outcome in plain words.

A message that merely contains the word — "thanks mate", "mate, why?" — is
left alone.

## Install

Needs `curl`, `tar` and `jq`. From the newest release:

    v=$(curl -fsSL https://raw.githubusercontent.com/lenny1882/claude-skills/versions/versions.txt | awk '$1=="mate" {print $2}')
    curl -fsSL "https://github.com/lenny1882/claude-skills/releases/download/mate-v$v/mate.tar.gz" | tar -xz
    cd mate && ./install.sh

These lines never change between versions: `versions.txt` names the newest
stable release, and only once its tarball is uploaded. To pin a version,
download `.../releases/download/mate-vX.Y.Z/mate.tar.gz` instead.

Or from a clone of the whole repo:

    git clone https://github.com/lenny1882/claude-skills && cd claude-skills/packages/mate
    ./install.sh              # install
    ./install.sh --link       # or symlink, so edits in the checkout are live
    ./install.sh --dry-run    # show the settings change, write nothing
    ./install.sh --yes        # no prompts

Re-running the installer is safe and is how you upgrade. It merges into
`settings.json` rather than replacing it, backs the file up first, and only ever
touches its own entries. If Claude Code is already running, `/hooks` forces a
settings reload.

## Update

    ./update.sh            check, ask, upgrade, reinstall
    ./update.sh --check    report what is available and stop

Reads this package's line in `versions.txt`, so pre-releases, and releases of
the other packages in the repo, are never offered. Works from a downloaded
tarball as well as a clone — no git needed.

## Uninstall

    ./uninstall.sh                 ask before editing settings.json
    ./uninstall.sh --keep-settings leave settings.json alone
    ./uninstall.sh --keep-state    keep the package's state for a later reinstall

## How it works

`/mate`, `/bruv` and `/dude` are three skills, in `skill/`, `bruv/` and
`dude/`. All three are `disable-model-invocation`, so Claude never loads them
uninvited.

A bare word without the slash is caught by `hooks/mate-bare-word.sh` on
`UserPromptSubmit`. A hook cannot rewrite the prompt, and Claude cannot call a
`disable-model-invocation` skill through the Skill tool, so the hook adds the
text of the skill for the word typed, frontmatter removed, as
`additionalContext`. If Claude Code stops
accepting `additionalContext` from `UserPromptSubmit`, the symptom is a bare
`mate` getting an ordinary reply instead of a named fault; `/mate` still works.
The hook fails open: no `jq`, no skill file or unreadable input lets the
message through as typed.

## Tests

    ./test/run-tests.sh

Redirects `HOME` and `CLAUDE_DIR` into a temp directory, so your real config is
never touched. `./test/run-tests.sh` at the repo root runs every package's.

## Releasing

`/release mate` at the repo root — bump `packages/mate/VERSION` on `main`,
move `release/mate-vX.x` onto it, tag `mate-vX.Y.Z` there. The tag is what
publishes it. The release carries what `PAYLOAD` lists, and nothing else in
this directory.
