# git-scrub — backlog

Open items. Finished items, with their tests and the faults each test fails against, are
in `BACKLOG-DONE.md`. Requirements are in `REQUIREMENTS.md`; an item here that blocks a
requirement says which.

---

## 7. Move the public repo onto git-scrub — **OPEN**

For E11. Its values, categories and allowlist move to config; the surname and local
export-path labels move to its config, out of the built-ins. The commit checker's
common-names list holds more names than git-scrub's built-in one, which keeps only names
that are also ordinary words; the rest go in `common.txt`. Whatever other repos must also
keep out (the build inputs' values, the Slack export's people and channels, the surname
and export-path labels, the common names) goes in the shared `state/all/` (C8.8), as
git-scrub's own copy: no config points at a file inside this repo. Only what applies to
this repo alone goes in its own folder. Also needs items 28, 31, 32, 33, 34 and 35.

## 8. Move the private repo's push checker onto git-scrub — **OPEN**

For E11. It is a change in another project, so it is made from a session there. Its test
harness labels, log lines and `FAULT=` runs stay. Its forbidden-pattern file moves into
the shared `state/all/patterns.ere` (C8.8), and the file it was read from is deleted. Also needs items
29 and 30.

## 9. Turn git-scrub on in claude-skills — **OPEN**

For P3 and D6, from the first working version.

The repo's config folder holds `settings` (`public=1` and the repo's two author
identities) and an empty `sources.tsv`; the shared lists it needs (the build inputs' values,
the Slack export's people and channels, the private repo's patterns) go in `state/all/`
under items 32 and 33. The hooks are off (`git scrub disable`; `scrub.id` and the config
kept) until the history is scrubbed: that needs items 28, 31 and 34. While
`public=1` is set, the end-of-reply check (E12) still runs in this repo; item 38 covers that.


## 24. `tree` and check speed — **LATER**, for E10

E10 is met with the transcripts in the page cache, and no hook calls `tree` (C2.1), so
none of these blocks a requirement. E10 has the timings.
- `prompt-keys.awk`'s filter is most of a 200-line check against a 12,300-prompt log
  (430 to 450 ms of about 600): the words searched for are each in some prompts and
  together in most, so the search returns about 8,900 lines to keep 145. Searching by two
  rare words, a second grep for any second-rarest word, or a per-line word test before the
  filter each keep the same 145 lines and none is faster.
- The paraphrase keys' filter lower-cases the matched lines once per key; one filter for
  every key at once removes most of that time.
- C3.2's step 1 finds each prompt's session with a `find` over every transcript and
  decodes the whole session.
- `history_identities` runs four processes per commit; `sweep-wording.awk` reads every
  prompt once per 400-line batch.
- Reading only HEAD's lines that hold a wanted word does not pay: most lines hold one, and
  a case-insensitive `git grep` for 400 words is slower than reading every line.

## 28. Lines with no value to swap, removed from every version — **OPEN** for C7.3, E7

`history --map` writes `lines.tsv`; `rewrite` deletes or replaces each listed line in
every version of every file. Needed before the scrub of claude-skills and for E11: the
public repo's history rewrites changed lines inside every version of four files.

## 29. A value already in the tree, refused at push — **OPEN** for C2.4, E11

The private repo's push checker reads the pushed tip's whole tree on every push. C2.1
reads only the commits sent, so a value added to the config after its line was pushed is
never refused at push. The mechanism has to keep E10's budgets.

## 30. Hooks that run sandboxed — **OPEN** for C8.9, E11

Inside Claude Code's sandbox on this machine, git-scrub's log and passed list can't be
written, and the model sweep reaches the API only when the command is allowed to. Under
the WorkSpace's git-hook sandbox there is no network, the transcripts are hidden, only the
test log folder is writable, and `core.hooksPath` comes from `GIT_CONFIG_*`, so the hooks
`enable` installs in the repo's own config never run. To decide: where the log and passed
list go, and what a commit does there when the sweep or the wording check can't run (refuse,
pass with the check named as not run, or defer the check to the push from outside the
sandbox).

## 31. Whole commit messages replaced — **OPEN** for C7.6, E7

`messages.tsv` maps a subject to a new message. The public repo's rewrites replaced
subjects from a map and cut doc commits to their subject.

## 32. The public repo's categories for every public repo — **OPEN** for C4.4, C8.8

The commit checker's categories for people, clients and products, company internals,
activity figures, the owner's words and local data paths, and its allowed list, go in
`all/categories.md`, so every public repo is swept for them.

## 33. Never-values and the owner's labels, shared — **OPEN** for E11, C1.4, C8.8

The commit checker never treats the company's name, its short form or the owner's first
name as values; they go in `all/allow.txt`. Its first-name label (case-sensitive), surname
label and export-path label go in `all/labels.tsv`.

## 34. Empty commits dropped by `rewrite` — **OPEN** for C7.7, E7

A commit left with no change after `rewrite` is dropped and its children re-parented; a
merge is kept.

## 35. The rewrite in the differential test — **OPEN** for D3

D3 compares the commit checks only. It also compares `rewrite` against the public repo's
history rewrites, from a copy of its history before them.

## 37. `enable` reports success when its writes fail — **OPEN** for C8.7

When writing a hook file or `scrub.id` fails, `enable` still prints "enabled" and exits 0.
It exits non-zero and names each write that failed.

## 38. `disable` leaves the end-of-reply check on — **OPEN** for E12, C8.7

The end-of-reply check runs wherever `scrub.id` is set and the config has `public=1`, and
`disable` keeps `scrub.id`. After `disable`, the check no longer runs in that repo; the
config is still kept.

## 39. `disable` deletes the rewrite's backup bundles — **OPEN** for C7.4, C8.7

`disable` removes `.git/scrub`, which holds `rewrite`'s backup bundles (C7.4) as well as the
end-of-reply check's per-session files. It removes only the per-session files.

## 40. D3 compares the `close to wording` findings — **OPEN** for D3

D3 sets apart `close to wording` findings without comparing them, so it still passes if
git-scrub's paraphrase rule stops finding one the commit checker finds. The current
locations are kept as known differences, and D3 fails on any beyond them.

## 41. `shellcheck` over every script — **OPEN** for D9

`shellcheck` is not installed on this machine, so D9 has not run.
