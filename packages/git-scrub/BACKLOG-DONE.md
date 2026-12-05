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

Set from git-scrub's own two costs, measured read-only: one pass over the prompt log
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

Carried into REQUIREMENTS.md as C7.5 and E7's acceptance (deleting message lines), C7.2
(any placeholder), C4.4 (public-repo categories) and E11's acceptance (the allowlist, and
the private repo's own requirement still passing). Item 8 moves the private repo onto them:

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
Over the last 50 commits of each public repo, each commit checked at its parent, this
takes claude-skills from 8 wording findings to 4 and claude-impersonator from 1 to 1. The 5
left are command lines and phrase lists pasted into prompts, none a paraphrase.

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

Against the public repo, 3 checks, about 34 minutes:
- The planted set: 45 rows give the same findings from both checkers and 8 differ as the
  manifest says.
- HEAD's tree: no difference outside the wording rules; set apart, 17 `wording` and 10
  `close to wording` only from the commit checker, 12 `wording` only from git-scrub.
- The full history: no difference outside the wording rules; set apart, 148 `wording` and
  288 `close to wording` only from the commit checker, 464 `wording` only from git-scrub.

## 23. Wording lookup order — C3.2, E10

The lookup searches each prompt's own session first, then, only for the keys it leaves,
the other transcripts once, in the C locale, by eight greps in parallel, returning only the
matching lines for jq to read. A paraphrase key is searched for by its longest word and
kept to the lines holding every other word. `GIT_SCRUB_GREP` names the grep the lookup
runs, so the tests can see which searches run. `wording.awk` runs in the C locale.
`git scrub history` over the public repo gives the same 447 findings, location and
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

The open part is item 24 in `BACKLOG.md`.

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
44 and `tree` 43, and on a 2,000-file repo built from the tracked files of claude-skills,
maestro-drive and claude-impersonator (`git archive HEAD`, files under 200 KB, no images or
archives, copied into `copy0/`, `copy1/` onwards). E10 has the timings.

Test: `test/wording-tests.sh` O3, a typed run held only in another session, in a prompt
with no paraphrase key: not reported and that transcript read; with the transcript removed,
reported.

| Fault | Fails |
|---|---|
| `lookup-runs.awk` holds nothing | O3's first check |

## 25. Check speed: start from the lines being checked — E10, C6.4

The open part is item 24 in `BACKLOG.md`. No cache (C3.4).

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

The candidates over 2,000 lines built from the real prompt log, and the findings on 200
repeated lines, 20 and 200 doc lines and claude-skills' last 30 commits, are the same as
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
| The code before this item (`845907d^`) | K1's and K4's "not every prompt", K2, K3 |
| The search without each word's plural | K4's two checks |
| A paraphrase needing every content word | K4's two checks |
| The second-word test applied to paraphrases | K4's two checks |
| The log format check removed | K5, exiting 0 |
| Prompts read before the sweep is called | K6's read check |
| The read removed from the sweep | "the owner's related wording is sent with its value removed" |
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
| `skill/bin/git-scrub` at 1.0.0 (no `all/`) | 9 of the 12: each shared list unread, no recheck at push |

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
| `rewrite` before this item (`2ec818e`) | all four; the attribution got a `[dated-attribution-01]` placeholder mid-line |
| `lines.tsv` not applied to blobs | "an emptied line is deleted from every version", "a line reads as its replacement", "rewrite ends clean" |
| Narrative labels sent to `map.tsv` | "history --map writes lines.tsv" |

## 29. A value already in the tree, refused at push — C2.4, C2.1, E11

Code: `push_check` in `skill/bin/git-scrub`, after the new commits: when the config's hash
differs from `.git/scrub/tree-config`, each pushed tip's tree is read with `tree_lines`
and checked at stage 1 with wording off; the hash is written there only when that finds
nothing. On a clone of claude-skills (39,994 text lines) the tree read takes 1.7 s, once
per config change.

Test: `test/e8-tests.sh` "a value already in the tree (C2.4)": a clean line committed and
pushed; once its value is added to `values.txt`, the next push is refused naming the file
and line, as is a push sending no new commit; with the line removed the push goes through;
the push after that reads no lines.

| Fault | Fails |
|---|---|
| `push_check` before this item (`07fc0a7`) | "a value already in the tree is refused at push", "refused with no new commit", "the tree is read once per config" |
| The hash recorded when the tree has findings | "refused with no new commit" |
| The hash never recorded | "the tree is read once per config", "a push reads no lines for a passed commit", "a change in all/ rechecks passed commits" |

## 30a. Hooks inside Claude Code's sandbox — C8.9

The WorkSpace's git-hook sandbox is item 30 in `BACKLOG.md`.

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
| Log and passed list in the config folder (`fec95eb`) | "a commit with the config read-only" |
| The sweep never left to the push (`fec95eb`) | "the sweep left to the push at commit", "the push refuses without the sweep" |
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
| `rewrite` before this item (`6eaa6d8`) | "C7.6: messages replaced" |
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
| `rewrite` before this item (`3b038fd`) | "an empty commit is dropped", "a commit emptied by the map is dropped", "a dropped tip's branch moves to its parent" |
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
| `enable` before this item (`757a645`) | "C8.7: enable reports a failed write", exit 0 and "enabled" |

## 38. `disable` turns the end-of-reply check off — E12, C12.1, C8.7

Code: `write_hook` returns at once unless git-scrub's `pre-commit` is the repo's
`pre-commit` (`git rev-parse --git-path hooks/pre-commit`, which follows
`core.hooksPath`). `disable` removes it, `enable` puts it back; `scrub.id` and the config
stay.

Test: `test/e8-tests.sh` "E12: after disable the end-of-reply check says nothing" and
"E12: enabled again, the end-of-reply check reports the line".

| Fault | Fails |
|---|---|
| `write_hook` before this item (`757a645`) | "E12: disable turns the end-of-reply check off" |

## 39. `disable` keeps the rewrite's backup bundles — C7.4, C8.7

Code: `disable` removes `.git/scrub/seen-*` and `.git/scrub/pending`, and `.git/scrub`
itself only when that leaves it empty.

Test: `test/e8-tests.sh` "C7.4: disable keeps rewrite's backup bundles and removes the
per-session files".

| Fault | Fails |
|---|---|
| `disable` before this item (`757a645`) | "C7.4: disable keeps the bundles", `.git/scrub` gone |

## 40. D3 comparing the `close to wording` findings — dropped, D3

git-scrub's paraphrase rule (C3.3) reports no `close to wording` finding in the public
repo, in its HEAD tree or its history (D3 at `f7c112d`: 12 and 407 such findings, all from
the commit checker alone). With none shared, a fault in git-scrub's rule changes nothing D3
compares, so a list of known differences guards nothing. The rule is guarded by
`test/wording-tests.sh` P1, K4 and K8.

## 42. The paraphrase findings only the commit checker gives — C3.1, C3.3, E3

None of them is a paraphrase git-scrub misses. Each of the 419 findings (D3 at `9cd05f6`: 12
lines of the public repo's HEAD tree, 407 locations in its history, 8 of them commit
messages) was traced to the transcript entry holding the sentence it matched, with the
commit checker's own clause split, content words and match rule:

| Source of the matched sentence | HEAD | History |
|---|---|---|
| A compaction summary (`isCompactSummary`): Claude's text, not typed | 11 | 356 |
| One typed question, sharing only a product name and one verb | 1 | 51 |

The commit checker reads every user-type text entry of three projects' transcripts as the
owner's wording, which takes in Claude Code's compaction summaries. git-scrub reads typed
wording from the prompt log's `display` field alone (C3.1), where no summary appears. The
one typed question shares four content words with the lines it matched: three are the
product name and the fourth is "started", in a document about that product. No fix and no
planted case follow; D3 keeps reporting these findings as the commit checker's alone.

## 43. The real-claude sweep checks and the repo-wide suite — D1, E4

The repo-wide `test/run-tests.sh` passes at `9cd05f6`: 10 packages, none failed. git-scrub's
suite passes 272 checks, 0 failed, among them E4's checks against the real `claude` (S3 to
S9 and C0). The others: again 28, compare 30, flutter-hot-reload-mac 125, mate 36,
one-by-one 32, owl 30, phase-worktrees 49, repo-remote-control-server 100,
repo-remote-control-session 51, each with 0 failed.

## 30. Hooks under the WorkSpace's git-hook sandbox — C8.9, C8.10, E11

The WorkSpace sets `core.hooksPath` to its hook wrappers through `GIT_CONFIG_*` and runs
each repo hook in `bwrap` with no network and nothing in the repo writable (aws-workspace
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
again through the real git-hook sandbox: in aws-workspace's test box (TARGET=box) and on
the WorkSpace over SSH (TARGET=real, through aws-workspace's `scripts/target.sh`). Both
pass at `a70c801`: the push is refused as `not swept` until `git scrub sweep` has run, then
passes, and `claude` is called only outside the hook sandbox.

| Fault | Checks that fail |
|---|---|
| `enable` reading `core.hooksPath` with plain `git config` (before `a70c801`) | the 4 checks of "a hooks folder set only in git's environment"; on the box, each commit runs git-scrub 16 times until `bwrap` fails with ENOSPC |
| no read-only handling or `git scrub sweep` (before `a70c801`) | 8 of the 9 hook and sweep checks; "a value is still refused" passed before |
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
With them in place, `git scrub tree` in claude-skills reports the first-name label on the two
lines that held it, and reports nothing for it with the name in `allow.txt`.

## 44. History and tree flag the same lines — C3.1, C3.7, C7.3

`git scrub history --map` and `git scrub tree` agree on the current tree. With 1.1.0 at
`cd692db`, `tree` reports 47 findings (43 wording, 4 close to wording) on 44 distinct lines,
and the 44 lines of `lines.tsv` still in the tree are exactly those lines.

`git scrub text` over the same files reports only the 4 close-to-wording findings. That is
C3.7: `text`, `staged` and `message` drop a run or clause match that a line of HEAD's
tracked text already holds, since it was checked when it was committed. Over HEAD's own
lines every run and clause match is held, so only the paraphrase matches remain. `tree`
and `history` check that text itself and keep every match. No fix follows: the 44 lines
are real wording findings and go to item 9's replacement review.

## 45. Commands, allowed lines, space-separated sweep answers, addresses after `:-` — C1.4, C3.1, C3.8, C4.2

In claude-skills' HEAD, 15 of the 47 wording findings were not the owner's words: usage
lines matching prompts run as `!` commands, quoted error messages, and code. A rewrite
clears a wording finding only by changing the line.

Code: `prompt_rows` skips a prompt whose first non-space character is `!` (C3.1).
`wording` leaves out every line equal, trimmed, to one in `allow-lines.txt`, read from
`all/` and then the repo's folder (C3.8). The sweep's answer parser takes the location and
category from the two words after `FINDING` when the model writes spaces for tabs (C4.2);
before, all eight of E4's live findings came back with the location `?`. The email label
no longer starts a match at `-` or `.` (C1.4): in `${base:-address}`, an old line of
repo-remote-control's `rrc`, the match took in the `-` and the allowed address did not
clear it.

Tests: `test/wording-tests.sh` Q1 to Q4; `test/sweep-tests.sh` Z1; `test/stage1-tests.sh`
J1 and J2. With the `!` rule
alone, `git scrub tree` in claude-skills goes from 47 findings to 42: phase-worktrees'
four usage lines and one install path.

| Fault | Checks that fail |
|---|---|
| no `!` rule (before 1.1.1) | Q1 |
| no `allow-lines.txt` (before 1.1.1) | both Q3 checks |
| the tab-only answer parser (before 1.1.1) | Z1; the live S1 to S5 and S7 to S9 |
| the email label starting at any of `._%+-` (before 1.1.1) | J1, J2 |
