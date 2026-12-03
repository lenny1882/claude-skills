# git-scrub — backlog

Requirements are in
`REQUIREMENTS.md`; an item here that blocks a requirement says which.

---

## 1. Hook point: commit and push

Blocks E8. The commit checker runs at commit (`pre-commit`, `commit-msg`); the push checker
runs at push (`pre-push`). Commit time stops a value before it is in any object. Push time
also catches commits made with `--no-verify`, by a rebase, or in a clone without the hooks.

Both, with push re-checking only what commit time didn't pass. In C8.6.

## 2. Install model: per repo

Blocks E8. A global `core.hooksPath` covers every repo with no step per repo, but it
replaces each repo's own hooks: the private repo's `.githooks`, any husky setup, GSD's
hooks. It only works if git-scrub's shims chain to the repo's own hook. A per-repo `git
scrub enable` leaves repos never enabled unchecked. Both need the chaining for repos with
hooks of their own.

Per repo, with `git scrub enable`, chaining to the repo's own hooks. A repo that
sets its own `core.hooksPath` would bypass a global one. In C8.7.

## 3. Where per-repo config lives

Blocks C8.1. The options: under the repo's git directory (`.git/scrub/`, lost with the
clone, shared by its worktrees), or `~/.config/git-scrub/<repo>` (kept when the clone is
deleted, keyed by what: the remote URL, the path?). The push checker's patterns already
live in `~/.config`.

Config lives in the claude-package-kit state path (C8.1, C8.3, C8.4, C8.5, E8)
for a skill, `~/.claude/skills/git-scrub/state/<id>/`, where `~/.config` matches no other
package. The id is the root commit hash, since a remote URL changes with an SSH or HTTPS
form, a rename or a host move, a path changes with a moved checkout, and a repo can have no
remote or several. A shallow clone, which holds no root commit, reads the root from a
commits-only bare clone of its remote, so no case needs a command beyond `git scrub enable`. A repo with no config
found fails closed. Uninstall refuses to remove the config without `--keep-state` or a
confirmation.

## 4. Wording cache: none (C3.4)

There is no wording cache (C3.4): each run reads its inputs afresh.

## 5. Speed budget

Blocks E10. The budget comes from git-scrub's own two costs, measured read-only, not the commit
checker's, whose run writes to another project's clone: one pass over the prompt log
against a 200-line diff, and one lookup over the transcripts. E10 has the budget and the
measured figures; the paraphrase rule is still to be timed.

## 6. Planted-case set for the differential test

For D3. One case per value source, label, category, boundary case in C1.3, and one for each
of the four fixes: a forced sweep failure, a modified working-copy file, a tracked path
with a space, and a timing check on HEAD's text being read once. The public repo has no
path with a space and no uncommitted change today, so its own history won't show the fixes.

Also, one case for each new wording rule, where git-scrub and the commit checker differ: an
unquoted 6-word typed clause (C3.5); 6 words from the middle of a longer typed clause,
which runs of 8 miss (C3.6); a clause typed in another project's session (C3.1);
a line Claude wrote to a file that the owner then pasted back in a prompt, and a line of command
output the owner pasted, neither of which git-scrub reports (C3.2). And for E3's measured
acceptance: the invented set of 200 typed prompts and the invented 2,000-line docs tree that
quotes none of them, built to hold stock phrases of 5 and 6 words and quoted tool output, so
the false-hit counts mean something.

Built in `test/cases/`:
- `cases.tsv`: 80 rows, one per case, each with the requirement it serves, where it goes
  (a file, the message, or a scenario), the line, git-scrub's expected categories and the
  commit checker's (`-` where the commit checker can't take the case: an ERE or literal
  source, the repo labels, the sweep's test categories, public-repo-off runs).
- `sources/`: the invented values (literal, ERE, a build-inputs-shaped JSON file, a Slack
  export), `sources.tsv` with the jq expression and kind for each JSON source, the
  allowlist, the repo labels, a message-line pattern and test categories.
- `prompts/`: a prompt log and transcripts for two projects, with a subagent transcript,
  Claude reply text, a tool call's input, a tool's output and a pasted prompt.
- `make-corpus.sh`: the 200 prompts, their transcript and the 2,000-line docs tree, the
  same bytes on every build.
- `check-cases.sh`: the manifest's shape, a case for each requirement and label, every
  fixture parsing, every jq source running, and the corpus repeating. `run-tests.sh`
  runs it.

The `checker` column is what the commit checker gives over the set in a temp repo, its
prompt directory filled from `prompts/`; V12 adds the
scratch-path label when the export path is under `/tmp/claude-<uid>`, which the case's
note says. Its four fix scenarios give what the column says: exit 1 on a sweep that
exits 1 (X1), a working-copy-only value found by `tree` (X2), a value in a path with a
space missed (X3), two `git grep` calls against HEAD (X4).

`check-cases.sh` fails on a row cut to 6 fields, the Claude scratch path label's only case
set to `pass`, or a malformed line in the prompt log, with its check named:
exactly "every row has 7 fields", "a case for the label: Claude scratch path" and "every
line parses: prompts/history.jsonl".

D9 (`shellcheck` over every script) is not yet run over these scripts.

## 12. E3's false hits in code (C3.7)

For E3 and E12. Under C3.1 and C3.2 as
written, the remaining false hits are lines of shell and Python code and of plan text that
come from somewhere these transcripts don't hold (another machine, a web session).
The fix: skip a run or clause already present in the repo's tracked text before the
commit adds it, as E5 does for figures.

With that skip (a run or clause whose words appear in a
row on a line of HEAD's tracked text is dropped before C3.2's lookup), the false hits left
are lines a prompt holds because they are typed or pasted into it, not
written as prose: a `curl` command line in `skill/bin/git-scrub`, a `claude plugin` command
line in a Docker test script, a list of stock phrases in `test/cases/make-corpus.sh`, a
`git scrub history` usage step in SKILL.md, and a README sentence naming the acceptance
criteria and definition of done.

Built as C3.7: at commit, at push and in the write hook, a run or clause a line of HEAD's
tracked text already holds is not reported; a paraphrase still is; `history` and `tree`
keep every hit, as they check that text itself. `test/wording-tests.sh` adds K9: K1's line
committed, then repeated in a new file, gives only the paraphrase finding, and `tree`
still reports the committed line as wording. Without C3.7, K9's first check fails,
reporting the run again; with the skip applied in `tree` and
`history` too, K9's second check and "C7.3: wording listed, not clean" fail.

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
kept) until the history is scrubbed: that needs items 28, 31 and 34, and item 36's answer,
since the model sweep refuses this file's done entries. While `public=1` is set, the
end-of-reply check (E12) still runs in this repo; item 38 covers that.

## 10. The private repo's sanitising rules, and what E11 carries over

REQUIREMENTS.md covers the five gaps below: C7.5 and E7's acceptance (deleting message
lines), C7.2 (any placeholder), C4.4 (public-repo categories), and E11's acceptance (the
allowlist, and the private repo's own requirement still passing).

For E11 and item 8. The push checker is one part of how the private repo is kept clean. The
whole set, from its requirements, its push checker, its hook and the notes kept with it:

1. **Forbidden list.** Kept outside the repo, one ERE per line, case-insensitive, `#` and
   blank lines skipped. Its categories: the work email, the real user name, client repo
   names, local paths on the laptop, session links, and `Claude-Session:` trailers.
2. **What is checked at push.** The pushed tip's tree, and each new commit's message and
   added lines (`+` lines, not `+++` headers). Binary files are skipped (`git grep -I`).
   Each hit prints cut to 200 characters.
3. **Identity.** Every new commit's author and committer is exactly one name and noreply
   address, set in the clone's own git config.
4. **Visibility.** An anonymous GitHub API request must get 404. Checked at the build and
   after any change to the repo's settings, never from a hook.
5. **Fail-first.** A planted line and a wrong author on a throwaway branch are each
   refused once, with no `FAULT=` switch needed.
6. **New content stays scrubbed.** New files and commits don't bring back a value the
   history rewrite took out, even though the repo is private.
7. **Placeholders, not values.** A per-person value in a doc or script is a placeholder:
   a fixed user name, a generic test user, numbered client names (`client_a` onwards). A
   script that needs the real value stops until it is filled in, rather than carrying a
   local default. A file pasted into a console has its placeholders filled at paste time,
   never in the repo.
8. **Allowed values.** Two names are allowed in the history: the
   directory's domain and a Bitbucket workspace name. They are not on the forbidden list.
9. **Test fixtures.** A fixture that needs a session link builds it at run time, so the
   literal never sits in the tree.
10. **The history rewrite.** Before the first push: every value replaced,
    every commit's identity rewritten, `Claude-Session:` trailer lines deleted from
    messages, and handoff files folded into the plans and removed.

On top of these, a rule for every public repo: tracked files and commit messages hold only
requirements, behaviour, usage and technical reasons, with no narrative, attributions,
question logs or release history, and a placeholder is only a placeholder if nothing
around it gives the value back.

What REQUIREMENTS.md doesn't cover yet:

- **Deleting message lines.** C7 replaces values. Rule 10 deletes whole trailer lines
  (`Claude-Session:` and the like) from commit messages. `rewrite` needs a list of message
  line patterns to drop.
- **Rule 8 as allowlist entries.** C1.5 has the allowlist, but E11's move must put these
  two names in the private repo's allowlist, or `history` over it reports them.
- **Rule 7's placeholder style.** C7.2's numbered `[name-01]` placeholders differ from the
  readable ones already in the private repo's history. C7.2 needs to say the map takes any
  placeholder, and the generated map is only a starting point.
- **The public-repo rule.** No category for narrative, attributions or question logs, and
  no check that a placeholder can't be decoded from the text around it. Both are model
  sweep (E4) material: a category in the categories file for a public repo.
- **Rule 6 after the move.** E11's wrapper keeps `scrub-check.sh`'s labels and `FAULT=`
  runs. The repo's requirement (forbidden list, identity, visibility, one refusal each for
  a planted line and a wrong author) has to keep passing its own `criteria-status.sh` row.

## 11. The commit checker's rules

The commit checker's script and categories file hold these rules:
the owner's first name is forbidden, matched
case-sensitively; attributions of any kind, reported speech and answered-question logs are
forbidden; narrative and commentary is its own category; a placeholder may not be described;
figures measured on the owner's data during a run count as activity figures; the owner's
phrases are forbidden in tests and fixtures too. Its stage 1 has four labels (the first
name, a dated attribution, an `Answered` line, `released as/in` a version), and its sweep
prompt asks for strictness on narrative, history, attribution and commentary.

In REQUIREMENTS.md: C1.4 (the first name in repo config; three labels for public repos),
C4.1 (the prompt's fixed instruction and answer format), C4.4 (public-repo labels,
instruction and categories, commit messages that describe the edit), and D3 (the
checker's hashes logged; the public repo marked public for the comparison).

## 13. Stage 1 (E1, C1.1 to C1.6, C7.5's message check, E5)

`skill/bin/git-scrub` (`staged`, `message`, `text`, `enable`, `disable`, `id`) and
`skill/lib/stage1.awk`, with the built-in labels in `skill/lib/labels.tsv` and the common
words in `skill/lib/common.txt`. `test/stage1-tests.sh` runs every planted file and
message row that stage 1 alone decides (50), the C1.6, C4.4 public-off and E5 opt-in
scenarios, E1's commit acceptance through the hooks, the log holding no value, and C8.4's
exit 2 with no config.

Each fault below, planted in a copy of the package, makes the named checks fail:
- C1.3's boundary check removed: B3 and B7.
- The Slack id label deleted: V16 and L9.
- The allowlist ignored: V15 and "the allowlisted commit is made", and the two
  clean-commit checks after it, since the refused file stays staged.

Refused with exit 2 and the reason rather than done wrongly: `enable`
over a repo's `core.hooksPath` (C8.7) and in a repo with no commits (C8.3). Still to do
for E8: `pre-push` and C8.6's passed-commit list, C8.3's shallow-clone step, and putting
`git-scrub` on `PATH` (P2).

## 14. Wording (E3, C3.1 to C3.6)

`skill/lib/wording.awk` finds 6-word runs, whole typed clauses of 5+ words and
paraphrases against the prompt log; `skill/lib/lookup.awk` rules out what Claude, a tool
or a subagent produced first, reading the prompt's own session and then one search over
the other transcripts, only for lines that hit. `test/wording-tests.sh` runs the 14
planted wording rows, the public-default, off-elsewhere, `wording=1` and `run_length=8`
scenarios, exit 2 with no prompt log, and the log holding no wording, and passes
with stage 1's tests.

Each fault below, planted in a copy of the package, makes the named checks fail:
- The C3.2 lookup skipped: W7, W8, W9 and W10.
- The run length set to 7: W1 and the `wording=1` scenario (which uses W1).
- Pasted text read into the prompts: W11.

E3's acceptance is measured by `test/measure-e3.sh` over a corpus whose doc
lines are tracked in the measured repo and quote none of its 200 prompts, so every hit
is false. One in eight prompts opens with a stock phrase as a clause of its own, one in
eight has one inline, one in five pastes back a tool output line its transcript printed.
C3.2 rules out pasted-back tool output lines. The run
length stays 6 and the clause floor stays 5: shorter runs and a floor of 4 add false
hits, longer runs miss quotes, and a floor of 6 catches nothing runs of 6 don't.

## 15. Push, tree, hooks and lookup (E2, E8 except a rewrite, C2.1, C2.2, C6.2, C6.3, C8.3, C8.4, C8.6, C8.7, P2)

`git scrub push` checks each new commit's identity, and its added lines and message unless
it is on the passed list under the config's current hash (not the
pushed tip's tree); a deleted
ref is skipped. `git scrub tree` reads the commit through `git grep --null`. `enable`
installs `pre-commit`, `commit-msg`, `post-commit` and `pre-push`, chained to the repo's
own hooks in `.git/hooks` or, where `core.hooksPath` is set, from a hooks directory of its
own that forwards every other hook there; `disable` puts either back. The id lookup
covers a shallow clone through a commits-only bare clone, writes the match to
`scrub.id`, and gives a repo with no commits a generated id that its first commit moves
to the root hash. `manifest.sh` puts `git-scrub` on `PATH`; the copy finds `lib/` in the
installed skill. `test/e8-tests.sh` passes with the earlier tests.

Each fault below, planted in a copy of the package, makes the named checks fail:
- Every new commit treated as passed: only "a config change rechecks passed commits"
  (the --no-verify cases still fail the push, through the
  tip's tree.)
- The shallow-clone step skipped: the shallow clone, its `scrub.id`, the unreachable
  remote and the reachable-again cases fail. The source has two commits, since with one
  the shallow tip is the root itself and the fault goes unseen.
- No forwarders for the other hooks in `core.hooksPath`: "other core.hooksPath hooks
  still run".

Items 16 to 21 cover the history rewrite (E7, and E8's after-a-rewrite case), uninstall's
refusal to remove the config (C8.5, and E8's uninstall-and-reinstall case), `history`
(E6), the model sweep (E4), the write hook (E12) and the private-repo visibility check
(C2.3).

## 16. Model sweep (E4, C4.1 to C4.4)

`sweep()` in `skill/bin/git-scrub` sends batches of 400 lines to `claude -p` on stdin,
with the repo's categories, `skill/lib/public-categories.md` in a repo marked public, the
public instruction there, and the related typed clauses chosen by
`skill/lib/sweep-wording.awk` with values removed by `stage1.awk`'s redact mode.
`test/sweep-tests.sh` checks, with a fake `claude` that every other test also gets: no
stage-1 value in the prompt, the redacted wording, the categories and public part, a
finding blocking with exit 1, an unusable answer and a failing `claude` each exiting 2
with the batch named, 451 lines in two batches with the second run after the first
fails, `SWEEP_SKIP=1`, `sweep=0`, and no sweep after a stage-1 finding. With the real
`claude`, S1 to S5, S7 to S9 and S6's message are reported and C0 is CLEAN.

Each fault below, planted in a copy of the package, makes the named checks fail, with the real
`claude` left out (its tests then fail as "E4 (real claude)"):
- The wording list without redaction: "no stage-1 value is in the prompt" and
  "related wording sent redacted".
- An unusable answer treated as clean: both X1 (C4.2) checks.
- The built-in public categories emptied: "categories in the prompt".

## 17. History (E6, C6.0, C6.1, C6.5)

`git scrub history` lists every object reachable from any ref once (`git rev-list --all
--objects`), reads the blobs through one `git cat-file --batch`, skips a blob with a NUL
in its first 8,000 bytes, and checks every commit message line, author and committer.
`--sweep` sends each distinct line to the model once. `test/history-tests.sh`: a value in
a blob later deleted is found by `history` and not `tree`, a working-copy-only value by
neither, a blob in three commits and two paths found once, a binary blob skipped, a
message value and an author value found, no sweep unless asked, and each distinct line
sent once.

Each fault below, planted in a copy of the package, makes the named checks fail:
- Reading every commit's tree instead of each blob once: C6.1, and the
  deleted-blob and message cases, since the fault returns before reading them.
- Binary blobs not skipped: "a binary blob is skipped".
- Messages not read: "a message value".
No test covers reading each blob once per path: `rev-list --objects` already gives
each blob once, at its first path.

## 18. History rewrite (E7, C7.1 to C7.5, E8's after-a-rewrite case)

`git scrub rewrite` refuses on a dirty tree, writes `.git/scrub/rewrite-<date>.bundle`
at mode 0600, pipes `git fast-export --all` through `skill/lib/rewrite.awk` into `git
fast-import`, resets the working tree, moves the config to the new root hash and clears
its passed list, then runs `history` and lists the outward steps. `history --map` writes
a starting `map.tsv` with numbered placeholders. `test/rewrite-tests.sh` runs E7's
acceptance: values in three commits' blobs, one message and one author, a trailer in two
messages, and a dropped directory; after the rewrite no trace of any value, each reading
as its placeholder, no trailer, the rest of each message unchanged, the path in no
commit, every identity rewritten, the bundle restoring the old history and not sent by a
push; plus C7.3's wording case.

Each fault below, planted in a copy of the package, makes the named checks fail:
- Message lines not deleted: the trailer and the unchanged-message checks.
- Paths not dropped: "the dropped path is in no commit".
- Blobs not rewritten: the clean-history check, three values' traces and the placeholder
  check.

## 19. Uninstall keeps the config (C8.5, E8's uninstall-and-reinstall case)

`pre_uninstall` in `manifest.sh` refuses, with nothing removed, while the skill's
`state/` holds any repo's config, unless `--keep-state` is given or `delete` is typed.
`test/uninstall-tests.sh`: `uninstall.sh --yes` with no terminal refuses and leaves the
package and config in place; `--keep-state` removes the package and keeps the config; a
reinstall finds it. With the refusal removed, all three checks fail, the
config being deleted by the first.

## 20. Write hook (E12, C12.1 to C12.4)

`git scrub write-hook` (`PostToolUse`, every tool) and `git scrub write-hook-end`
(`SessionEnd`), registered by `manifest.sh`'s `settings_merge`. Outside an enabled public
repo the hook returns at once. Inside, it lists every uncommitted line, keeps those not
in the session's saved diff (`.git/scrub/seen-<session>`, mode 0600), runs them through
`git scrub text`, and answers with a block decision whose reason names each file, line and
rule. `test/write-hook-tests.sh` feeds it the JSON Claude Code sends: a Write holding a
6-word typed clause, an Edit adding a dated attribution and a Bash heredoc appending a
release line are each reported; the report never holds the wording; an unfixed line is
not reported again; a clean write produces nothing; the saved diff is mode 0600 and
removed at session end; 200 new lines are checked within E10's 1 s; a repo not marked
public and one not enabled each finish within 50 ms.


Each fault below, planted in a copy of the package, makes the named checks fail:
- No saved diff kept: "not reported again" and "a clean write produces nothing".
- The matched text left in the report: "the report never holds the wording".
- The public-repo check removed: "not public: nothing within 50 ms". The test
  checks the first of five timed calls' output, since by the last the
  line has been seen and the fault would be missed.

## 21. Visibility check (C2.3)

`git scrub private [REMOTE]` reads the owner and repo from a GitHub remote (SSH, HTTPS
or `ssh://` form), asks `https://api.github.com/repos/<owner>/<repo>` with no token, and
exits 0 on 404, 1 on 200, and 2 on any other answer or a remote that is not GitHub.
`test/private-tests.sh` uses a fake `curl`: each URL form asks for the right repo, no
token reaches the request, and each answer gives its exit code. The SSH and `ssh://`
forms are checked for a `.git` left on the repo name; a 200 that passes fails "200
fails", and a token passed through
fails "the request carries no token".

## 22. Differential test (D3)

`test/d3.sh PUBLIC-REPO` runs the commit checker (by symlink, from where it is) and
git-scrub in temp clones, compares locations and categories only, logs to
`${TMPDIR:-/tmp}/d3.log` and lists the differing locations in `d3-detail.tsv`, mode 0600.
`GIT_SCRUB_FINDINGS=FILE` makes git-scrub write every finding's location and category
for it. Both sides set apart `wording`, `close to wording` and `identity` findings.

Run against the public repo, it has three parts:
- Part 1, the planted set: both checkers must give the same findings on every row except
  those the manifest marks. V12's export path is relative to the temp repo, so no
  `/tmp/claude-<uid>` path is in it.
- Part 2, HEAD's tree: no difference outside the wording rules; the wording findings are
  set apart, since the two checkers' wording rules differ.
- Part 2, the full history: no difference outside the wording rules; wording findings set
  apart as for HEAD's tree.

Open: the set-apart `close to wording` findings are not compared, so D3 would still pass
if git-scrub's paraphrase rule stopped finding one the commit checker finds. To keep that
check, record the current locations as known differences and fail on any beyond them.

## 23. Wording lookup order (C3.2)

The lookup follows C3.2's order: each prompt's own session first, then, only for the keys
it leaves, one search of the other transcripts, in the C locale, by eight greps in
parallel, returning only the matching lines for jq to read. A paraphrase key is searched
for by its longest word and kept to the lines holding every other word. E10 has the
timings. `GIT_SCRUB_GREP` names the grep the lookup runs, so the tests can see which
searches run. `test/wording-tests.sh` adds O1 (held in its own session and another: not
reported, no other transcript read, no search of every transcript), O2 (held only in
another session: not reported, that transcript read) and P1 (a paraphrase: reported with
no transcript holding it, not reported with one holding every word, which is read, and a
transcript holding only some of the words not read).

Each fault below, planted in a copy of the package, makes the named checks fail:
- The shared search run first: "O1: no other session's transcript is read" and
  "O1: no search over every transcript".
- Step 2 removed: O2's two checks.
- Only the longest paraphrase word searched for: "a transcript holding only some words is
  not read", in both the file and the line versions.
- Only one of the eight greps run: O2's and P1's rule-out checks.

`git scrub history` over a public repo gives the same findings, location and

Reading only the matching lines narrows one case: a key whose own regex misses, for its
words being split by something like `\r` or `\u00a0` in the JSON, is found only in a
line another key's regex matched; reading the whole file would find it.
Not covered by a test: a transcript line longer
than a pipe buffer, which each grep's own output file is there for.

`wording.awk` runs in the C locale, which gives the same candidates and keeps
the 200-line diff with no hit within
E10's budget. Open for E10: the write hook's
200-line check and the model sweep's time on a 200-line diff. Also open: item 12.
`test/e9-tests.sh` runs in `run-tests.sh`.

Running a long test from the Bash tool: each sandboxed command has its own process list,
so `pgrep` there cannot see a run started by another command, and a job left running with
`&` inside a backgrounded command is killed when that command ends; run it in the
foreground of the backgrounded command, and stop it with its task id.

## 24. `tree` over 2,000 files — **LATER**

Over a 2,000-file repo, `tree` takes minutes with wording off and far longer
with it on; E10 has the measurements. E10 no longer sets a budget for `tree`: only a
user running it by hand waits on it, since no hook, neither the write hook nor a push,
calls it (C2.1). The speed work below stays for a later version.

Stage 1, **DONE**: `skill/lib/labelfn.awk` writes `lmatch(i, s)` from the
run's labels file, built-ins and the repo's own `labels.tsv` alike, with each label's ERE
as a regex literal, `/` escaped; `stage1.awk` takes it as a second `-f` and calls it in
both `check()` and `redact()`, with the same findings as a per-line compiled check.

For wording, most of the time is step 2's loop per prompt, which
sends every matched line through `produced`'s jq once for each prompt with a run key
left, so the same JSON is parsed once per such prompt.

Step 2's single parse, **DONE**: `produced_tagged()` parses the matched
lines once, as file<TAB>ms<TAB>string, and each prompt keeps those from other files and
before its own time, in the same order as before, then runs `lookup.awk` over them;
paraphrase lines still go through `produced()` per key.

jq's escaping. Most of the loop's time per prompt goes to
the paraphrase keys' search, nearly all of it in `produced()`'s jq; the rest goes to
`lookup.awk`. jq 1.6's `gsub("\n"; "\u001e")` takes time that grows much faster than the
string, so a few long transcript lines take far longer than many lines with
shorter strings. `produced()` and `produced_tagged()` escape with `@tsv`,
which jq runs in C, and `lib/untsv.awk` decodes it, newlines to \036. The
strings are byte for byte the same as with `gsub`, on long transcript lines and
in the tagged form.
`lookup.awk` builds clauses only when a paraphrase key is among its keys, since only
paraphrase keys read them.

The clause check, **DONE**. Nearly all of `wording.awk`'s time is the clause check, which
would otherwise join every span of 5 to 40 words at every word position, and nearly
every join finds no clause.
It tries a span only where its first 5 words begin a
typed clause, and only at lengths a typed clause has, in the same order. The candidates
are byte for byte the same as a full join's on the planted cases, with HEAD's text
and without.

The paraphrase search. Rather than one `grep -F` per paraphrase key over every
transcript, one `grep -F -f` searches for every
key's longest word at once, and each key keeps the lines holding all of its words, so jq
still reads only lines holding every word (P1's checks).

One lookup for the prompts with no paraphrase key. Re-reading `runstrings` for each prompt
is a large part of step 2's loop.
`lib/lookup-runs.awk` reads `runstrings` once for the prompts with no paraphrase key
left, and tests each prompt's keys against the same text `lookup.awk` built from its
strings, in the same order, so it rules out the same keys. The prompts with a paraphrase
key keep the per-prompt path, since their run keys are tested against the paraphrase lines
too. `test/wording-tests.sh` adds O3: a typed run held only in another session, in a
prompt with no paraphrase key, is not reported and that transcript is read; with the
transcript removed it is reported. With `lookup-runs.awk` made to hold nothing, O3's first
check fails.

To do: the paraphrase keys' filter lowercases all matched lines once per key, most of
that part's time; one filter for every key at once would
remove most of it.

A push reads only its new commits, not the tip's tree (C2.1), so this
time is paid only by `git scrub tree` run by hand. A push is fast when every new
commit passed its hooks, and checks only the added lines of one that did not.

The 2,000-file repo is built by copying the tracked files of this repo and two others
(`git archive HEAD`, files under 200 KB, no images or archives)
into `copy0/`, `copy1/` and onwards until there are 2,000.

## 25. Check speed: start from the lines being checked (E10)

Built, without a cache (C3.4):
- `skill/lib/prompt-keys.awk` and `prompts LINES`: the prompt log's display fields are taken
  with one grep; the words of the lines' 5-word windows and clauses are counted there; each
  window is searched for by its rarest word, each clause of 4+ content words by its p - 3
  rarest; only the log lines found, and holding every word of a window or 4 of a clause,
  are read. A run over more than 20,000 lines reads every prompt.
- `wording.awk` counts HEAD's words only for the lines' clause words, over HEAD's lines
  holding one (whole-word grep after `tr` splits them as `words()` does).
- `stage1.awk` gets only the dictionary words a value could be, and HEAD only when figures
  are on.

E10 has the timings.

Tests: `test/wording-tests.sh` adds K1 to K5 over a prompt log of 250 filler prompts and
the prompts under test past its first 200 lines: K1, a 6-word run quoted, is reported and
its prompt read, and not every prompt; K2, a prompt sharing two of K1's words, and K3, a
filler prompt, are not read; K4, a paraphrase sharing 5 of 7 content words only in the
plural, is reported and its prompt read, and not every prompt; K5, a prompt log in another
format, exits 2. `test/stage1-tests.sh` adds a name whose part is a dictionary word
(`garden`), which is not reported, while its other part is.

Each fault below, planted in a copy of the package, makes the named checks fail:
- The prompt search not narrowed: K1's and K4's "not every prompt" checks, K2 and
  K3.
- The search without each word's plural: K4's two checks fail.
- A paraphrase needing every content word in the prompt, not 4: K4's two checks fail.
- The log format check removed: K5 fails, exiting 0.
- Only each whole value asked of the dictionary, not its parts: "'garden', a dictionary
  word in a name, is not reported".
- HEAD never given to stage 1: "N2 (E5): pass" fails, a check already in the suite.

A staged check with no finding reads every prompt for the model sweep, so K1's and
K4's read checks also check that a filler prompt is not read; without it, the faults
above that stop K4 being reported would still pass its read check.

The model sweep reads every prompt, for the owner's wording in its own prompt, only when
it runs: `staged`, `message`, `push` and `history --sweep` read them before calling it,
even with `sweep=0`, `SWEEP_SKIP=1` or no categories. K6 checks it: with `sweep=0`, a line
with no finding is not reported and no filler prompt is read. Faults and the checks
they fail:
- The read before the sweep is called: K6's read check.
- The read removed from the sweep: "the owner's related wording is sent with its value
  removed".

Moved to a later version: E10 is met with the transcripts in the page cache
(E10 has the timings, and the cost of a cold read), so none of these is needed for it.
- The filter's search returns most of the prompt log: the words searched for are each
  in some prompts and together in most, so nearly all the time of a 200-line check is
  `prompt-keys.awk`'s filter, not splitting the display
  fields, counting, picking or the search.
  The filter tests a window's second rarest word before the rest, as most lines
  fail there, and keeps the same lines. None of these narrows the lines or is faster,
  each keeping the same lines: searching windows with a common rarest word by their two rarest
  words; a second grep for any second-rarest word;
  one `grep -n -o` of every condition word, testing the words found per line before
  the full filter.
  What is left is the
  filter's own time. With the second-word test applied to paraphrases
  too, K4's two checks fail.
- A per-tool-call write hook is over E10's 1 s budget on 200 lines of code
  (`test/measure-e10.sh`; E10 has the breakdown).
  Item 26 moves it to the end of each reply, under E10's 3 s budget.
- C3.2's step 1 finds each prompt's session with a `find` over every transcript and decodes
  the whole session; the paraphrase loop lower-cases the matched lines once per key.
- `history_identities` runs four processes per commit; `sweep-wording.awk` reads every prompt
  once per 400-line batch.
- Reading HEAD's whole text costs every check. It is now read only
  when a check needs it, once per run (C6.4): for stage 1 with figures on, and for the
  wording check once a prompt could give a candidate and a line has a word to ask HEAD
  about. Small edits of code often have no such prompt and skip the
  read, while 200-line samples of code still read it. Reading only the
  lines holding a wanted word does not pay: most lines hold one, and a
  case-insensitive `git grep` for 400 words is slower than reading every line.
  `test/wording-tests.sh` adds K7 (no such prompt: HEAD not read; K1's line: read once) and
  K8 (C3.3: K4's words on 6 of HEAD's lines each, so K4 is not reported). Without
  the read only when needed, K7's first check fails; with HEAD never read for wording,
  K7's second check and K8 fail. K8 is the only check that needs HEAD read.

## 26. The write hook once per reply (E12, C12.1, C12.3, E10)

A `PostToolUse` write hook would make every tool call that writes lines
wait for the check, over the 1 s budget per call for 200 new lines, and a reply
often holds several file edits. So it is a `Stop`
hook: when Claude finishes a reply, it checks the lines changed since the end of the
session's previous reply and, on a finding, blocks the reply from ending with the file,
line and rule, so Claude rewrites the line before handing back. A line written early in a
reply can be copied by a later write before the check sees it; the check reports both.
E10's 1 s per tool call is gone; the hook's check is the same as at commit, under its 3 s.

`test/write-hook-tests.sh` adds "C12.1: the write hook is a Stop hook, not a PostToolUse
one", from `manifest.sh`'s `settings_merge`, and runs every write-hook check with a `Stop`
event; its 200-line check is timed against 3 s. Against a `manifest.sh` that registers
a `PostToolUse` hook, the Stop-hook check fails.

## 27. Lists every repo shares (C8.8)

Turning git-scrub on in a repo can need the same values as the public repo and the
private repo: the Slack export's people and channels, the public repo's build inputs, and
the private repo's forbidden patterns. With a config folder per repo, each list would
be copied into every repo, or the config would point at files inside those repos.
Copies go stale when a value is added to one; a config pointing into another repo stops
every check once that repo or its old checker is deleted, which is what items 7 and 8 do.
The folder `state/all/` now holds the lists every repo shares, read before each repo's
own (C8.8). Items 7 and 8 move their repos' lists into it, not into their own folders.

`test/shared-tests.sh` adds 12 checks: two repos with folders of their own each refuse a
value only in `all/values.txt`, a match only in `all/patterns.ere` and a value from a file
`all/sources.tsv` names; one repo's `allow.txt` clears a shared value there and not in the
other; a repo with no folder still exits 2; `rewrite` deletes a message line only
`all/message-lines.ere` matches; a passed commit is checked again at push after a value is
added to `all/values.txt`.

## 28. Lines with no value to swap, removed from every version — **OPEN** for C7.3, E7

`history --map` writes `lines.tsv`; `rewrite` deletes or replaces each listed line in
every version of every file. Needed for the scrub of claude-skills and for E11, since the
public repo's history needs lines changed inside every version of some files.

## 29. A value already in the tree, refused at push — **OPEN** for C2.4, E11

The private repo's push checker reads the pushed tip's whole tree on every push. C2.1
reads only the commits sent, so a value added to the config after its line was pushed is
never refused at push. The mechanism has to keep E10's budgets.

## 30. Hooks that run sandboxed — **OPEN** for C8.9, E11

Inside Claude Code's sandbox on this machine, git-scrub's log and passed list can't be
written, and the model sweep reaches the API only when the command is allowed to. Under
the remote workstation's git-hook sandbox there is no network, the transcripts are hidden, only the
test log folder is writable, and `core.hooksPath` comes from `GIT_CONFIG_*`, so the hooks
`enable` installs in the repo's own config never run. To decide: where the log and passed
list go, and what a commit does there when the sweep or the wording check can't run (refuse,
pass with the check named as not run, or defer the check to the push from outside the
sandbox).

## 31. Whole commit messages replaced — **OPEN** for C7.6, E7

`messages.tsv` maps a subject to a new message, so subjects can be replaced from a map
and doc commits cut to their subject, as the public repo needs.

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

## 36. Where the record of finished work lives — **OPEN** for D2, C4.4

D2 requires each fail-first fault and its failing output in this file. In a public repo the
model sweep refuses that record as narrative (C4.4), and so does the rule that a public
repo holds requirements, behaviour, usage and technical reasons only. To decide:

1. Done entries live outside the tree (for example the repo's config folder); this file keeps
   only open items, each stated as the requirement it serves; D2 names the new place; the
   scrub drops the old entries from history.
2. This file keeps done entries, each only the requirement, its tests and the fault each
   test fails against.
3. This file keeps its form and is exempt from the sweep, through a per-path setting that
   does not exist yet.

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
