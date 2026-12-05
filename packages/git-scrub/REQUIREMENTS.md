# git-scrub — requirements

What `git-scrub` has to do. **Draft, 14 Nov 2026: not yet approved.** Numbers are never reused. An item that is overturned stays, marked with the date and
what replaced it.

Three tiers, in this order:

1. **Experience requirements** (E): what I see and do.
2. **Component requirements** (C): what each part must do so that an experience
   requirement holds, under the requirement it serves. C1.4 is the fourth component of E1.
3. **Pure component requirements** (P): things no experience requirement implies but the
   package still needs.

The definition of done is at the end. Open decisions that block an item are in
`BACKLOG.md`, finished items in `BACKLOG-DONE.md`, cited by item number where they apply.

## Where this comes from

`git-scrub` replaces two checkers that exist today, and must do everything both do (E11):

- **The commit checker**: a Python script kept in one public repo's `.git/hooks/sanitise/`,
  run from `pre-commit` and `commit-msg`. Stage 1 is local: real values, 8-word runs and
  close paraphrases of my typed prompts, new activity figures and session-record labels.
  Stage 2 sends what passed stage 1 to `claude -p` with a list of categories. It also has
  `tree` and `history` audit modes.
- **The push checker**: a bash script in a private repo, run from `pre-push`. It checks
  the pushed tip's tree and every new commit's added lines and message against a list of
  extended regular expressions kept outside the repo, checks every new commit's author and
  committer, and has a subcommand that checks GitHub shows the repo as private.

Neither is named more closely here: this package is public, and so is this file.

Settled in the 14 Nov 2026 discussion: all bash, with git, gawk, jq and coreutils (P1);
literal values matched exactly as the commit checker matches them (C1.3); the four faults
found in the commit checker fixed, not copied (C4.2, C6.2, C6.3, C6.4); a package in
claude-skills named `git-scrub`.

---

## A. Stopping it going in

### E1. A commit holding a forbidden value is refused before it exists

I run `git commit` in a repo with git-scrub on. If an added line or the message holds a
value from that repo's forbidden list, the commit is not made, and I'm told the file, line,
category and value.
*Acceptance: in a test repo with a values list of three invented names, one ERE pattern and
one allowlist entry: a commit adding each name (in a file, and in the message), a line
matching the pattern, and each built-in label (C1.4) is refused, exit 1, with the location
and category printed; the same commit with the allowlisted value is made; a clean commit is
made with no output beyond one log line. No commit object is created for a refused commit.*

- **C1.1 Two hooks, one check.** `pre-commit` checks the staged diff's added lines with
  their new line numbers; `commit-msg` checks the message, skipping `#` lines. Both call the
  same `git scrub` subcommands (`staged`, `message FILE`), which can also be run by hand.
- **C1.2 Value sources come from per-repo config.** A repo's config names any number of
  sources, each one of:
  - a file of literal values, one per line (`#` and blank lines skipped);
  - a file of extended regular expressions, matched case-insensitively (the push checker's
    format, read unchanged);
  - a JSON file and a jq expression giving strings (how the commit checker reads its
    build-inputs file and a Slack export's `users.json`, `channels.json`, `groups.json`,
    `mpims.json` and `dms.json`), marked as either whole values or people's names.

  The commit checker's filtering rules are kept: values under 4 characters, over 80, or
  holding a newline are dropped; a single dictionary word (from `/usr/share/dict`) is not
  flagged on its own; a URL or path is dropped unless named; people's names are flagged
  whole and by each part of 5 characters or more that isn't a dictionary word or on the
  common-names list; a source can be marked "always", so its values are flagged even when
  they are words.
- **C1.3 Literal values match exactly as the commit checker matches them.** A value matches
  case-insensitively where the characters either side are not ASCII letters or digits.
  Where a longer value fails that test at a position, shorter values at the same position
  are still tried. *Acceptance: the differential test (D3) gives the same "real value"
  findings as the commit checker over the planted cases `foo-bar`, `foo_bar`, `xfoo`,
  `client.io`, an email-shaped value, and a value that is a prefix of a longer one.*
- **C1.4 Built-in labels.** Every repo gets these, case-sensitive as the commit checker has
  them: redaction labels (up to 40 characters and the word removed in square brackets),
  session ordinals (an ordinal such as sixth before the word session), the letter R in
  round brackets,
  Claude session links and ids, UUIDs, `/tmp/claude-<uid>` paths, email addresses (from a
  first character that is a letter, digit, `_`, `%` or `+`, so the `-` of a shell default
  such as `${x:-address}` is not part of the match and an allowed address still passes), Slack
  ids, the Atlassian cloud domain. A repo's config can add labels, each case-sensitive or
  not, and turn built-ins off. The commit checker's repo-only labels (the owner's first
  name, matched case-sensitively so `/home/<user>` paths pass; a surname; a local export
  path) move to that repo's config. Three more labels are on only in a repo marked public
  (C4.4): a dated attribution (an opening bracket, a capitalised name or `the owner`, then a
  day, a month and a year),
  an answered-question log line (`Answered` at the start of a line, after an optional item
  number), and release history (`released as` or `released in` before a version).
  *Overturned 25 Nov 2026: a fourth, a quoted full sentence (`"[A-Z][^"]{10,}[.?!]"`). Over
  the two public repos' recent history it matched code strings, docstrings, installer
  messages and test fixtures almost every time, and found no quote that E3 missed. E3
  reading every project's typed prompts (C3.1) replaces it.*
- **C1.5 An allowlist per repo.** One value per line, case-insensitive; a listed value is
  never flagged by any stage-1 check.
- **C1.6 The locale is set by the script.** It sets `LC_ALL=C.UTF-8` itself, so a hook
  started from an IDE with no `LANG` matches accented names the same as a terminal does.
  *Acceptance: a value `José` is found in a line holding `JOSÉ` with `env -i` running the
  hook.*

### E2. A push is refused if anything it sends holds a forbidden value or the wrong identity

*Acceptance: the push checker's own two fail-first faults are refused: a commit on a
throwaway branch adding a line matching a pattern, and a commit there made with
`GIT_AUTHOR_EMAIL` set to an address not in the config. A push of clean commits by the configured identity
goes through. A branch deletion is not checked.*

- **C2.1 What a push sends.** `pre-push` checks, for each ref, each new commit's added
  lines, message, author and committer. The tip's tree is read only as C2.4 says: every
  line in it came in through some commit, which was checked at commit time, at an earlier
  push, or as a new commit here. New commits are `<tip> --not
  <remote sha>`, or `<tip> --not --remotes` for a new branch. A deleted ref is skipped.
  `git scrub push [<tip> <rev-list args>]` runs the same by hand. Figures (E5) are
  checked at commit only: at push, HEAD already holds the figures being pushed.
- **C2.4 A value already in the tree is refused at push.** A push is refused while the
  pushed tip's tree holds a line the config forbids, including a line committed before
  the value, pattern or label that forbids it was added. The private repo's push checker
  reads the tip's whole tree on every push (E11); this keeps that. A line in the tree can
  only become forbidden through a config change, so after one, each pushed tip's tree is
  checked once at stage 1 (values, patterns, labels; no wording, no sweep), and the
  config's hash is recorded in `.git/scrub/tree-config` when it is clean; while the hash
  is the same, the tree is not read again.
  *Acceptance: a value committed and pushed cleanly, then added to `values.txt`, makes the
  next push refused, naming its file and line, though the push sends no new commit
  holding it; a push sending no new commit is refused too; with the line removed the push
  goes through; the push after that reads no lines.*
- **C2.2 Identity is per-repo config.** A repo can require one author and committer
  (name and email), or a list of allowed ones, or nothing.
- **C2.3 GitHub visibility check.** `git scrub private` asks the GitHub API anonymously for
  the repo's slug and passes only on 404. It runs only when asked; no hook calls it.

### E3. My own wording doesn't get committed

Opt-in per repo, and on by default in a repo marked public (C4.4), where its config can
still turn it off. A line that repeats 6 words in a row from something I typed to Claude,
holds the whole of a clause I typed of 5 words or more, or closely paraphrases a sentence I
typed, is refused, whether it is in quotes or not.
*Acceptance: with wording on, a test prompt log and a test transcript directory: a line holding 6 consecutive
words from the middle of a longer typed clause is refused as "wording", and one holding 5
such words is not; a line holding a whole typed clause of 6
words, unquoted, is refused as "wording", and one of 4 words is not; a line sharing 4+
content words and 60%+ of its content words with a typed sentence is refused as "close to
wording"; the same 6 words or clause are not refused when, earlier than my typing them,
Claude wrote them in its reply, wrote them in a tool call's input (a file it wrote, a
command it ran), a tool printed them, or a subagent wrote them; text in a
prompt's `pastedContents` is never treated as mine; a clause I typed in another
project's session is refused in this repo; in a repo marked public with no wording
setting, the 6-word clause is refused.
Measured: over an invented set of 200 typed prompts and an invented docs tree of 2,000
lines that quotes none of them, the false hits of the 6-word runs and of the 5-word clause
rule (C3.5) are counted, logged and recorded in BACKLOG-DONE.md beside the pass, with the run
length and the floor kept or changed on that count.*

- **C3.1 Where my wording comes from.** `~/.claude/history.jsonl`: the `display` field of
  each entry, which holds what I typed in every project, with pasted text kept apart in
  `pastedContents` and never read; the `[Pasted text #N]` markers left in `display` are
  removed. Claude Code never cleans this file, and one pass over it
  takes well under a second. Wording typed in one project's session is often quoted in
  another repo's docs, so every project's prompts count, not just this repo's. Any other
  prompt files listed in config are read the same way. A prompt whose first non-space
  character is `!` is a shell command run from the prompt, not wording, and is skipped:
  usage lines and commands quoted in docs match such prompts.
- **C3.2 What rules wording out.** A run or clause from C3.1 is not mine when it
  appeared, before the prompt's timestamp, in any of: Claude's reply text; a tool call's
  input (a file Claude wrote or edited, a command it ran); a tool's output; a subagent's
  transcript. The transcripts are read only for a line that has already hit at C3.1, and
  only for that run or clause, in this order, stopping at the first that rules it out:
  1. the transcript of the session the prompt was typed in (its `sessionId`), with that
     session's subagent transcripts;
  2. for what step 1 leaves, every other transcript under `~/.claude/projects/`, for
     text copied in from another session: one search for all the runs and clauses left,
     their words with punctuation or escaped newlines between them, and for each
     paraphrase left the lines holding every one of its words; only the lines found are
     read. The search runs in the C locale, as eight greps over an eighth of the files
     each, each into a file of its own so no line is split.

  A run or clause is held when its words appear in a row in that text. A paraphrase is
  held when one clause there holds every content word the line shares with my sentence,
  so a sentence of Claude's I typed back with a word added is not mine. *Differs from the
  commit checker, which rules a sentence out only when Claude wrote the same content words
  exactly.* Malformed lines are skipped. A line with no hit at C3.1 reads no transcript. Text I paste back from a doc Claude wrote,
  from an error message or from a command's output is therefore not my wording. Claude
  Code deletes transcripts after `cleanupPeriodDays`, so Claude text I paste back after its
  transcript is gone can be reported as mine.
- **C3.3 Paraphrase rule.** As the commit checker's: clauses split at sentence punctuation,
  newlines, ` - ` and `, but `; content words exclude the stop list and words under 3
  characters, with a trailing `s` dropped on words over 4; words common across the repo's
  own tracked text don't count. C3.5 uses the same clause split.
- **C3.4 No wording cache.** Each run reads its inputs afresh. git-scrub keeps no copy of
  my wording on disk.
- **C3.6 Run length.** A per-repo setting, 6 words by default. Below 6, a run matches
  ordinary phrasing far more often than it matches a quote: over the two public repos'
  recent commits, runs of 6 caught every quoted line that runs of 5, 4 or 3 caught, and each
  shorter length added only false hits. *Changed from the commit checker's 8, which missed
  a quote broken across a line and a 6-word question; D3 lists it as an intended
  difference.*
- **C3.7 Text already committed is not new.** At commit, at push and in the write hook
  (E12), a run (C3.6) or whole clause (C3.5) that a line of HEAD's tracked text already
  holds is not reported: it was checked when it was committed, or by `git scrub history`
  when the repo was set up, so moving, copying or re-wrapping it is not new wording. A
  paraphrase (C3.3) is still reported. `history` and `tree` check the committed text
  itself and keep every hit. Over the two public repos' last 50 commits each, this took
  the wording findings from 9 to 5 (BACKLOG item 12). *New: the commit checker reports
  such a line again.*
- **C3.8 Allowed lines.** `allow-lines.txt`, in `all/` and in the repo's folder, lists
  whole lines the wording check (runs, clauses and paraphrases) skips, compared with
  leading and trailing space trimmed. It holds lines that quote text the owner also typed
  but did not write, such as an application's error message. Stage 1, the labels and the
  sweep still check those lines.
  *Acceptance: a line equal to an entry, with other indentation, passes at commit and in
  `tree`; a line differing by one word is still reported.*
- **C3.5 Whole-clause rule.** Each typed clause of 5 words or more, lowercased, with
  punctuation removed and spaces collapsed, except a clause that is not mine under C3.2.
  A line is refused when, normalised the same way, it holds one of them
  as a whole run of words. The floor of 5 is a per-repo setting. *New: the commit checker
  has no such rule, so D3 lists it as an intended difference.*

### E4. A model sweep catches what patterns can't

Lines that pass stage 1 go to `claude -p` with the repo's categories file, and a finding
blocks like a stage-1 one.
*Acceptance: a line planted for each category in a test categories file is reported by the
sweep (run against the real `claude`, logged); a clean diff gets `CLEAN`; a forbidden value
planted in a stage-1 list never appears in the text sent to the model, checked by capturing
the prompt.*

- **C4.1 The call.** `claude -p` with no tools, no session persistence, strict MCP config,
  no setting sources, model `sonnet`, from `$TMPDIR`, 10-minute timeout, batches of 400
  lines. It gets the categories and my anonymised wording list (C3), never a stage-1 value.
  The wording list is the typed clauses sharing 2 or more content words with the batch,
  most shared first, at most 100, with every value and label match replaced by the
  word removed in square brackets: every prompt ever typed would not fit in one call. It runs only when stage 1
  found nothing, on `staged`, `message` and `tree`, and at push on the new commits that are
  not on the passed list.
  The prompt also carries a fixed instruction, the same as the commit checker's: be strict
  about figures describing the owner's or the company's activity, internal tool or vendor
  names, and wording that reads like a quote or close paraphrase of the owner; in a repo
  marked public, also about any line that is narrative, history, attribution or commentary
  rather than a requirement, behaviour, usage or technical reason. It answers one
  `FINDING<TAB>location<TAB>category<TAB>description` line per finding, never quoting the
  line, or the single word `CLEAN`. The prompt goes to `claude` on stdin, never as an
  argument, which any process can read from `/proc`, and never in a file, which would leave
  the staged lines and my wording on disk.
- **C4.2 A batch that can't be checked blocks with exit 2.** Its line range is reported and
  the remaining batches still run. *Fixes the commit checker, which returns exit 1.* A
  finding the model writes with spaces where the tabs belong keeps its location and
  category: they hold no space, so they are the two words after `FINDING`.
- **C4.3 Skipping it.** `SWEEP_SKIP=1` skips stage 2 for one run and the log says so. A
  repo's config can turn the sweep off.
- **C4.4 Public-repo rules.** A repo's config can mark it public. That turns on E3 by
  default, C1.4's three public-repo labels at stage 1, the write hook (E12), the public part of C4.1's
  instruction, and a built-in set of categories for the sweep. The sweep is the backstop
  for what stage 1 can't tell apart from other text: a short quoted phrase of the owner's
  in lower case, and reported speech without quotes. The categories:
  - narrative and commentary: how or when something came about, release-by-release
    history, what happened in a run, stories told to justify a rule, opinions about the
    owner or the work, and dates whose only purpose is to say when something was decided;
  - attributions of any kind ("as asked", "I chose", "the owner chose", a name with a
    date), reported speech, question-by-question logs and their answers, and what was
    proposed, offered, rejected or refused and by whom;
  - a commit message that says what the commit did to the text instead of the behaviour
    it gives;
  - a placeholder that the text around it gives back: its length, its spelling, what kind
    of word it is or what else it is used as, or an ordinary word replaced so that the
    sentence decodes it.

  A repo's own categories file still adds to these. The rest of the public repo's
  categories apply to every public repo, and go in the shared `all/categories.md` (C8.8):
  any real person's name, a client company, product, store, project, channel, worktree or
  branch name, the company's internals (codebase surveys, internal tools and vendors named
  as what the company uses, the Atlassian domain, message counts per client channel), the
  owner's activity figures, the owner's own words and close paraphrases, and local data
  paths; with them, its list of what is allowed (totals already in a plan, the company's
  name, public tools and libraries, the repo's own slug, `/home/<user>` paths, the owner's
  published packages).
  *Acceptance: with the repo marked public, a planted dated attribution, an `Answered`
  line and a release-history line are each refused at stage 1, and a planted undated
  attribution, a planted run story, a planted placeholder whose sentence names what it
  hides, a short lower-case quoted phrase introduced as the owner's, and a line of reported
  speech without quotes are each reported by the sweep; with the repo not marked, none of
  the eight is refused.*

### E5. New activity figures are caught

Opt-in per repo. A number of 3+ digits, a comma-grouped number or a percentage, within 60
characters of an activity word (messages, commits, PRs, sessions and the rest of the commit
checker's list), not a year, and not already anywhere in the tracked text at HEAD, is
refused.
*Acceptance: "1,234 commits" is refused when HEAD doesn't hold `1,234`, and passes when it
does; "in 2025, 40 sessions" passes; "17% of messages" is refused.*

## B. Finding and removing what's already in

### E6. I can audit a whole repo

`git scrub tree [<commit>]` checks every line of every tracked file at a commit;
`git scrub history` checks every blob ever committed, every commit message, and every
author and committer.
*Acceptance: a value planted in a blob that was later deleted is found by `history` and not
by `tree`; a value only in an uncommitted working-copy change is found by neither.*

- **C6.0 Identities in history.** Each author and committer is checked against the values
  and, where the repo names any, its identities (C2.2), but not the labels, since every
  identity holds an email address.
- **C6.1 History reads blobs once.** Each blob is read once through `git cat-file --batch`,
  however many paths and commits hold it.
- **C6.2 `tree` reads the commit, not the working copy.** *Fixes the commit checker.*
- **C6.3 Paths with spaces and unusual characters are read whole**, using `-z` output.
  *Fixes the commit checker, which splits paths on whitespace.*
- **C6.4 HEAD's text is read once per run.** *Fixes the commit checker, which reads it
  twice.*
- **C6.5 The sweep over history is optional**, and sends each distinct line once.

### E7. I can scrub history

`git scrub rewrite` replaces forbidden values through the whole history, rewrites
identities, can drop paths, can delete or replace whole lines in every version of every
file, can delete whole lines from commit messages or replace a whole message, and drops
commits left empty, then proves the result is clean. It never pushes. It does everything
the public repo's history rewrites did: a text transform over every version of its plan,
appendix, README and `.gitignore`, subjects replaced from a map, doc commits cut to their
subject, identities rewritten, paths dropped and empty commits pruned (E11).
*Acceptance: in a test repo with values planted in three commits' blobs, one message and
one author, and an invented session trailer in two messages: after `rewrite` with a map
and a message-line pattern, `history` finds nothing; every replaced value reads as its
placeholder; no message holds the trailer line, and the rest of each message is
unchanged; the dropped path is in no commit; a `git bundle` of the old history exists at
`.git/scrub/rewrite-<date>.bundle` and restores it, and a push to a test remote does not
send it; a dirty working tree makes `rewrite` refuse before doing anything.*

- **C7.1 The method.** `git fast-export --all | gawk | git fast-import`, rewriting blob
  data, commit messages and identities in one pass. No Python, no Java.
- **C7.2 The replacement map.** One `value<TAB>placeholder` per line, kept with the repo's
  config. The placeholder is any text, readable ones included (`<user>`, `client_a`).
  `git scrub history --map` writes a starting map from the findings, with placeholders
  numbered by category (`[name-01]`, `[repo-03]`). Claude fills in the replacement text,
  runs `rewrite` on a scratch clone and checks the result (C7.8); the owner is asked only
  to put the finished config in place, run the real `rewrite`, and push.
- **C7.2a What else it rewrites.** Every author and committer becomes the repo's first
  `identity` setting, where it has one. Each path in `drop-paths.txt` (a trailing `/`
  drops a directory) is removed from every commit. Values are replaced where no ASCII
  letter or digit is either side, longest first; the stream is read as bytes, so only
  ASCII letters match regardless of case. A binary blob is passed through unchanged.
- **C7.3 Lines with no value to swap.** Wording, paraphrase, activity-figure and sweep
  findings, and the narrative labels (dated attribution, answered-question log, release
  history), have no placeholder; a label that matches a value, such as an email address,
  gets one in `map.tsv`. `git scrub history --map` writes each such line of a file once to
  `lines.tsv` in the repo's config, `text<TAB>replacement`, split at the last tab, the
  replacement empty. Claude fills in each replacement, or leaves it empty to delete the
  line, as part of C7.8. Commit-message
  lines are left to C7.5 and C7.6. `rewrite` replaces every line of every version of
  every file whose text equals a `lines.tsv` entry with its replacement, and deletes it when
  the replacement is empty. It refuses to call the history clean while a finding remains.
  *Acceptance: a narrative line in three versions of a file, and a quoted line in one, are
  gone from every version after `rewrite`; a line given a replacement reads as the
  replacement in every version; the rest of each file is unchanged.*
- **C7.8 Claude prepares the rewrite.** Claude writes `map.tsv`, `lines.tsv`, the message
  rules and the identity, then runs `rewrite` on a scratch clone with a copy of the config.
  It checks that `history` there reports nothing, that every changed script still parses,
  that the repo's tests pass, and that HEAD's tree differs only on the lines it chose. The
  owner gets the config and the diff of HEAD's tree, not a list of findings to decide.
- **C7.6 Whole messages replaced.** The repo's config can hold `messages.tsv`,
  `subject<TAB>new message`: `rewrite` replaces the whole message of every commit whose
  subject equals the first column. `\n` in the new message is a line break.
  *Acceptance: two commits' messages are replaced from the map, one with a body; every
  other message is unchanged.*
- **C7.7 Empty commits dropped.** A commit that `rewrite` leaves with no change from its
  parent is dropped, and its children are re-parented, as `git filter-branch
  --prune-empty` does. A merge commit is kept.
  A branch whose tip is dropped points at the tip's parent.
  *Acceptance: a commit whose only change was a dropped path is in no branch after
  `rewrite`; its child's tree is unchanged; a commit the value map leaves with no change is
  dropped; two branches whose tips were dropped point at their parent; a merge is kept.*
- **C7.4 Before and after.** It refuses on a dirty tree, writes a bundle backup first, and
  finishes by running `history`. The bundle goes in `.git/scrub/rewrite-<date>.bundle`,
  mode 0600: git never tracks or pushes a file there, and the old objects stay in
  `.git/objects` through the reflog anyway, so it holds nothing the clone doesn't already.
  Its last output lists what only I can do: force-push every rewritten ref, re-clone every
  other clone, ask the host (GitHub Support; Bitbucket support) to purge cached views and
  old commits reachable by SHA, and delete the bundle once the pushed refs are checked,
  since `git gc` never removes it. `git scrub disable` keeps the bundles.
- **C7.5 Message lines to delete.** A repo's config lists extended regular expressions
  for whole message lines, such as session trailers. `rewrite` deletes every matching line
  from every commit message, along with a blank line left trailing. The same patterns are
  forbidden in new commit messages (E1, E2).

## C. Using it everywhere

### E8. I can put it on any repo with one command

*Acceptance: `git scrub enable` in a repo that already has its own `pre-push` (in
`.git/hooks` or `core.hooksPath`) leaves that hook running as before, and git-scrub's
checks run too; `git scrub disable` puts the repo back as it was. With one repo's config
in place, each of these finds it with no command but `git scrub enable`, and with no
`enable` at all for a clone already enabled: a fresh full clone; the same clone after its
remote URL changes from SSH to HTTPS form, after the remote repo is renamed, and after it
moves to another host; a clone with no remote; a clone with two remotes; the checkout
folder moved or renamed; a shallow clone of depth 1 whose tip was made by an enabled
clone; a shallow clone of depth 1 whose tip was made in another repo copy and whose
remote URL is new to git-scrub; a repo after `git scrub rewrite`; a repo with no commits
that then gets its first one. With the remote unreachable, that last shallow clone's
checks refuse with exit 2 and the reason, and pass on the next run once it is reachable.
Uninstalling and reinstalling git-scrub loses no repo's config. A commit that passed at
commit time is not checked again at push while the repo's config is unchanged; a commit
made with `--no-verify` is checked at push; after a value is added to the config, every
commit the push sends is checked again.*

- **C8.1 Config lives outside every tree.** Nothing that holds a forbidden value is ever in
  a tracked file. Each repo's config is a folder at `~/.claude/skills/git-scrub/state/<id>/`,
  the claude-package-kit state path for a skill, which survives installs and upgrades.
  Its files, each optional: `settings` (`key=value` lines: `public`, `figures`,
  `labels_off`, `wording`, `run_length`, `clause_floor`, `prompt_logs`), `values.txt` (literal values, flagged even when they are words),
  `patterns.ere`, `sources.tsv` (`file<TAB>kind<TAB>jq expression`, kind `whole`, `people`
  or `always`, a relative file read from the folder), `allow.txt`, `allow-lines.txt`
  (C3.8), `labels.tsv`
  (`name<TAB>sensitive|insensitive<TAB>ERE`), `common.txt` (words never flagged on their
  own, added to the built-in list), `message-lines.ere`, `map.tsv` and `drop-paths.txt`
  (E7). The config folder is only read by a check; the log and the passed list (C8.6) are
  kept per clone in `.git/scrub/` (C8.9).
- **C8.3 A repo's id is its root commit hash.** The first of `git rev-list
  --max-parents=0 HEAD` in sorted order. It does not change with the remote URL, the
  repo's name, its host, the number of remotes, or the checkout's path. Each run looks the
  config up in this order, and the first match writes `scrub.id` into the clone's git
  config:
  1. `scrub.id` in the clone's git config;
  2. the root commit hash, in a full clone;
  3. in a shallow clone, the root commit hash read from a commits-only bare clone of its
     remote (`git clone --bare --filter=tree:0`) in a temporary directory, deleted after;
     the working clone stays shallow. This is the only time git-scrub fetches; it never
     writes to a remote.

  A repo with no commits gets a generated id at `enable`; its first commit moves
  the config folder to the root hash and updates `scrub.id`. `git scrub rewrite` moves the
  folder to the new root hash and updates `scrub.id`.
- **C8.4 No config found fails closed.** In an enabled repo where no step of C8.3 finds a
  config, or step 3 cannot reach the remote, every check refuses with exit 2 and names
  each step it tried and why it failed. It never passes with an empty list. The same goes
  for my wording: with E3 on, if `history.jsonl` or the transcript directory is missing,
  unreadable or empty, as when the encrypted directory holding them is locked, every check
  refuses with exit 2 and names the path.
- **C8.6 Checked at commit and at push.** `git scrub enable` installs `pre-commit`,
  `commit-msg`, `post-commit` and `pre-push`. Each clone keeps, in `.git/scrub/passed`, a
  list of commits that passed `pre-commit` and `commit-msg`, with the hash of the config they passed under:
  each hook leaves a mark under the repo's git directory when it passes, and
  `post-commit` records the new commit only when both marks are for its tree and the
  current config. At push
  (C2.1) a new commit's lines and message are skipped only when it is on that list under
  the config's current hash. Commits made with `--no-verify`, by a rebase
  or a merge, or in a clone without the hooks, are not on it and are checked.
- **C8.7 Enabled per repo, chained to the repo's own hooks.** `git scrub enable` changes
  only the repo it runs in, never the global git config. Where the repo already has a
  hook of the same name, in `.git/hooks` or in its own `core.hooksPath` (a tracked
  `.githooks`, husky, GSD's hooks), git-scrub's hook runs it as well, with the same
  arguments and stdin, and fails if either fails. Where the repo sets `core.hooksPath`,
  `enable` installs into that directory's place without changing the tracked hooks: it
  points `core.hooksPath` at git-scrub's own hook directory for that repo, which calls
  the tracked hooks. `git scrub disable` restores the repo's previous `core.hooksPath`
  and hooks exactly. When any of `enable`'s writes fails (a hook file, `scrub.id`,
  `core.hooksPath`), it exits 2 and names each one, and does not say it is enabled.
- **C8.5 Uninstalling keeps the config.** git-scrub's uninstall refuses to remove `state/`
  while it holds any repo's config, unless given `--keep-state` or a confirmation typed at
  the prompt (the word `delete`; `--yes` does not count, and with no terminal the answer
  is no). It is the manifest's `pre_uninstall`, so it runs before anything is removed.
- **C8.8 Lists every repo shares.** The folder `~/.claude/skills/git-scrub/state/all/`
  holds what every enabled repo keeps out, each file optional: `values.txt`,
  `patterns.ere`, `sources.tsv` (a relative file read from `all/`), `allow.txt`,
  `allow-lines.txt`, `labels.tsv`, `common.txt`, `categories.md` and `message-lines.ere`. Every check, and
  `rewrite`, reads each of these from `all/` and then from the repo's own folder, and uses
  both. `settings`, `map.tsv`, `lines.tsv`, `messages.tsv` and `drop-paths.txt` are read only
  from the repo's folder. A repo still needs a folder of its own (C8.4): `all/` alone is not a
  config. A change to a file in `all/` is a change to every repo's config (C8.6). The lists
  are git-scrub's own: no repo's config depends on a file inside another repo, so deleting
  a repo, or the checker git-scrub replaced in it (E11), leaves every other repo checked as
  before.
  *Acceptance: in two repos with folders of their own, a value only in `all/values.txt`, a
  match only in `all/patterns.ere`, and a value only in a file `all/sources.tsv` names, are
  each refused at commit; the same value in one repo's `allow.txt` passes there and is
  still refused in the other; a repo with no folder of its own still exits 2; `rewrite`
  deletes a message line only `all/message-lines.ere` matches; a commit
  that passed is checked again at push after a value is added to `all/values.txt`.*
- **C8.9 Hooks that run sandboxed.** git-scrub's hooks and checks work where a hook runs
  sandboxed: inside Claude Code's sandbox on this machine, where the repo's `.git` can be
  written and `claude` may not reach the API, and under the WorkSpace's git-hook sandbox,
  where nothing in the repo can be written and there is no network (C8.10). The WorkSpace
  sets `core.hooksPath` to its wrappers through `GIT_CONFIG_*`, ahead of the repo's own
  config, and each wrapper runs the repo's own hook; `git scrub enable` and the end-of-reply
  check read the repo's own hooks folder with any `core.hooksPath` set only in the
  environment (`GIT_CONFIG_*` or `GIT_CONFIG_PARAMETERS`) left out, so git-scrub's hooks are
  never chained to the wrappers, which would call them back. The log and the passed list
  are kept in the repo's `.git/scrub/`; the config folder is only read. From a commit hook,
  a model sweep whose `claude` cannot run (no network to the API) is left to `git scrub
  sweep` or the push: the other checks still run and refuse as before, the commit is made
  with a line saying the sweep did not run, and it is not marked as passed.
  *Acceptance: with the config folder read-only, a clean commit is made, logged and listed
  as passed in `.git/scrub/`, and a commit adding a value is refused; with `claude`
  failing, a clean commit is made, says the sweep did not run, and is not on the passed
  list, a commit adding a value is refused, the push refuses while `claude` fails and
  passes once it answers; with `core.hooksPath` set only in the environment, `enable`
  writes its hooks in the repo's own `.git/hooks`, no hook names the environment's folder,
  and the end-of-reply check still runs.*
- **C8.10 The model sweep outside git's hooks.** `git scrub sweep [TIP ARGS]` runs stage 1
  and the model sweep over every commit in the range (by default `HEAD --not --remotes`,
  what a push would send) that is not on the passed list under the config's current hash,
  and when all of them are clean records each as passed; a finding records none and exits
  1. The end-of-reply check (C12.1) runs it in every enabled repo when such a commit
  exists, and shows Claude any finding. A hook that cannot write the repo's git folder
  writes nothing there and calls no `claude`: the commit hook runs stage 1 and the wording
  checks and refuses as before, and the push hook refuses each pushed commit not on the
  passed list with "run git scrub sweep, then push again". The WorkSpace's git-hook sandbox
  gives git hooks no network and no write to the repo by design (aws-workspace C19.1), and
  Claude Code's own hooks run outside it, so the sweep runs there.
  *Acceptance: with the repo's `.git` read-only while a hook runs, a clean staged change
  passes the pre-commit hook with no `claude` call, nothing written and `git scrub sweep`
  named, and a value is refused; the pre-push hook refuses an unswept commit with no
  `claude` call and names `git scrub sweep`; `git scrub sweep` with a finding exits 1 and
  records nothing, and with none records the commit, and a second run with nothing new
  calls no `claude`; the pre-push hook then passes; the end-of-reply check sweeps and
  records a commit no hook swept, and reports one it refuses. On aws-workspace's test box
  (`test/workspace-rig.sh`), through the real git-hook sandbox: a clean commit is made, a
  value is refused, the push is refused until `git scrub sweep` has run, then passes.*
- **C8.2 The skill.** Covers enabling and disabling, adding values, patterns, labels and
  allowlist entries, reading a block, running an audit, and the rewrite with its outward
  steps. It never runs a force-push or contacts a host's support.

### E9. A block tells me what and where

*Acceptance: every finding prints location, category and the matched value (stage 1) or
the model's description (stage 2); more than 200 findings print the first 200 and the
count; every run, clean or not, appends to the repo's log and writes
`/tmp/git-scrub-<subcommand>.log`, both mode 0600; neither log holds a matched value, my
wording or the model's description, only each finding's location and category and the
run's counts, since the logs sit outside the encrypted directory that holds my session
text. The value and description go to the terminal only.*

### E10. It's fast enough to leave on

*Acceptance, with a 3 MB prompt log (about 11,000 prompts) and a 1 GB transcript
directory, timed with the transcripts in the page cache: stage 1 on a 200-line staged diff with no wording hit, reading every input
afresh, finishes in under 3 seconds; the same diff with hits, including C3.2's one lookup
pass for all of them, in under 5. The write hook (E12) runs once per reply, as the same
check on the lines the reply changed, so these budgets are its own. The paraphrase rule
(C3.3) is timed on its own and recorded. `git scrub tree` has no budget.*

The 3-second budget for a diff with no hit is set by what every run reads afresh (C3.4,
C6.4): the prompt log and HEAD's text alone take about 1.3 s in a repo of 30,000 lines.

Measured for these figures: building 6-word runs and whole clauses from that prompt log
and checking 200 lines against them took 0.65 s, nearly all of it reading the log, so a
1-line change costs about the same as 200 lines.

Measured since, with an 11,470-line prompt log and 997 MB of transcripts in 510 files, on
a 200-line staged diff in a public repo whose HEAD holds about 30,000 text lines, the model
sweep skipped:
- no wording hit: 2.7 s. `wording.awk` takes 1.4 s of it in the C locale (1.9 s in
  `C.UTF-8`, with the same output; in a UTF-8 locale, 1.2 to 1.4 s indexing the prompts and 0.5 to
  0.6 s counting HEAD's words), so it grows with the repo; reading the prompt log 0.6 s; stage 1 0.4 s;
  `git grep` of HEAD's text 0.25 s. Stage 1 stays in `C.UTF-8`: in the C locale it no
  longer matches an accented value in another case (C1.6);
- one 6-word typed run quoted: 3.7 s; a 13-word typed sentence quoted: 4.2 s, both
  before `wording.awk` moved to the C locale. A true hit
  is never ruled out by its own session, so it always pays C3.2's step 2.

C3.2's step 2 search, one case-insensitive regex per run joined into one `grep -E`: in a UTF-8
locale (`en_GB.UTF-8`, and git-scrub's own `C.UTF-8` alike) it took 1.7 s for 1 pattern, 30 s for 5 and 292 s for 15; in the C
locale 0.5 s, 2.1 s and 3.3 s, and 3.6 s for 60, with the same matches. Reading only the
matching lines, from eight greps in parallel, took 0.8 s per prompt for runs of typed
prompts and 0.2 s per run of Claude's text, against 4.4 s and 1.3 s for reading every file
that held a match. Searching newest file first, oldest first or in random order, stopping
once every run is held, saved nothing over the parallel search: a true hit reads every
file in any order.

`tree` over a 2,000-file repo of 308,892 text lines (the tracked files of three public
repos, copied until there were 2,000), the model sweep skipped: 185 s with wording off
and 1,022 s with it on. Of stage 1's time, nearly all is the label check:
over those lines, stage 1 took 1.5 s with no labels, 3.2 s with one, 82.8 s with two and
250.9 s with the 12 built-in ones, because one `match()` call takes each label's regex as
a string in turn and gawk compiles a dynamic regex again whenever the string at a call
site changes. With each label as a regex literal of its own, it took 15.4 s and gave the
same 672 findings. Built that way (`labelfn.awk`), over the same repo rebuilt at 265,067
text lines: `tree` 15.2 s with wording off, against 168.6 s before, and 705 s with it on. With wording on, step 2 parsing its matched transcript lines once
took that to 481 s; escaping transcript strings with jq's `@tsv` rather than `gsub`, whose
time grows much faster than the string in jq 1.6, and `lookup.awk` building clauses only
for a paraphrase key, to 287 s, all with the same 877 findings. Rebuilt again at 308,572
text lines (669 findings), it took 265 s; trying a clause only where a typed clause's
first 5 words begin took `wording.awk` from 85 s to 22.5 s and `tree` to 216 s. One search
for every paraphrase key's longest word, against one per key: 175 s. One lookup pass for
the prompts with no paraphrase key: 135 s, all with the same 669 findings.

`tree` has no budget because nothing waits on it but a user who runs it by hand: no hook,
neither the write hook nor a push, calls it, and a push reads only its new commits (C2.1).
On a copy of claude-skills (284 files, 35,156 text lines), with wording on, a push takes 1 s
when every new commit passed its hooks, where `tree` there takes 93 s.

The write hook, with a 3.1 MB prompt log (12,230 prompts) and 1.1 GB of transcripts, on a
200-line change in a scratch repo: 2,291 to 2,525 ms over ten runs reading every prompt;
670 to 756 ms reading only the prompts that could give a candidate (BACKLOG item 25). The
commit check over claude-skills' last 30 commits' added lines: median 2,882 ms before,
1,360 ms after, with the same output for every commit.

`test/measure-e10.sh` measures against this machine's own prompt log and transcripts, on a
clone of claude-skills (31,598 text lines at HEAD), wording on, the model sweep skipped.
With a 3.1 MB prompt log (12,316 prompts) and 1.1 GB of transcripts, at a load average of 4
to 6 from other work on the machine: 200 lines of `skill/bin/git-scrub` staged as a new
file, no finding, 1,431 to 1,627 ms; the same with one 6-word run of a typed prompt
quoted, 1,907 to 2,385 ms (15,235 ms on the first run, with the transcripts not yet in the
page cache); the write hook on those 200 lines, 1,459 to 1,750 ms over ten calls, over its
1 s budget; the commit check over the last 30 commits, median 1,176 ms, 47 to 3,101 ms.
Of one 1.4 s check of those 200 lines: `wording.awk` counting HEAD's words 321 ms, the
prompt filter 276 ms, reading HEAD's text 265 ms, splitting the prompt log's display
fields 192 ms, reading the kept prompts with jq 104 ms. 200 lines of invented prose
sharing no word with a prompt took 419 to 444 ms, and the write hook on them 459 to 485 ms.

Met, 3 Dec 2026, with the write hook run once per reply (E12) and the budgets timed with
the transcripts in the page cache. Measured at a load average of 1 with the transcripts in
the cache: 200 lines of code, no finding, 1,404 to 1,431 ms; one quoted run, 1,900 to
1,928 ms; the write hook on 200 lines, 1,382 to 1,497 ms. With the transcripts' pages
dropped from the cache first, the first check with a hit took 8,229 ms: C3.2's step 2 reads
every transcript, 1.2 GB, from disk. A cold read happens on the first step-2 search after a
boot, or after memory pressure evicts the transcripts. Replaying the `Write`, `Edit` and
`MultiEdit` lines of claude-skills' 27 sessions from 20 Oct to 3 Dec 2026, one check per
reply: 140 of 1,172 replies wrote lines, 23 of those reached step 2, and a check took a
median 838 ms, at most 10,746 ms. Lines written by Bash are not in the transcripts and are
not counted. At most 23 cold reads at about 6 s more each: about 2.3 minutes over 44 days.

### E11. Both existing checkers are replaced with nothing lost

*Acceptance: D3 passes; the public repo's `.git/hooks/sanitise/` and its two hook files are
replaced by git-scrub with its values, categories and allowlist moved to config; the private
repo's push checker becomes a wrapper calling `git scrub push` and `git scrub private` that
keeps its own log lines, check labels and `FAULT=` runs, and its fail-first runs still fail
the named checks; the private repo's own scrub requirement still shows complete in its
status script, from a counted run of the wrapper and its two fail-first runs; the names
that repo keeps on purpose are in its allowlist, and `git scrub history` over it finds
nothing; the commit checker's `.git/sanitise-cache.json`, which holds typed sentences, and
`.git/sanitise.log` are deleted from the public repo's clone; the commit checker's
categories that apply to every public repo are in `all/categories.md` and its
never-values (the company's name, its short form and the owner's first name) in
`all/allow.txt`; its first-name, surname and export-path labels are in `all/labels.tsv`;
both repos' lists live in git-scrub's shared folder, and no config reads a file inside
either repo; the public repo's history rewrites are matched by `rewrite` (E7, C7.3, C7.6,
C7.7), and the private repo's whole-tree push check by C2.4; both repos' hooks run under
the WorkSpace's git-hook sandbox (C8.9).*

### E12. Claude is told, before it hands back, that it wrote my words or a diary line into a public repo

In a repo where git-scrub is enabled and marked public, whatever tools Claude used to
change the working tree in a reply — `Write`, `Edit`, or a Bash command — the lines the
reply added or changed are checked once, when Claude finishes the reply, and Claude is
shown each finding so it rewrites the line before handing back, while it still has the
context. One check per reply, not one per tool call: over 30 sessions, 141 replies held a
file edit against 352 edits. A bad line can be copied by a later write in the same reply
before the check sees it; the check then reports both. The commit and push hooks still
run, so nothing depends on this one.
*Acceptance: in a test repo marked public, with a test prompt log and transcript directory: a `Write`
holding a 6-word typed clause, an `Edit` adding a dated attribution, and a Bash heredoc
appending a release-history line each produce a finding shown to Claude, naming the file,
line and rule; a clean write produces nothing; a `Write` holding 6 words Claude wrote
earlier in the same test session, which the test prompt then repeated, produces nothing; in a repo not marked public, or not enabled, or after `git scrub disable`,
the hook does nothing and exits 0 within 50 ms; a stage-1 check on a 200-line change
finishes within E10's 3-second budget.*

- **C12.1 The hook.** A `Stop` hook, which Claude Code runs when Claude finishes a reply,
  registered by git-scrub's own `manifest.sh`. It returns at once outside an enabled public
  repo: one with `scrub.id` set, `public=1` in its config, and git-scrub's `pre-commit` hook
  installed, so `disable` turns it off. Inside one, it diffs the working tree against what it saw at the end of the
  session's previous reply (the index and HEAD at the end of its first), and passes only the
  new and changed lines on, whoever changed them. A line is
  matched by its path and text, so one that only moved is not new. Untracked text files
  count in full. A `SessionEnd` hook removes the session's saved diff; `install.sh`
  registers both through `settings_merge`.
- **C12.2 The check.** `git scrub text` reads lines with their file and line number on
  stdin and runs stage 1 only: E3's runs, clauses and paraphrase with C3.2's lookup on a
  hit, the same as at commit, C1.4's labels including
  the three public-repo ones, and the repo's values and patterns. No model sweep, which
  takes too long for the end of every reply and still runs at commit.
- **C12.3 The finding.** Shown to Claude through the hook's output, a block decision that
  stops the reply from ending, as a message that names the file, line and rule, never the
  matched value or my wording, and says to rewrite the line without it. A line is reported
  once: when Claude next finishes, only lines changed since are checked, so an unfixed line
  does not stop the reply again. It does not undo the write; the commit hook still refuses the line if
  it stays.
- **C12.4 Its state.** The last-seen diff per session is kept under the repo's git
  directory, mode 0600, and removed when the session ends.

---

## Pure component requirements

- **P1 Tools.** bash, git, gawk, jq, coreutils, and GNU grep for ERE files only. No Python,
  ripgrep or ugrep. The tests run with `/usr/bin/grep` named explicitly, since Claude
  Code's Bash tool replaces `grep` with ugrep.
- **P2 Packaging.** Built with claude-package-kit, installed from its release tarball,
  `git-scrub` on `PATH` so `git scrub` works.
- **P3 Invented values only.** Every value, name, path and transcript in this package's
  tests and docs is invented. git-scrub is on in claude-skills itself from its first
  working version.
- **P4 Exit codes.** 0 clean, 1 findings, 2 a check could not run.

---

## Definition of done

**Draft, not yet approved.** The package is done when every item below holds.

- **D1 Where a pass counts.** Every acceptance criterion passes from `test/run-tests.sh` on
  this machine, with `HOME` redirected to a temp directory, except E4's sweep checks, which
  call the real `claude` and say so in their label.
- **D2 Seen failing first.** Each criterion's test has been seen to fail against a fault
  put in on purpose (a planted value, a broken matcher, a `FAULT=<name>` switch), and the
  check named for that fault is the one that fails. Each criterion's entry in
  `BACKLOG-DONE.md` names the code and the tests, and lists each fault with the checks that
  fail against it, in the present tense and without dates.
- **D3 Differential test against the commit checker.** Run on this machine only, reading the
  Python checker from its local path (it holds real values and is never copied into this
  repo). The run's log records the SHA-1 of the checker's script and categories file, so a
  later change to either shows the comparison is stale. The public repo is marked public
  in git-scrub's config for this run, as its labels and sweep instruction are public-repo
  rules here (C4.4). Both run over the planted-case set and over the public repo's full history and
  HEAD tree; findings match line for line, except the four listed fixes (C4.2, C6.2, C6.3,
  C6.4) and the new wording rules (C3.5's whole clauses, C3.6's 6-word runs, C3.1's reading
  of every project's prompts, C3.2's exclusion of tool input and output), each shown by a planted case where the
  outputs differ as intended. Over the public repo's history and tree, the new rules'
  extra findings and the ones they no longer report are listed apart from the comparison.
  The history rewrite is compared too: a copy of the public repo's history from before its
  rewrites, rewritten by `rewrite` with a map, `lines.tsv` and `messages.tsv` taken from
  what those rewrites changed, gives the same files and messages at every tip as the
  rewritten history, apart from listed differences.
- **D4 A failed check fails the run.** Every test subcommand ends with its pass and fail
  counts and exits 1 on any FAIL.
- **D5 Every run logs.** Every script and test subcommand writes
  `/tmp/<script>-<subcommand>.log` itself.
- **D6 Clean by its own check.** `git scrub history` over claude-skills finds nothing, and
  git-scrub is on there.
- **D7 In use.** Installed from a release tarball into
  `<tools-dir>/git-scrub`, on in both repos of E11 with the old
  checkers gone, with a row in `INVENTORY.md`.
- **D8 Documented.** README, SKILL.md and the claude-skills README row describe what
  shipped; every BACKLOG item is done or moved to a later version with a reason.
- **D9 Lint.** `shellcheck` passes on every script.
