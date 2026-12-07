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
the shared `state/all/patterns.ere` (C8.8), and the file it was read from is deleted.

## 9. Turn git-scrub on in claude-skills — **OPEN**

For P3 and D6. The scrub runs on a released copy (P2) holding items 28, 31,
34 and 45. The repo's `allow-lines.txt` (C3.8) lists the quoted error messages, usage
lines and code that match the owner's prompts without being the owner's words.

The repo's config folder holds `settings` (`public=1` and the repo's two author
identities), `sources.tsv`, and `allow.txt` with a Git host's two SSH addresses
(the `git@` forms), which repo-remote-control-server's docs tell
users to type. The shared lists are in `state/all/` (items 32 and 33). The hooks are off
(`git scrub disable`; `scrub.id` and the config kept) until the history is rewritten; while
they are off, so is the end-of-reply check (E12).

git-scrub's own files hold none of the values or labels it flags: test scripts build
them from pieces at run time, the case data holds `{.}` inside each one and
`test/cases/expand.sh` removes it in the copy a run reads, and the requirements describe
the labels in words. The other packages' tests do the same for session links, test
addresses and the `getty` unit. So no label example is allowed in this repo, and every
label stays on.


Steps 1 to 4 are done. The history is rewritten twice, from configs written and checked on
scratch clones (C7.8): the first from stage 1's findings, the second from the model sweep's.
The config holds the values in `map.tsv` (a client's name and a host name among them), the
lines in `lines.tsv`, the messages in `messages.tsv`, the quoted messages in
`allow-lines.txt`, GitHub's SSH address in `allow.txt`, and the client's name in
`all/values.txt`. After each rewrite, `history` is clean, every shell script version
parses, and the repo-wide suite passes.

The model sweep over the whole history comes down to about 100 findings and stays there:
its answer is sampled, two runs over the same lines agree on few of them, and a reworded
line is often flagged again in other words. What it still flags is git-scrub's planted
test fixtures, which must keep looking like what it catches, `Bump <package> to <version>`
subjects, which the release skill names, and lines one run flags and the next passes.

A release's tarball holds its package's payload at the tag, so a release built before a
rewrite holds the old text, and the releases are built from the rewritten tags. A release
is deleted before its tag: deleting the tag of a release turns the release into a draft. A
tag GitHub already holds starts no workflow when pushed again, so it is deleted there
first. The tags are pushed one at a time, oldest first, each once the previous release's
tarball downloads, so the releases are created in the tags' order. A package no longer in
`packages/` has no releases, tags or `versions.txt` line, and an old install's update
check then finds no version to offer.

A rewrite's backup bundles in `.git/scrub/` go once every branch and tag on GitHub is the
local one. GitHub's `refs/pull/*` refs keep the commits a rewrite replaced: a push can
neither change nor delete them, and closing a pull request keeps its ref.

Still to do:
1. GitHub Support removes `refs/pull/1/head` and `refs/pull/2/head` and purges cached views
   and old commits, which stay reachable by hash until then.

## 24. `tree` and check speed — **LATER**, for E10

E10 is met with the transcripts in the page cache, and no hook calls `tree` (C2.1), so
none of these blocks a requirement. E10 has the timings. The parts built are in
`BACKLOG-DONE.md` item 24.
- `prompt-keys.awk`'s filter takes most of a 200-line check's time on a large prompt log
  as the words searched for are each in some prompts and
  together in most, so the search returns most of the log. Searching by two
  rare words, a second grep for any second-rarest word, or a per-line word test before the
  filter each keep the same lines and none is faster.
- Reading only HEAD's lines that hold a wanted word does not pay: most lines hold one, and
  a case-insensitive `git grep` for 400 words is slower than reading every line.
- With a wording-heavy check, most of the time is C3.2's step 2: the search over every
  transcript, and jq decoding the matched lines.

## 35. The rewrite in the differential test — **OPEN** for D3

D3 compares the commit checks only. It also compares `rewrite` against the public repo's
history rewrites, from a copy of its history before them. No backup bundle of that history
is kept, so this runs only from the pre-rewrite commits in the public repo's reflog, while it
holds them.

## 41. `shellcheck` over every script — **OPEN** for D9

D9 needs `shellcheck` run over every script.

## 48. The wording check meets E10's budget on prose — **OPEN** for E10, C3.2, C3.3

C3.3's paraphrase rule makes a line a candidate when it shares 4 content words with one
clause of any typed prompt, so prose about the subjects the prompts discuss yields more
candidates than code. C3.2's step 1 rules a candidate out only from its own prompt's
session, before that prompt; any other candidate goes to step 2, which, with no index of
the transcripts, is a `grep` over every transcript file and jq over every matching line.

Needed:
- E10 measures a diff of prose as well as code, and the prose diff meets the same budget.
- Lines the end-of-reply check (E12) has already cleared are not searched for again.
- Step 2 reads an index of what each session produced, built once and extended as
  transcripts grow, not every transcript on every check.

## 49. A commit hook does not wait on a `claude` that cannot reach the API — **OPEN** for C8.9, E10

`staged` (pre-commit) and `message` (commit-msg) each call `sweep` when stage 1 and
wording find nothing, so a commit calls `claude -p` twice. Where `claude` cannot reach the
API, as in Claude Code's Bash sandbox with the repo writable, each call exits non-zero
after about 3 minutes, inside its 600 s `timeout`, and only then does the hook take C8.9's
path: the sweep is left to the push and the commit is not recorded as passed.

Needed:
- One reachability check per commit, before any `claude` call, with a short timeout; when
  it fails, both hooks take C8.9's path at once.
- A commit calls `claude` at most once.
- A test with a fake `claude` that hangs: the commit finishes within E10's budget and is
  not recorded as passed.

## 50. The commit hooks do not repeat the end-of-reply check — **OPEN** for E10, C8.6

The end-of-reply check (E12) checks each line Claude writes with Edit or Write and keeps
no record of the result, so pre-commit checks the same lines again. Lines Claude writes
through Bash are not checked at the end of the reply.

Needed:
- The end-of-reply check records each line it passed, under the config's hash, and
  `staged` skips a line recorded as passed.
- Lines written through Bash are checked at the end of the reply too, from the repo's
  working-tree diff.

## 51. A sweep finding at the end of a reply names its file and line — **OPEN** for C8.10, E9

`git scrub sweep` locates each finding as the commit, file and line (`commit_lines`), but
the end-of-reply hook's reason keeps only the first word of each finding, the commit, so
the lines to amend cannot be found from it.

Needed:
- The reason gives each finding's commit, file and line.
- A test: a sweep finding in a commit's second file is reported with that file and line.
