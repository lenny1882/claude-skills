---
name: git-scrub
description: Keep forbidden values (names, ids, emails, client names, local paths), the user's own typed wording, and diary-style lines out of a repo's commits and pushes, and scrub them out of its history. Use when the user wants git-scrub turned on or off in a repo, wants to add values, patterns, labels or allowlist entries, asks why a commit or push was refused, wants a repo or its history audited, or wants history rewritten to remove values.
allowed-tools:
  - Bash
  - Read
  - Edit
  - Write
  - AskUserQuestion
---

# git-scrub

`git scrub` does the work; it is on `PATH` once installed. Do not reimplement its
checks by hand: a hand-run grep is not the same check, and misses what it misses.

## Where a repo's config is

`git scrub id` prints the repo's id (its root commit hash) and its config folder,
`~/.claude/skills/git-scrub/state/<id>/`. Every file there is optional:

| File | Holds |
|---|---|
| `settings` | `key=value` lines: `public=1`, `figures=1`, `wording=0/1`, `sweep=0`, `run_length=6`, `clause_floor=5`, `labels_off=name,name`, `prompt_logs=path,path` (absolute; prompt logs besides `history.jsonl` in `~/.claude` and each `~/.claude-*`, which are found without it), and one `identity=Name <email>` line per allowed author |
| `values.txt` | literal values, one per line, flagged even when they are ordinary words |
| `patterns.ere` | extended regular expressions, matched case-insensitively |
| `sources.tsv` | `file<TAB>whole\|people\|always<TAB>jq expression`, for values held in JSON |
| `allow.txt` | values never flagged |
| `allow-lines.txt` | whole lines the wording check skips, such as a quoted error message the user also typed |
| `labels.tsv` | `name<TAB>sensitive\|insensitive<TAB>ERE`, the repo's own labels |
| `common.txt` | words never flagged on their own |
| `categories.md` | what the model sweep looks for, beyond the built-in public-repo ones |
| `message-lines.ere` | whole commit-message lines that are forbidden, and deleted by `rewrite` |
| `map.tsv`, `drop-paths.txt` | for `rewrite`: `value<TAB>placeholder`, and paths to remove |
| `lines.tsv` | for `rewrite`: `line<TAB>replacement`, split at the last tab, every row an entry; in the replacement `\t` is a tab and `\\` one backslash; an empty replacement deletes the line |
| `messages.tsv` | for `rewrite`: `subject<TAB>new message`, `\n` a line break |

Lists every repo keeps out go in the shared folder `~/.claude/skills/git-scrub/state/all/`:
`values.txt`, `patterns.ere`, `sources.tsv` (a relative file is read from `all/`),
`allow.txt`, `allow-lines.txt`, `labels.tsv`, `common.txt`, `categories.md` and `message-lines.ere`. Each check
reads them first, then the repo's own. `settings`, `map.tsv`, `lines.tsv`, `messages.tsv`
and `drop-paths.txt` are per repo only, and a repo with no folder of its own is still refused. Put a value, pattern or
source every repo needs in `all/`; never point a config at a file inside another repo.

These files hold the values themselves. Never copy one into a tracked file, a commit
message, or this conversation: check a value against them with a count, not a print.

## Turning it on

1. `git scrub enable` in the repo. It installs `pre-commit`, `commit-msg`,
   `post-commit` and `pre-push`, chained to the repo's own hooks (in `.git/hooks` or
   `core.hooksPath`), and sets `scrub.id`.
2. If it says there is no config yet, every check refuses (exit 2) until there is.
   Ask the user which values, patterns and identities the repo must keep out, and
   whether it is public, then write the files above.
3. `git scrub history` to see what is already in the history.

`git scrub disable` puts the repo's hooks back exactly; the config is kept.

## A refused commit or push

The refusal names each line as `location  [category]  matched text`. Exit 1 is
findings; exit 2 is a check that could not run (no config, an unreadable prompt log, a
remote a shallow clone needs, a sweep batch the model could not answer).

- A value or label: reword the line, or, if the value is meant to be there, add it to
  `allow.txt` after the user says so.
- `wording` or `close to wording`: the line repeats the user's own typed words. Rewrite
  it in plain technical terms; do not quote the user.
- `sweep: ...`: the model found narrative, an attribution, a decodable placeholder or a
  category from `categories.md`. Rewrite the line to state the requirement or behaviour.
- `SWEEP_SKIP=1` skips the model sweep for one run, only when the user asks.

Never bypass a refusal with `--no-verify`: the push check catches it anyway, and a
bypassed commit is checked again in full at push. A commit made from Claude's sandbox
says when the model sweep did not run; the end-of-reply check runs `git scrub sweep`,
which sweeps it outside git's hooks and records it as passed. A push refused with
`not swept` ("run git scrub sweep, then push again") comes from a hook that cannot reach
`claude`, such as under a remote workstation's git-hook sandbox: run `git scrub sweep` where
`claude` can reach the API (Claude's Bash, the user's terminal, or `!`), then push again.

From Claude's sandboxed Bash, every `git commit`, `git push` and `git scrub` command that
runs the model sweep lists `api.anthropic.com` in the call's `allowed_domains`; without it
the proxy refuses the API and the sweep is left to the push. The sweep reads the Claude
Code sign-in from `~/.claude/.credentials.json`, which the sandbox's credentials preset
blocks unless that path is in `sandbox.filesystem.allowRead` in `~/.claude/settings.json`;
that entry is the user's to add.

## Auditing and rewriting

- `git scrub tree [COMMIT]` checks every tracked line at a commit (HEAD by default).
- `git scrub history [--sweep]` checks every blob, message and identity ever committed.
- `git scrub history --map` writes a starting `map.tsv` from the findings, and a
  `lines.tsv` of the whole lines that have no value to swap (wording, figures, sweep
  findings, dated attributions, answer logs, release lines), each with an empty
  replacement. Fill in every placeholder and replacement yourself (C7.8): a placeholder
  the text around it gives back hides nothing, and a line of code gets replacement text,
  not deletion. Copy the config to a scratch folder (`GIT_SCRUB_STATE`), run `rewrite` on
  a scratch clone, and check that `history` there reports nothing, that changed scripts
  parse, that the tests pass, and that HEAD's tree changed only where intended. Then give
  the user the config and that diff.
- `history --sweep` calls the model only when stage 1 finds nothing, so in a history with
  findings it runs after the first rewrite; what it finds takes a second one.
- `git scrub rewrite` rewrites the whole history in place after a bundle backup in
  `.git/scrub/`, then lists what only the user can do: force-push, re-clone, ask the host
  to purge, delete the bundle. It drops commits the rewrite leaves empty, keeping
  merges. It never pushes. Run it only when the user asks, on a
  clean tree.

## The part that is easy to get wrong

The write hook (`Stop`) reports, when Claude finishes a reply, a line the reply wrote
into an enabled public repo that breaks its rules, naming the file, line and rule but
never the text. The fix is to rewrite that line, not to repeat the matched words back
to find out what they were, and not to move them into a commit message, which is
checked too.
