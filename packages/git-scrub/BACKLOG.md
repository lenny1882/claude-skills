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

For P3 and D6. The scrub runs on the released copy, 1.1.1 (P2), which holds items 28, 31,
34 and 45. The repo's `allow-lines.txt` (C3.8) lists the quoted error messages, usage
lines and code that match the owner's prompts without being the owner's words.

The repo's config folder holds `settings` (`public=1` and the repo's two author
identities), `sources.tsv`, and `allow.txt` with Bitbucket's two SSH addresses
(`git@ssh.bitbucket.org`, `git@bitbucket.org`), which repo-remote-control-server's docs tell
users to type. The shared lists are in `state/all/` (items 32 and 33). The hooks are off
(`git scrub disable`; `scrub.id` and the config kept) until the history is rewritten; while
they are off, so is the end-of-reply check (E12).

git-scrub's own files hold none of the values or labels it flags: test scripts build
them from pieces at run time, the case data holds `{.}` inside each one and
`test/cases/expand.sh` removes it in the copy a run reads, and the requirements describe
the labels in words. The other packages' tests do the same for session links, test
addresses and the `getty` unit. So no label example is allowed in this repo, and every
label stays on.

`git scrub tree` at stage 1 reports 47 findings in the current tree, all wording: 43 as
wording and 4 as close to wording (the root `BACKLOG.md` lines 93-94, and
repo-remote-control-server's `DESIGN.md` line 497 and its SessionStart hook line 49), on 44
distinct lines. `history --map` at stage 1 gives 35 values for `map.tsv` and 77 lines for
`lines.tsv`; the 44 of them in the current tree are the same 44 lines (item 44).

Still to do, in order. `history --sweep` calls the model only when stage 1 finds nothing
in the history (C6.5), so the sweep comes after the stage-1 rewrite:
1. Claude writes the replacements for the 35 values in `map.tsv` and the 77 lines in
   `lines.tsv`, and checks them on a scratch clone (C7.8).
   `rewrite` matches `map.tsv` values case-insensitively while the first-name label is
   case-sensitive, so the owner's first name is replaced through `lines.tsv`; in
   `map.tsv` it would also change `/home/<user>` paths.
2. `git scrub rewrite`. It runs `history` again at the end, which must report nothing.
3. `git scrub history --sweep`: 16,648 distinct lines in 817 blobs, about 42 batches to
   Sonnet, roughly 450,000-600,000 input tokens. Stage 1 misses quoted messages and counts
   measured on the owner's messages, such as those in the root `BACKLOG.md`'s `/owl` item.
4. Replacements for what the sweep finds, written and checked the same way, and a second
   `git scrub rewrite`.
5. The hooks on, and one force-push.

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

## 35. The rewrite in the differential test — **OPEN** for D3

D3 compares the commit checks only. It also compares `rewrite` against the public repo's
history rewrites, from a copy of its history before them. No backup bundle of that history
is kept; the public repo's reflog (757 entries) may still reach the commits from before the
rewrites. Without such a copy, this cannot be run on this machine.

## 41. `shellcheck` over every script — **OPEN** for D9

`shellcheck` is not installed on this machine, so D9 has not run.
