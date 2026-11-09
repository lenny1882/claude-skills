# claude-skills — backlog

Packages not yet created, and recurring faults that may become hooks in
`claude-hooks` instead. Once a package exists under `packages/`, its items
move to that package's own `BACKLOG.md`; once a hook is taken up in
`claude-hooks`, its item moves to that repo's backlog.

---

## 1. `/owl` — redo the last answer end to end

Built as `packages/owl`.

**What.** A skill that redoes the last answer after Claude skipped most of its
steps. It lists every step in order. For each step it gives where it runs
(Claude's Bash, `!` in Claude Code, or the user's own terminal), the exact
command, any temporary credential it needs and how to obtain it, what to
capture and the expected output. Claude then
runs every step it can itself and ends on the single remaining command for the
user, as one line.

**Why.** A skill you type loads every time, unlike a memory note, which
loads only once its project's `MEMORY.md` index lists it.

## 2. `/again` — re-present the last question set or list in full

Built as `packages/again`.

**What.** A skill that gives the last set of questions or list again, complete:
every item with its context, the current behaviour and the options. No bare
references are left unexplained — F-numbers, `1b`-style answers, `D-NN`
decision ids, requirement ids.

**Why.** It gives a question set or list again in full when asked.
A `Stop` hook that blocks bare
references is being built in `claude-hooks`' `claude-guard-hooks`; `/again`
repairs a reply that has already gone out.

## 3. The `mate` skill — redo the last answer that missed the point — **OPEN**

**What.** One skill, reached three ways: `/mate`, `/bruv`, `/dude`, or a
message that is only one of those words. A bare word needs a
`UserPromptSubmit` hook that expands it into the skill. The skill checks the
last answer against the session's context and the question it answered, names
which of four faults it has, and redoes the answer to fix that fault:

1. **Off on a tangent.** The answer left the session's mode or subject: it
   built or changed things during planning or discussion, worked in another
   repo or package, or raised items the user had parked or dropped. The redo
   goes back to the question. If the tangent ran commands or wrote files, it
   first lists what changed, and undoes nothing unless told to.
2. **Overkill.** The question took a yes/no or a single fact, and the answer
   gave a page. The redo gives the yes/no or the fact, plus at most one line
   on why.
3. **Technical instead of an answer.** The answer explains the mechanism when
   the question asks about the outcome, such as whether something is safe or
   whether behaviour changed. The redo answers the
   outcome in plain words, for a reader with some technical background.
4. **Several things in one.** The answer bundled separate questions or
   decisions, so the user would have to reply to all of them in one message.
   The redo takes them one per reply and waits for the answer before the next.
   A run of commands meant to be pasted as one is not split.

This takes in item 5's splitting. Whether item 5 goes altogether, or stays
for its "more detail per item" part, is still to decide.

**Why.** One word fixes any of the four faults in a single redo. The
faults in detail:

- *Tangent:* the reply does work outside the session's task.
- *Overkill:* the reply is long, or a table, where the question takes a
  short, direct answer.
- *Technical:* the reply is at the wrong technical level, and plain wording
  takes several asks.
- *Several in one:* the reply holds several questions or decisions, to be
  answered in one message.
- *Counter-example:* a sequence of steps split up when it belongs together.
  Splitting applies to questions and decisions, not to a sequence
  of steps.

**What each fault looks like in a reply.**

- *Tangent:* usually a long report of work nobody asked for, often with
  tables.
- *Overkill:* often a typical length, with many code spans. The fault is
  length relative to the question, not length alone. A reply can open
  with the right
  "Yes." or "No." and then keep going. A length cap does not catch it; the
  skill has to read the question.
- *Technical:* the answer is about how
  the thing works (policy paths, TTLs, git's meaning of "revert") when the
  question is about the result.
- *Several in one:* long, with many list items, each holding a list of
  decisions to answer in
  one reply.

## 4. Compare what has been given, often side by side — **OPEN**

**What.** A skill that takes things already given in the conversation — two
drafts, options, files, versions, outputs — and compares them. Usually it sets
them side by side as defined in `~/.claude/CLAUDE.md` "Side-by-side means
columns": parallel hard-wrapped columns in a code fence, corresponding lines
level, both sides verbatim. It then names each difference. The command name is
still to choose (`/compare`, `/side-by-side`).

**Why.** The writing rule says what side-by-side looks like when asked for, but
there is no short way to ask for a comparison of things already on screen.

## 5. Go through a list one item at a time, with more detail — **OPEN**

**What.** A skill that takes several questions or items already asked and
deals with each on its own, adding the context the list left out: what it is,
what happens today, what each option changes. The command name is still to
choose (`/one-by-one`, `/individually`, `/separately`). Also still to decide:
all items in one reply, or one item per reply, waiting for the user's answer
before the next.

**Why.** Taken separately, each question or point in a list gets the detail
it needs; taken together, each gets too little.

## 6. Recurring faults to consider for hooks — **OPEN**

**What.** Faults outside `mate`'s scope, listed as
candidates for hooks that stop them before the reply goes out. Most already
have a rule in `~/.claude/CLAUDE.md`, but a rule alone does not stop them.

- **An answer with steps left out.** For example,
  a command given without how to get the key it needs. `/owl` repairs it
  after the fact. A hook would have to spot a command for the user with no
  "where it runs" or no key step.
- **Parked or dropped items raised again.** For example,
  a dropped option offered again, or an item marked as waiting flagged
  again. A hook could check replies against a per-project list of parked and
  dropped items.
- **Destructive or state-changing actions nobody asked for**: removing,
  amending, reverting, or starting a session hours after the request. A
  `PreToolUse` hook on `git commit --amend`, `rm`, and edits to planning docs
  could ask first.
- **Not watching a run the user starts**, when asked to say when it
  finishes, for a script that logs where Claude can read it. A
  `Stop` hook could block a reply that hands over a logging command without
  arming a monitor.
- **Giving up on a sandbox write error when the machine notes say how to get
  round it**. A `PostToolUse` hook on a failed
  Bash call naming a write path could point at
  `~/.claude/reference/this-machine.md`.
- **A stop for approval when the step can be done.**
- **A remaining-work list that differs each time it is given.**
  The full-sweep rule exists. A hook could require the reply to name what was
  swept.
- **A script handed over that does not log where Claude can read it.**
  A `PreToolUse` hook on writing a script for the user could check
  for a log path.

**Why.** A rule in `~/.claude/CLAUDE.md` alone does not prevent these; a
hook can stop them before the reply goes out.
