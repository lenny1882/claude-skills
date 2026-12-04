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
this repo alone goes in its own folder. Also needs items 32, 33 and 35.

## 8. Move the private repo's push checker onto git-scrub — **OPEN**

For E11. It is a change in another project, so it is made from a session there. Its test
harness labels, log lines and `FAULT=` runs stay. Its forbidden-pattern file moves into
the shared `state/all/patterns.ere` (C8.8), and the file it was read from is deleted. Also needs
item 30.

## 9. Turn git-scrub on in claude-skills — **OPEN**

For P3 and D6, from the first working version.

The repo's config folder holds `settings` (`public=1` and the repo's two author
identities) and an empty `sources.tsv`; the shared lists it needs (the build inputs' values,
the Slack export's people and channels, the private repo's patterns) go in `state/all/`
under items 32 and 33. The hooks are off (`git scrub disable`; `scrub.id` and the config
kept) until the history is scrubbed with `history --map` and `rewrite`.
While the hooks are off, so is the end-of-reply check (E12), from the first release holding
item 38; the installed 1.0.0 still runs it here.

The scrub runs on a released copy (P3), so it needs a release holding items 28, 31 and 34.
The tree at `f7c112d` holds 114 matches of the built-in labels (session links and ids 44,
email addresses 37, Slack ids 10, session ordinals 7, recommendation markers 7, redaction
labels 5, Atlassian domains 2, a scratch path, a uuid), each to be given a placeholder or
allowed before the hooks go on, or the first push is refused (C2.4).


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

## 30. Hooks under the WorkSpace's git-hook sandbox — **OPEN** for C8.9, E11

The WorkSpace runs every git hook in `bwrap` with no network, the transcripts hidden and
only the test log folder writable, and sets `core.hooksPath` through `GIT_CONFIG_*`, so
the hooks `enable` installs in the repo's own config never run. `enable` there installs
hooks the WorkSpace's wrappers run, and the wording check behaves as the sweep does when
its prompt log and transcripts are hidden. Needed for item 8.

## 32. The public repo's categories for every public repo — **OPEN** for C4.4, C8.8

The commit checker's categories for people, clients and products, company internals,
activity figures, the owner's words and local data paths, and its allowed list, go in
`all/categories.md`, so every public repo is swept for them.

## 33. Never-values and the owner's labels, shared — **OPEN** for E11, C1.4, C8.8

The commit checker never treats the company's name, its short form or the owner's first
name as values; they go in `all/allow.txt`. Its first-name label (case-sensitive), surname
label and export-path label go in `all/labels.tsv`.

## 35. The rewrite in the differential test — **OPEN** for D3

D3 compares the commit checks only. It also compares `rewrite` against the public repo's
history rewrites, from a copy of its history before them. No backup bundle of that history
is kept; the public repo's reflog (757 entries) may still reach the commits from before the
rewrites. Without such a copy, this cannot be run on this machine.

## 42. The paraphrase findings only the commit checker gives — **OPEN** for C3.3, E3

In the public repo, the commit checker reports 12 lines of HEAD's tree and 407 locations in
its history as close paraphrases of typed wording; git-scrub's paraphrase rule reports
none (D3 at `f7c112d`). Whether those are paraphrases git-scrub misses or the commit
checker's false hits is not known: a sample of them, read against the prompts they match,
answers it, and a miss becomes a planted case.

## 43. The real-claude sweep checks and the repo-wide suite — **OPEN** for D1, E4

The package suite's E4 checks against the real `claude` have not run since `3b038fd`, and
the repo-wide `test/run-tests.sh` not since `757a645`. Both run against the current code
before the next release.

## 41. `shellcheck` over every script — **OPEN** for D9

`shellcheck` is not installed on this machine, so D9 has not run.
