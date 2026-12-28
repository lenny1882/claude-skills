# git-scrub — backlog (done)

Finished items, in number order. Open items are in `BACKLOG.md`; requirements are in
`REQUIREMENTS.md`.

Each entry names the requirements it serves, the code, and the tests. For D2, it lists each
fault planted in a copy of the package and the checks that fail against it. The suite
passes with every fault removed; E4's checks with the real `claude` run only when asked.

---

## 1. Hook point: commit and push — C8.6, E8

Both. Commit time stops a value before it is in any object. Push time catches commits made
with `--no-verify`, by a rebase, or in a clone without the hooks, and re-checks only what
commit time did not pass.

## 2. Install model: per repo — C8.7, E8

`git scrub enable` per repo, chained to the repo's own hooks. A global `core.hooksPath`
replaces each repo's own hooks, and a repo that sets its own `core.hooksPath` bypasses a
global one.

## 3. Per-repo config location — C8.1, C8.3, C8.4, C8.5, E8

The claude-package-kit state path for a skill, `~/.claude/skills/git-scrub/state/<id>/`.
The id is the root commit hash: a remote URL changes with an SSH or HTTPS form, a rename or
a host move; a path changes with a moved checkout; a repo can have no remote or several. A
shallow clone reads the root from a commits-only bare clone of its remote. A repo with no
config fails closed. Uninstall keeps the config unless told otherwise.

## 4. Wording cache — dropped, C3.4

There is no wording cache: each run reads its inputs afresh.

## 5. Speed budget — E10

Set by git-scrub's own two costs: one pass over the prompt log
against a 200-line diff, and one lookup over the transcripts. E10 has the budget and the
figures.

## 6. Planted-case set for the differential test — D3

`test/cases/`:
- `cases.tsv`: one row per case, each with the requirement it serves, where it goes (a
  file, the message, or a scenario), the line, git-scrub's expected categories and the
  commit checker's (`-` where the commit checker can't take the case). There is a case per
  value source, label, category and C1.3 boundary case; one for each of the four fixes (a
  forced sweep failure X1, a working-copy-only value X2, a tracked path with a space X3,
  HEAD's text read once X4); and one for each wording rule where the two checkers differ
  (C3.1, C3.2, C3.5, C3.6).
- `sources/`: invented values (literal, ERE, a build-inputs-shaped JSON file, a Slack
  export), `sources.tsv`, the allowlist, repo labels, a message-line pattern and test
  categories.
- `prompts/`: a prompt log and transcripts for two projects, with a subagent transcript,
  Claude reply text, a tool call's input, a tool's output and a pasted prompt.
- `make-corpus.sh`: E3's 200 invented prompts, their transcript and a 2,000-line docs tree
  quoting none of them, the same bytes on every build.
- `check-cases.sh`, run by `run-tests.sh`: the manifest's shape, a case for each
  requirement and label, every fixture parsing, every jq source running, and the corpus
  repeating.

The commit checker gives the `checker` column on 54 of 55 file and message rows; V12 adds
the scratch-path label when the export path is under `/tmp/claude-<uid>`, as its note says.

| Fault | Fails |
|---|---|
| A row cut to 6 fields | "every row has 7 fields" |
| The Claude scratch path label's only case set to `pass` | "a case for the label: Claude scratch path" |
| A malformed line in the prompt log | "every line parses: prompts/history.jsonl" |

## 10. The private repo's sanitising rules — E11, C1.5, C4.4, C7.2, C7.5

Specified in REQUIREMENTS.md as C7.5 and E7's acceptance (deleting message lines), C7.2
(any placeholder), C4.4 (public-repo categories) and E11's acceptance (the allowlist, and
the private repo's own requirement still passing). Item 8 applies them to the private repo:

1. **Forbidden list.** Outside the repo, one ERE per line, case-insensitive, `#` and blank
   lines skipped: the work email, the real user name, client repo names, local paths,
   session links and `Claude-Session:` trailers.
2. **Checked at push.** The pushed tip's tree, and each new commit's message and added
   lines. Binary files are skipped (`git grep -I`). Each hit prints cut to 200 characters.
3. **Identity.** Every new commit's author and committer is exactly one name and noreply
   address, set in the clone's own git config.
4. **Visibility.** An anonymous GitHub API request gets 404. Checked after any change to
   the repo's settings, never from a hook.
5. **Fail-first.** A planted line and a wrong author on a throwaway branch are each
   refused, with no `FAULT=` switch.
6. **New content stays scrubbed.** New files and commits don't bring back a value the
   history rewrite took out.
7. **Placeholders, not values.** A per-person value in a doc or script is a placeholder: a
   fixed user name, a generic test user, numbered client names (`client_a` onwards). A
   script that needs the real value stops until it is filled in. A file pasted into a
   console has its placeholders filled at paste time.
8. **Allowed values.** The directory's domain and a Bitbucket workspace name are not
   forbidden; they go in the private repo's allowlist.
9. **Test fixtures.** A fixture that needs a session link builds it at run time.
10. **The history rewrite.** Every value replaced, every commit's identity rewritten,
    `Claude-Session:` trailer lines deleted from messages, and handoff files folded into
    the plans and removed.

E11's wrapper keeps `scrub-check.sh`'s labels and `FAULT=` runs, and the private repo's
requirement keeps passing its own `criteria-status.sh` row.

## 11. The commit checker's rules — C1.4, C4.1, C4.4, D3

The first name forbidden, case-sensitive; attributions, reported speech and
answered-question logs forbidden; narrative and commentary a category; a placeholder never
described; figures measured on the owner's data counted as activity figures; the owner's
phrases forbidden in tests and fixtures. Stage 1 labels for the first name, a dated
attribution, an `Answered` line and `released as/in` a version. In REQUIREMENTS.md as
C1.4, C4.1, C4.4 and D3.

## 12. Wording already in HEAD — C3.7, E3, E12

At commit, at push and in the write hook, a run or clause a line of HEAD's tracked text
already holds is not reported; a paraphrase still is. `history` and `tree` keep every hit.

Test: `test/wording-tests.sh` K9, K1's line committed then repeated in a new file: only the
paraphrase finding at commit; `tree` still reports the committed line.

| Fault | Fails |
|---|---|
| No HEAD skip | K9's first check, the run reported again |
| The skip applied in `tree` and `history` | K9's second check, "C7.3: wording listed, not clean" |

## 13. Stage 1 — E1, C1.1 to C1.6, C7.5 (message), E5

Code: `skill/bin/git-scrub` (`staged`, `message`, `text`, `enable`, `disable`, `id`),
`skill/lib/stage1.awk`, `skill/lib/labels.tsv`, `skill/lib/common.txt`.

Test: `test/stage1-tests.sh`: every planted file and message row stage 1 alone decides; the
C1.6, C4.4 public-off and E5 opt-in scenarios; E1's commit acceptance through the hooks;
the log holding no value; C8.4's exit 2 with no config; a name's part that is a dictionary
word (`garden`) not reported, and its other part reported.

| Fault | Fails |
|---|---|
| C1.3's boundary check removed | B3, B7 |
| The Slack id label deleted | V16, L9 |
| The allowlist ignored | V15, "the allowlisted commit is made", the two clean-commit checks after it |
| Only each value whole asked of the dictionary | "'garden', a dictionary word in a name, is not reported" |
| HEAD never given to stage 1 | "N2 (E5): pass" |

## 14. Wording — E3, C3.1 to C3.6

Code: `skill/lib/wording.awk` (6-word runs, typed clauses of 5+ words, paraphrases against
the prompt log), `skill/lib/lookup.awk` (rules out what Claude, a tool or a subagent
produced first).

Test: `test/wording-tests.sh`: the planted wording rows; the public-default, off-elsewhere,
`wording=1` and `run_length=8` scenarios; exit 2 with no prompt log; the log holding no
wording.

| Fault | Fails |
|---|---|
| The C3.2 lookup skipped | W7, W8, W9, W10 |
| Run length 7 | W1, the `wording=1` scenario |
| Pasted text read into the prompts | W11 |

E3's measure, `test/measure-e3.sh` over the corpus, where every hit is false. One in eight
prompts opens with a stock phrase as a clause of its own, one in eight has one inline, one
in five pastes back a tool output line its transcript printed. False hits:

| Rule | False hits |
|---|---|
| Runs of 5 / 6 / 8 | 274 / 88 / 0 |
| Clauses of 4+ / 5+ / 6+ | 247 / 160 / 76 |
| Paraphrase, common words removed (C3.3) | 0 |
| Defaults together (runs of 6, clauses of 5+, paraphrase) | 172 |

Of the 88 at runs of 6, 76 are three 6-word stock phrases and 1 a chance run of the
corpus's small vocabulary; the 160 clauses of 5+ are all stock phrases typed as their own
clause; the 76 of 6+ are the ones runs of 6 catch. No pasted-back tool output line is
reported. The run length is 6 and the clause floor 5: shorter runs and a floor of 4 add
false hits, longer runs miss quotes, and a floor of 6 catches nothing runs of 6 don't.

## 15. Push, tree, hooks and lookup — E2, E8, C2.1, C2.2, C6.2, C6.3, C8.3, C8.4, C8.6, C8.7, P2

Code: `git scrub push` checks each new commit's identity, and its added lines and message
unless it is on the passed list under the config's current hash; a deleted ref is skipped.
`git scrub tree` reads the commit through `git grep --null`. `enable` installs
`pre-commit`, `commit-msg`, `post-commit` and `pre-push`, chained to the repo's own hooks in
`.git/hooks` or, where `core.hooksPath` is set, from a hooks directory of its own that
forwards every other hook there; `disable` puts either back. The id lookup covers a shallow
clone through a commits-only bare clone, writes the match to `scrub.id`, and gives a repo
with no commits a generated id that its first commit moves to the root hash.
`manifest.sh` puts `git-scrub` on `PATH`; the copy finds `lib/` in the installed skill.

Test: `test/e8-tests.sh`. Its shallow-clone source has two commits, since with one the
shallow tip is the root itself.

| Fault | Fails |
|---|---|
| Every new commit treated as passed | "a config change rechecks passed commits" |
| The shallow-clone step skipped | the shallow clone, its `scrub.id`, the unreachable remote, the reachable-again case |
| No forwarders for the other hooks in `core.hooksPath` | "other core.hooksPath hooks still run" |

## 16. Model sweep — E4, C4.1 to C4.4

Code: `sweep()` in `skill/bin/git-scrub` sends batches of 400 lines to `claude -p` on
stdin, with the repo's categories, `skill/lib/public-categories.md` in a repo marked
public, the public instruction, and the related typed clauses chosen by
`skill/lib/sweep-wording.awk` with values removed by `stage1.awk`'s redact mode.

Test: `test/sweep-tests.sh`, with a fake `claude` every other test also gets: no stage-1
value in the prompt; the redacted wording; the categories and public part; a finding
blocking with exit 1; an unusable answer and a failing `claude` each exiting 2 with the
batch named; 451 lines in two batches, the second run after the first fails;
`SWEEP_SKIP=1`; `sweep=0`; no sweep after a stage-1 finding. With the real `claude`: S1 to
S5 and S7 to S9 reported, S6's message reported, C0 clean.

| Fault | Fails |
|---|---|
| The wording list sent without redaction | "no stage-1 value is in the prompt", "related wording sent redacted" |
| An unusable answer treated as clean | both X1 (C4.2) checks |
| The built-in public categories emptied | "categories in the prompt" |

## 17. History — E6, C6.0, C6.1, C6.5

Code: `git scrub history` lists every object reachable from any ref once (`git rev-list
--all --objects`), reads the blobs through one `git cat-file --batch`, skips a blob with a
NUL in its first 8,000 bytes, and checks every commit message line, author and committer.
`--sweep` sends each distinct line to the model once.

Test: `test/history-tests.sh`: a value in a blob later deleted found by `history` and not
`tree`; a working-copy-only value by neither; a blob in three commits and two paths found
once; a binary blob skipped; a message value and an author value found; no sweep unless
asked; each distinct line sent once.

| Fault | Fails |
|---|---|
| Every commit's tree read instead of each blob once | C6.1, the deleted-blob and message cases |
| Binary blobs not skipped | "a binary blob is skipped" |
| Messages not read | "a message value" |

A blob read once per path is not a fault the tests can plant: `rev-list --objects` gives
each blob once, at its first path.

## 18. History rewrite — E7, C7.1 to C7.5, E8 (after a rewrite)

Code: `git scrub rewrite` refuses on a dirty tree, writes `.git/scrub/rewrite-<date>.bundle`
at mode 0600, pipes `git fast-export --all` through `skill/lib/rewrite.awk` into `git
fast-import`, resets the working tree, moves the config to the new root hash and clears its
passed list, then runs `history` and lists the outward steps. `history --map` writes a
starting `map.tsv` with numbered placeholders.

Test: `test/rewrite-tests.sh`, E7's acceptance: values in three commits' blobs, one
message and one author, a trailer in two messages, a dropped directory; after the rewrite
no trace of any value, each reading as its placeholder, no trailer, the rest of each
message unchanged, the path in no commit, every identity rewritten, the bundle restoring
the old history and not sent by a push; C7.3's wording case.

| Fault | Fails |
|---|---|
| Message lines not deleted | the trailer check, the unchanged-message check |
| Paths not dropped | "the dropped path is in no commit" |
| Blobs not rewritten | the clean-history check, three values' traces, the placeholder check |

## 19. Uninstall keeps the config — C8.5, E8 (uninstall and reinstall)

Code: `pre_uninstall` in `manifest.sh` refuses, with nothing removed, while the skill's
`state/` holds any repo's config, unless `--keep-state` is given or `delete` is typed.

Test: `test/uninstall-tests.sh`: `uninstall.sh --yes` with no terminal refuses and leaves
the package and config in place; `--keep-state` removes the package and keeps the config;
a reinstall finds it.

| Fault | Fails |
|---|---|
| The refusal removed | all three |

## 20. Write hook — E12, C12.1 to C12.4

Code: `git scrub write-hook` and `git scrub write-hook-end` (`SessionEnd`), registered by
`manifest.sh`'s `settings_merge`. Outside an enabled public repo the hook returns at once.
Inside, it lists every uncommitted line, keeps those not in the session's saved diff
(`.git/scrub/seen-<session>`, mode 0600), runs them through `git scrub text`, and answers
with a block decision whose reason names each file, line and rule. Item 26 makes it a
`Stop` hook.

Test: `test/write-hook-tests.sh`, fed the JSON Claude Code sends: a Write holding a 6-word
typed clause, an Edit adding a dated attribution and a Bash heredoc appending a release
line each reported; the report never holds the wording; an unfixed line not reported
again; a clean write produces nothing; the saved diff mode 0600 and removed at session end;
a repo not marked public, and one not enabled, each under 50 ms. The not-public check reads
the first of its five timed calls, since by the last the line has been seen.

| Fault | Fails |
|---|---|
| No saved diff kept | "not reported again", "a clean write produces nothing" |
| The matched text left in the report | "the report never holds the wording" |
| The public-repo check removed | "not public: nothing within 50 ms" |

## 21. Visibility check — C2.3

Code: `git scrub private [REMOTE]` reads the owner and repo from a GitHub remote (SSH,
HTTPS or `ssh://` form), asks `https://api.github.com/repos/<owner>/<repo>` with no token,
and exits 0 on 404, 1 on 200, and 2 on any other answer or a remote that is not GitHub.

Test: `test/private-tests.sh`, with a fake `curl`: each URL form asks for the right repo,
no token reaches the request, each answer gives its exit code.

| Fault | Fails |
|---|---|
| `.git` left on the repo name | the SSH and `ssh://` cases |
| A 200 passing | "200 fails" |
| A token passed through | "the request carries no token" |

## 22. Differential test — D3

Code: `test/d3.sh PUBLIC-REPO` runs the commit checker (by symlink, from where it is) and
git-scrub in temp clones, compares locations and categories only, logs to
`${TMPDIR:-/tmp}/d3.log` and lists the differing locations in `d3-detail.tsv`, mode 0600.
`GIT_SCRUB_FINDINGS=FILE` makes git-scrub write every finding's location and category.
Both sides set apart `wording`, `close to wording` and `identity` findings.

Against a public repo, 3 checks:
- The planted set: 45 rows give the same findings from both checkers and 8 differ as the
  manifest says.
- HEAD's tree: no difference outside the wording rules; the set-apart `wording` and
  `close to wording` findings differ between the two checkers.
- The full history: no difference outside the wording rules; the set-apart `wording` and
  `close to wording` findings differ between the two checkers.

## 23. Wording lookup order — C3.2, E10

The lookup searches each prompt's own session first, then, only for the keys it leaves,
the other transcripts once, in the C locale, by eight greps in parallel, returning only the
matching lines for jq to read. A paraphrase key is searched for by its longest word and
kept to the lines holding every other word. `GIT_SCRUB_GREP` names the grep the lookup
runs, so the tests can see which searches run. `wording.awk` runs in the C locale.
`git scrub history` over a public repo gives the same findings, location and
category, as the per-prompt order.

A key whose own regex misses, for its words being split by `\r` or ` ` in the JSON,
is found only in a line another key's regex matched. No test covers a transcript line
longer than a pipe buffer, which each grep's own output file is there for.

Test: `test/wording-tests.sh` O1 (held in its own session and another: not reported, no
other transcript read, no search of every transcript), O2 (held only in another session:
not reported, that transcript read), P1 (a paraphrase: reported with no transcript holding
it, not reported with one holding every word, which is read; a transcript holding only some
of the words not read). `test/e9-tests.sh`.

| Fault | Fails |
|---|---|
| Every transcript searched before the prompt's own session | "O1: no other session's transcript is read", then "O1: no search over every transcript" |
| Step 2 removed | O2's two checks |
| Only the longest paraphrase word searched for | "a transcript holding only some words is not read", file and line versions |
| One of the eight greps run | O2's and P1's rule-out checks |

Inside Claude Code's Bash sandbox each command has its own process list, so `pgrep` cannot
see a run another command started, and a job left running with `&` inside a backgrounded
command ends with that command. A long test runs in the foreground of a backgrounded
command and is stopped by its task id.

## 24. `tree` speed, the parts built — E10

The open part is item 48 in `BACKLOG.md`.

- `skill/lib/labelfn.awk` writes `lmatch(i, s)` from the run's labels file, each label's
  ERE as a regex literal; `stage1.awk` calls it in `check()` and `redact()`.
- `produced_tagged()` parses the matched transcript lines once, as
  file<TAB>ms<TAB>string; each prompt keeps those from other files and before its own time.
- `produced()` and `produced_tagged()` escape with jq's `@tsv`, decoded by
  `lib/untsv.awk`, newlines to \036. jq 1.6's `gsub` grows much faster than the string.
- `lookup.awk` builds clauses only when a paraphrase key is among its keys.
- `wording.awk`'s clause check tries a span only where its first 5 words begin a typed
  clause, and only at lengths a typed clause has.
- One `grep -F -f` searches for every paraphrase key's longest word at once.
- `lib/lookup-runs.awk` reads the transcript strings once for every prompt with no
  paraphrase key left.

Each change gives the same findings as the code before it: on the planted cases `staged`
and `tree` alike, and on a large repo built from the tracked files of public
repos (`git archive HEAD`, files under 200 KB, no images or
archives, copied into `copy0/`, `copy1/` onwards). E10 has the timings.

Test: `test/wording-tests.sh` O3, a typed run held only in another session, in a prompt
with no paraphrase key: not reported and that transcript read; with the transcript removed,
reported.

| Fault | Fails |
|---|---|
| `lookup-runs.awk` holds nothing | O3's first check |

### Reads done once

- C3.2's step 1 lists the transcripts once for every prompt and for step 2, and decodes
  each of the prompts' own session files once, however many prompts share it, into a file
  per session file; each prompt reads its own files' strings and keeps those produced
  before it.
- The paraphrase keys' filter reads the matched transcript lines once, lower-casing each
  line once and trying every key on it, into a file per key.
- `history` checks every commit's author and committer against the identities (C2.2) in
  one read of `git log`.
- `sweep-wording.awk` picks every sweep batch's typed clauses in one read of the prompts,
  and they are redacted in one pass.

Each gives the same findings, in the same order, as one read per prompt, key, commit or
batch: `text` over lines quoting a prompt log and transcripts, `history` over a repo with
an identity set, and `sweep-wording.awk` over four batches. E10's measured checks do not
reach these paths.

Tests: `test/wording-tests.sh` O4, one session serving two prompts that typed the same
sentence, with Claude's copy of it between them: reported while the earlier prompt is in
the log, not reported with only the later one. `test/history-tests.sh`, "C2.2: history
reports each author and committer not among the identities, and only those".
`test/sweep-tests.sh`, "C4.1: each batch is shown the typed clauses that share words with
its own lines".

| Fault | Fails |
|---|---|
| step 1 keeps a session's strings from after the prompt | O4's first check |
| step 1's per-file strings written nowhere | O4's second check, O1 |
| the paraphrase filter's per-key files written nowhere | P1's "not reported" and "s-c1 read" |
| `history` compares the committer against the author's identity | C2.2's history check |
| `history` skips the identity check | C2.2's history check |
| every line in sweep batch 1 | C4.1's batch check |
| every batch shown every batch's clauses | C4.1's batch check |

## 25. Check speed: start from the lines being checked — E10, C6.4

The open part is item 48 in `BACKLOG.md`. No cache (C3.4).

Code:
- `skill/lib/prompt-keys.awk` and `prompts LINES`: the prompt log's display fields are
  taken with one grep; the words of the lines' 5-word windows and clauses are counted
  there; each window is searched for by its rarest word, each clause of 4+ content words by
  its p - 3 rarest; only the log lines found, and holding every word of a window or 4 of a
  clause, are read. A run over more than 20,000 lines reads every prompt. The filter tests
  a window's second rarest word before the rest.
- `wording.awk` counts HEAD's words only for the lines' clause words, over HEAD's lines
  holding one.
- `stage1.awk` gets only the dictionary words a value could be, and HEAD only when figures
  are on.
- HEAD's text is read only when a check needs it, once per run: for stage 1 with figures
  on, and for wording once a prompt could give a candidate and a line has a word to ask
  HEAD about.
- The model sweep reads every prompt, for the owner's wording, only when it runs.

The candidates over 2,000 lines built from a prompt log, and the findings on 200
repeated lines, 20 and 200 doc lines and this repo's recent commits, are the same as
the code before.

Test: `test/wording-tests.sh`, over a prompt log of 250 filler prompts with the prompts
under test past its first 200 lines:
- K1, a 6-word run quoted: reported, its prompt read, a filler prompt not read.
- K2, a prompt sharing two of K1's words, and K3, a filler prompt: not read.
- K4, a paraphrase sharing 5 of 7 content words only in the plural: reported, its prompt
  read, a filler prompt not read.
- K5, a prompt log in another format: exit 2.
- K6, with `sweep=0`: a line with no finding not reported, no filler prompt read.
- K7, no prompt that could give a candidate: HEAD not read; K1's line: HEAD read once.
- K8, K4's words on 6 of HEAD's lines each: K4 not reported (C3.3).

K1's and K4's read checks check a filler prompt is not read, since a staged check with no
finding reads every prompt for the model sweep.

| Fault | Fails |
|---|---|
| Every prompt read, not only those that could give a candidate | K1's and K4's "not every prompt", K2, K3 |
| The search without each word's plural | K4's two checks |
| A paraphrase needing every content word | K4's two checks |
| The second-word test applied to paraphrases | K4's two checks |
| The log format check removed | K5, exiting 0 |
| Prompts read before the sweep is called | K6's read check |
| The read removed from the sweep | "related prompt text is sent with its value removed" |
| HEAD always read for wording | K7's first check |
| HEAD never read for wording | K7's second check, K8 |

## 26. The write hook once per reply — E12, C12.1, C12.3, E10

The write hook is a `Stop` hook. When Claude finishes a reply, it checks the lines changed
since the end of the session's previous reply and, on a finding, blocks the reply from
ending with the file, line and rule. A line written early in a reply and copied by a later
write is reported in both places. The check is the same as at commit, under E10's 3 s; a
`PostToolUse` hook on every tool took 1.5 s per call for 200 new lines, against 1 s.

Test: `test/write-hook-tests.sh` "C12.1: the write hook is a Stop hook, not a PostToolUse
one", from `manifest.sh`'s `settings_merge`; every write-hook check runs with a `Stop`
event; the 200-line check is timed against 3 s.

| Fault | Fails |
|---|---|
| `manifest.sh` registering `PostToolUse` | "C12.1: the write hook is a Stop hook, not a PostToolUse one" |

## 27. Lists every repo shares — C8.8

`state/all/` holds the lists every repo shares, read before each repo's own. A list
copied into each repo goes stale when a value is added to one copy; a config pointing into
another repo stops every check once that repo is deleted.

Test: `test/shared-tests.sh`, 12 checks: two repos with folders of their own each refuse a
value only in `all/values.txt`, a match only in `all/patterns.ere` and a value from a file
`all/sources.tsv` names; one repo's `allow.txt` clears a shared value there and not in the
other; a repo with no folder still exits 2; `rewrite` deletes a message line only
`all/message-lines.ere` matches; a passed commit is checked again at push after a value is
added to `all/values.txt`.

| Fault | Fails |
|---|---|
| `skill/bin/git-scrub` with no `all/` | 9 of the 12: each shared list unread, no recheck at push |

## 28. Whole lines removed or replaced in every version — C7.3, E7

Code: `write_map` in `skill/bin/git-scrub` writes the line of each wording, figure, sweep
and narrative-label finding in a file to `lines.tsv` (or `lines.new.tsv`), once per
distinct text, with an empty replacement; the other findings' values still go to
`map.tsv`. `skill/lib/rewrite.awk` reads `lines.tsv`, split at the last tab, and in every
text blob replaces each line equal to a row's text with its replacement, or deletes it
when the replacement is empty, before values are replaced.

Test: `test/rewrite-tests.sh` "rewrite removes or replaces whole lines (C7.3)", in a repo
marked public: `history --map` writes a dated attribution in three versions of a file and a
quoted wording line once each; after `rewrite`, the attribution is gone from every
version with the rest of each unchanged, the wording line reads as its replacement, and the
history is clean.

| Fault | Fails |
|---|---|
| `rewrite` with no whole-line replacement | all four; the attribution gets a `[dated-attribution-01]` placeholder mid-line |
| `lines.tsv` not applied to blobs | "an emptied line is deleted from every version", "a line reads as its replacement", "rewrite ends clean" |
| Narrative labels sent to `map.tsv` | "history --map writes lines.tsv" |

## 29. A value already in the tree, refused at push — C2.4, C2.1, E11

Code: `push_check` in `skill/bin/git-scrub`, after the new commits: when the config's hash
differs from `.git/scrub/tree-config`, each pushed tip's tree is read with `tree_lines`
and checked at stage 1 with wording off; the hash is written there only when that finds
nothing. The tree read is one pass over the pushed tree's text lines, once
per config change.

Test: `test/e8-tests.sh` "a value already in the tree (C2.4)": a clean line committed and
pushed; once its value is added to `values.txt`, the next push is refused naming the file
and line, as is a push sending no new commit; with the line removed the push goes through;
the push after that reads no lines.

| Fault | Fails |
|---|---|
| `push_check` with no recheck of the pushed tree | "a value already in the tree is refused at push", "refused with no new commit", "the tree is read once per config" |
| The hash recorded when the tree has findings | "refused with no new commit" |
| The hash never recorded | "the tree is read once per config", "a push reads no lines for a passed commit", "a change in all/ rechecks passed commits" |

## 30a. Hooks inside Claude Code's sandbox — C8.9

The workstation's git-hook sandbox is item 30 in `BACKLOG.md`.

Code: the log and the passed list are in the repo's `.git/scrub/` (the common git
directory, shared by worktrees), mode 0600, where a sandboxed hook can write; the config
folder is only read. A config folder from before this keeps its old `log` and `passed`,
unused; the first push in that repo checks every commit not on the remote.
`hook-pre-commit` and `hook-commit-msg` run their check with
`GIT_SCRUB_HOOK=1`; there, a sweep batch whose `claude` exits non-zero is left to the push,
and the check exits 3, which the hook takes as a pass with no passed mark. Inside Claude
Code's sandbox, `claude -p` is refused `api.anthropic.com`.

Test: `test/e8-tests.sh` "config folder read-only, as in Claude's sandbox (C8.9)": a clean
commit is made, logged and listed as passed in `.git/scrub/`; a commit adding a value is
refused. `test/sweep-tests.sh` "the sweep unreachable at commit (C8.9)", with the fake
`claude` failing: a clean commit is made and says the sweep did not run; it is not on the
passed list; the push refuses while `claude` fails and passes once it answers; a commit
adding a value is refused.

| Fault | Fails |
|---|---|
| Log and passed list in the config folder | "a commit with the config read-only" |
| The sweep never left to the push | "the sweep left to the push at commit", "the push refuses without the sweep" |
| `hook-pre-commit` without `GIT_SCRUB_HOOK=1` | "the sweep left to the push at commit", "the push refuses without the sweep" |
| A deferred sweep given a passed mark | "a commit with no sweep is not passed", "the push refuses without the sweep" |

## 31. Whole commit messages replaced — C7.6, E7

Code: `rewrite` passes the repo's `messages.tsv` to `skill/lib/rewrite.awk`, which gives a
commit whose subject equals a row's first column that row's message, `\n` read as a line
break. The message-line deletions (C7.5) and the value map still apply to it. A file
holding only `messages.tsv` is enough for `rewrite` to run.

Test: `test/rewrite-tests.sh` "rewrite replaces whole messages (C7.6)": two commits'
messages replaced from the map, one with a body; a commit whose subject is not in the map
keeps its message.

| Fault | Fails |
|---|---|
| `rewrite` with no whole-message replacement | "C7.6: messages replaced" |
| `\n` left as text in the new message | "C7.6: messages replaced" |

## 34. Empty commits dropped by `rewrite` — C7.7, E7

Code: after the rewrite's import, `rewrite` exports the new history again through
`skill/lib/prune.awk` into `git fast-import --force`. A commit with a parent, no merge
parent and no file change is dropped; every later `from` and `merge` naming it names its
parent, and its ref is reset to its parent. Root commits and merges are kept. Because the
second pass reads the rewritten history, a commit the value map leaves unchanged is
dropped as well as one whose only change was a dropped path.

Test: `test/rewrite-tests.sh` "rewrite drops empty commits (C7.7)": a commit adding only a
dropped path is in no branch, and its child follows its parent; the child's tree is
unchanged but for the dropped path; a commit only swapping a value for its placeholder is
dropped; two branches whose tips were dropped point at their parent (their shared parent
is exported under only one of their names); a merge is kept.

| Fault | Fails |
|---|---|
| `rewrite` keeping empty commits | "an empty commit is dropped", "a commit emptied by the map is dropped", "a dropped tip's branch moves to its parent" |
| No ref reset for a dropped commit | "a dropped tip's branch moves to its parent" |
| Merges not exempted | "a merge is kept" |

## 36. Where the record of finished work lives — D2, C4.4

This file. Each entry names the requirements, the code, the tests, and each planted fault
with the checks that fail against it, in the present tense and without dates, so a public
repo's sweep has nothing to refuse. `BACKLOG.md` holds open items only.

## 37. `enable` fails on a failed write — C8.7

Code: `enable` in `skill/bin/git-scrub` collects every write that fails (`scrub.id`, the
hook directory, each hook file, a chained hook's move, `core.hooksPath`) and exits 2 naming
each, without "enabled".

Test: `test/e8-tests.sh` "C8.7: enable with a hook it cannot write exits non-zero and names
the write", with the repo's `.git/hooks` made read-only.

| Fault | Fails |
|---|---|
| `enable` ignoring a failed write | "C8.7: enable reports a failed write", exit 0 and "enabled" |

## 38. `disable` turns the end-of-reply check off — E12, C12.1, C8.7

Code: `write_hook` returns at once unless git-scrub's `pre-commit` is the repo's
`pre-commit` (`git rev-parse --git-path hooks/pre-commit`, which follows
`core.hooksPath`). `disable` removes it, `enable` puts it back; `scrub.id` and the config
stay.

Test: `test/e8-tests.sh` "E12: after disable the end-of-reply check says nothing" and
"E12: enabled again, the end-of-reply check reports the line".

| Fault | Fails |
|---|---|
| `write_hook` ignoring `disable` | "E12: disable turns the end-of-reply check off" |

## 39. `disable` keeps the rewrite's backup bundles — C7.4, C8.7

Code: `disable` removes `.git/scrub/seen-*` and `.git/scrub/pending`, and `.git/scrub`
itself only when that leaves it empty.

Test: `test/e8-tests.sh` "C7.4: disable keeps rewrite's backup bundles and removes the
per-session files".

| Fault | Fails |
|---|---|
| `disable` removing `.git/scrub` | "C7.4: disable keeps the bundles", `.git/scrub` gone |

## 40. D3 comparing the `close to wording` findings — dropped, D3

D3 does not compare `close to wording` findings. git-scrub's paraphrase rule (C3.3) and
the commit checker's share none: a fault in git-scrub's rule changes nothing D3
compares, so a list of known differences guards nothing. The rule is guarded by
`test/wording-tests.sh` P1, K4 and K8.

## 42. The paraphrase findings only the commit checker gives — C3.1, C3.3, E3

These findings are not paraphrases git-scrub misses. Each comes from a transcript
entry holding the sentence it matched, under the commit checker's own clause split,
content words and match rule:

| Source of the matched sentence | HEAD | History |
|---|---|---|
| A compaction summary (`isCompactSummary`): Claude's text, not typed | yes | yes |
| A typed question sharing only a product name and one verb | yes | yes |

The commit checker reads every user-type text entry of its projects' transcripts as the
owner's wording, which takes in Claude Code's compaction summaries. git-scrub reads typed
wording from the prompt log's `display` field alone (C3.1), where no summary appears. The
commit checker also matches a typed question on content words that are only a product
name and one common verb, in a document about that product. D3 reports these findings
as the commit checker's alone.

## 43. The real-claude sweep checks and the repo-wide suite — D1, E4

The repo-wide `test/run-tests.sh` runs every package's suite. git-scrub's
suite includes E4's checks against the real `claude` (S3 to
S9 and C0).

## 30. Hooks under a workstation's git-hook sandbox — C8.9, C8.10, E11

A remote workstation sets `core.hooksPath` to its hook wrappers through `GIT_CONFIG_*` and runs
each repo hook in `bwrap` with no network and nothing in the repo writable (the setup repo's
C19.1). Claude Code's own hooks run outside it.

Code: `git_own` runs git with a `core.hooksPath` set only in the environment left out;
`enable` and the end-of-reply check read the repo's own hooks folder through it (C8.9).
`set_sd` finds `.git/scrub` and probes whether the repo's git folder can be written; when
it cannot, the hooks write nothing and call no `claude`, and the push hook refuses a
commit not on the passed list as `not swept`. `git scrub sweep` (`sweep_cmd`) runs stage 1
and the model sweep outside git's hooks over the commits not yet pushed, and records them;
the end-of-reply check runs it in every enabled repo with such a commit (`unswept`)
(C8.10).

Tests: `test/e8-tests.sh` "a hooks folder set only in git's environment" (4 checks);
`test/sweep-tests.sh` "hooks that cannot write the repo ... and git scrub sweep" (9
checks). `test/workspace-rig.sh` runs a commit, a value, a push, the sweep and the push
again through the real git-hook sandbox: in the setup repo's test box (TARGET=box) and on
the workstation over SSH (TARGET=real, through the setup repo's `scripts/target.sh`). Both
check that the push is refused as `not swept` until `git scrub sweep` has run, then
passes, and `claude` is called only outside the hook sandbox.

| Fault | Checks that fail |
|---|---|
| `enable` reading `core.hooksPath` with plain `git config` | the 4 checks of "a hooks folder set only in git's environment"; on the box, each commit runs git-scrub recursively until `bwrap` fails with ENOSPC |
| no read-only handling or `git scrub sweep` | every hook and sweep check but "a value is still refused" |
| the end-of-reply check started outside the repo, reading `.git/scrub` from its start directory | "the end-of-reply check sweeps", "the end-of-reply sweep reports a finding" |

## 32. The public repo's categories for every public repo — C4.4, C8.8

The commit checker's categories for people, clients and products, company internals,
activity figures, the owner's words, the session record and local data paths, and its
allowed list, are in `state/all/categories.md`, so every public repo is swept for them.
The narrative, attribution and placeholder categories are already built in
(`skill/lib/public-categories.md`) and are not repeated.

## 33. Never-values and the owner's labels, shared — E11, C1.4, C8.8

`state/all/allow.txt` holds the company's name and short form. The owner's first name is in
`state/all/common.txt`, not the allow list: an allowed value also turns off every label
matching it, so with the name allowed the first-name label never fired. `state/all/labels.tsv`
holds the first-name label (case-sensitive), the surname label and the export-path label.
With them in place, `git scrub tree` in this repo reports the first-name label on the
lines that held it, and reports nothing for it with the name in `allow.txt`.

## 44. History and tree flag the same lines — C3.1, C3.7, C7.3

`git scrub history --map` and `git scrub tree` agree on the current tree: `tree`'s
wording and close-to-wording findings fall on the same distinct lines,
and the lines of `lines.tsv` still in the tree are exactly those lines.

`git scrub text` over the same files reports only the close-to-wording findings. That is
C3.7: `text`, `staged` and `message` drop a run or clause match that a line of HEAD's
tracked text already holds, since it was checked when it was committed. Over HEAD's own
lines every run and clause match is held, so only the paraphrase matches remain. `tree`
and `history` check that text itself and keep every match. Those lines are real wording
findings, for item 9's replacement review.

## 45. Commands, allowed lines, space-separated sweep answers, addresses after `:-` — C1.4, C3.1, C3.8, C4.2

A wording finding can fall on a line that is not typed wording: usage
lines matching prompts run as `!` commands, quoted error messages, and code. A rewrite
clears a wording finding only by changing the line.

Code: `prompt_rows` skips a prompt whose first non-space character is `!` (C3.1).
`wording` leaves out every line equal, trimmed, to one in `allow-lines.txt`, read from
`all/` and then the repo's folder (C3.8). The sweep's answer parser takes the location and
category from the two words after `FINDING` when the model writes spaces for tabs (C4.2);
a parser reading tabs alone gives such a finding the location `?`. The email label
does not start a match at `-` or `.` (C1.4): in a shell default such as `${base:-address}`,
a match starting at the `-` would take it in, and an allowed address would not
clear it.

Tests: `test/wording-tests.sh` Q1 to Q4; `test/sweep-tests.sh` Z1; `test/stage1-tests.sh`
J1 and J2. With the `!` rule
alone, `git scrub tree` does not report a line matching only a `!` command, such as
a usage line or an install path.

| Fault | Checks that fail |
|---|---|
| no `!` rule | Q1 |
| no `allow-lines.txt` | both Q3 checks |
| the tab-only answer parser | Z1; the live S1 to S5 and S7 to S9 |
| the email label starting at any of `._%+-` | J1, J2 |

## 46. `lines.tsv` rows starting with `#`, and tabs in replacements — C7.3

A Markdown heading or a shell comment is a line `rewrite` may need to replace or delete,
and a tab-separated line may need a replacement holding a tab. Every `lines.tsv` row is an
entry; none is a comment. A row is still split at its last tab, so the text may hold tabs
and the replacement holds one as `\t`. `\\` is one backslash, so `\\t` reads as a
backslash and `t`; any other backslash, such as `\n` or `\x2d`, is kept as written. A config
written before this reads its replacements byte for byte, so a backslash before `t` or
`\` in one is doubled to keep its meaning.

Code: `unescape` in `skill/lib/rewrite.awk`, applied to each replacement as `lines.tsv`
is read.

Tests: `test/rewrite-tests.sh`, "lines.tsv rows starting with #, and escapes in
replacements": the `#` row, `\t`, and `\\` with other backslashes kept.

| Fault | Checks that fail |
|---|---|
| rows starting with `#` skipped | the `#` row |
| replacements read byte for byte | `\t`; `\\` and other backslashes |
| `\t` decoded, `\\` not | `\\` and other backslashes |

## 47. A push leaves out commits already on any remote branch — C2.1

A branch moved onto commits another remote branch already holds, such as a release branch
fast-forwarded to `main`, sends none of them, so the push checks none of them. A ref's new
commits are `<tip> --not <remote sha> --remotes`, the same exclusion a new branch gets.

Code: the `push` case in `skill/bin/git-scrub`.

Tests: `test/e8-tests.sh`, "a push leaves out commits already on the remote".

| Fault | Checks that fail |
|---|---|
| `--not <remote sha>` without `--remotes` | moving a branch onto commits another remote branch holds |

## 49. A commit hook does not wait on a `claude` that cannot reach the API — C8.9, E10

A commit makes one model sweep: `pre-commit` runs stage 1 and the wording checks on the
staged lines, and `commit-msg` sweeps the staged lines and the message together. Before
calling `claude`, the hook sends one request to `ANTHROPIC_BASE_URL`, else
`https://api.anthropic.com`, with a 5-second limit. Any HTTP answer counts; with none, the
sweep is left to the push at once, the commit says so and is not marked as passed.
`GIT_SCRUB_API_URL` replaces the address, for tests with no network.

Code: `api_up()`, `sweep()` and the `staged`, `message`, `hook-pre-commit` and
`hook-commit-msg` cases in `skill/bin/git-scrub`.

Tests: `test/sweep-tests.sh`, "C8.9: with the API not answering and claude hanging, a
clean commit calls no claude, finishes in under 5 s, says the sweep did not run and is not
passed", "C8.9: a commit makes one sweep, of its staged lines and its message together,
and is passed", "C8.9: a sweep finding in a staged line refuses the commit at commit-msg".

| Fault | Checks that fail |
|---|---|
| the API check always passes | "an API that does not answer skips the sweep at once" |
| `pre-commit` still sweeps | "one sweep per commit" |
| `commit-msg` sweeps the message alone | "one sweep per commit" |

## 41. `shellcheck` over every script — D9

`shellcheck` passes on every script the package owns. `.shellcheckrc` turns off the checks
for forms the scripts use on purpose, each named there with its reason, and each
deliberate word split carries a directive with its reason. The files in `.kit/files` are
claude-package-kit's copies and are linted in that kit.

Code: `.shellcheckrc`. Tests: `test/lint-tests.sh`, "D9: shellcheck passes on every
script".

| Fault | Checks that fail |
|---|---|
| an unused local variable in `skill/bin/git-scrub` | "D9: shellcheck passes on every script" |

## 48. The wording check on prose — E10, C3.2, C3.3, C3.4

E10 times a staged diff of 100 or more lines of Markdown that HEAD does not hold yet, so
every rule, the paraphrase included, sees each line as new; it is within the 5-second
budget. At commit, `staged` skips lines the end-of-reply check passed (C12.5). C3.2's step 2
searches every transcript and keeps no index of them (C3.4).

Code: `test/measure-e10.sh`, measurement 5.

Slower than reading every line, for the same lines found:
- searching the prompt log by two rare words, a second grep for any second-rarest word, or
  a per-line word test before `prompt-keys.awk`'s filter: each keeps the same lines;
- reading only HEAD's lines that hold a wanted word: most lines hold one, and a
  case-insensitive `git grep` for 400 words is slower than reading every line.

## 50. The commit hooks do not repeat the end-of-reply check — C12.5, E10, C8.6

The end-of-reply check keeps each line it passes, as its path and text, in
`.git/scrub/cleared`, mode 0600, under the config's hash, rewritten at each check from the
lines still in the working tree's diff. `staged` does not check a line kept there under the
current config; the commit's model sweep still sweeps it. The end-of-reply check reads
lines written through Bash too, as it diffs the working tree (C12.1).

Code: `cleared_update()`, `uncleared()`, `write_hook()` and the `staged` case in
`skill/bin/git-scrub`.

Tests: `test/write-hook-tests.sh`, "C12.5: staged skips a line the end-of-reply check
passed and still checks the one it reported", "C12.5: the passed lines are kept under
.git, mode 0600, without the reported line", "C12.5: a line no longer in the working
tree's diff is dropped from the passed lines", "C12.5: after the config changes, staged
checks the passed line again".

| Fault | Checks that fail |
|---|---|
| `staged` checks every line | "passed lines skipped at commit" |
| a reported line kept as passed | "passed lines skipped at commit", "the passed-lines file" |
| the config hash not compared | "a config change drops the passed lines" |
| lines kept after they leave the diff | "the passed lines follow the diff" |

## 51. A sweep finding at the end of a reply names its file and line — C8.10, E9

The end-of-reply hook's reason gives each sweep finding's commit, file and line, as `git
scrub sweep` locates it.

Code: `write_hook()` in `skill/bin/git-scrub`. Tests: `test/sweep-tests.sh`, "C8.10: the
end-of-reply sweep names a finding's commit, file and line".

| Fault | Checks that fail |
|---|---|
| the reason keeps only the commit | "the finding's file and line" |


## 52. A prompt log per config folder — C3.1, C8.4

Claude Code keeps `history.jsonl` in its config folder, so a machine with one folder per
account may have none in `~/.claude`. The wording check reads the log of `~/.claude` and of
every `~/.claude-*` folder that has one, then those in `prompt_logs`, each file once. It
exits 2 when there is none at all, or when one found or listed is empty or unreadable.

Code: `prompt_logs()` and `prompts()` in `skill/bin/git-scrub`. Tests:
`test/wording-tests.sh`, "a prompt log per config folder", and "C8.4: wording on with no
prompt log exits 2".

| Fault | Checks that fail |
|---|---|
| only `~/.claude/history.jsonl` found | "only a second config folder has a log", "the second folder's log is read beside the first", "an empty log in a second folder" |
| `prompt_logs` not read | "prompt_logs alone is enough", "a missing prompt_logs file" |
| an empty or missing log skipped | "an empty log in a second folder", "a missing prompt_logs file" |
| a log listed once per path | "a log reached by three paths is read once" |

## 53. Slash commands and options in typed prompts — C3.1, C8.4

Code: `prompt_rows` in `skill/bin/git-scrub` skips the built-in commands that take no
sentence, drops the name of any other leading slash command, and gives one row for each
part of a prompt between options. `prompts` tells a log in another format by its `display`
fields, not by the rows it gives, since a log can open with 200 commands. Tests:
`test/wording-tests.sh` Q5 to Q12.

A command typed without a `!` that has six or more words in a row and no option among them
still matches; `allow-lines.txt` clears such a line.

| Fault | Checks that fail |
|---|---|
| built-in commands not skipped | Q5 |
| every slash command skipped | Q6, Q12 |
| the command name kept | Q7, Q8 |
| only the first command name dropped | Q8 |
| no split at options | Q9 |
| the format check reads `prompt_rows` | Q12 |
