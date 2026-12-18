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
references ships in `claude-hooks`' `claude-guard-hooks` as
`check-bare-references.sh`; `/again` repairs a reply that has already gone
out.

## 3. The `mate` skill — redo the last answer that missed the point

Built as `packages/mate`.
The bare-word hook ships in the same package as `hooks/mate-bare-word.sh`.

**What.** Three skills, one per kind of miss: `/mate` for several things at
once (fault 4), `/bruv` for a tangent (fault 1), `/dude` for an answer that
was not plain (faults 2 and 3). Each is also reached by a message that is only
its word, through a `UserPromptSubmit` hook that expands the word into that
skill. They started as one skill reached three ways, checking for all four
faults; that was too much to weigh at once, and the redo often fixed the wrong
fault. Each skill now checks the last answer against the session's context
and the question it answered for its own fault only, and redoes it. `/mate`
keeps the per-item format word for word with `/again` and `/one-by-one`; each
package's tests fail if the copies differ. The four faults:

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

This covers item 5's splitting when the bundling is a fault; `/one-by-one`
(item 5) is for lists where it is not.

**Why.** One word fixes a fault in a single redo, and the word says which
fault, so the redo cannot pick the wrong one. The faults in detail:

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

## 4. Compare what has been given, often side by side

Built as `packages/compare`,
with `/side-by-side` as an alias.

**What.** A skill that takes things already given in the conversation — two
drafts, options, files, versions, outputs — and compares them. Usually it sets
them side by side as defined in `~/.claude/CLAUDE.md` "Side-by-side means
columns": parallel hard-wrapped columns in a code fence, corresponding lines
level, both sides verbatim. It then names each difference. Built as
`/compare`, with `/side-by-side` as an alias.

**Why.** The writing rule says what side-by-side looks like when asked for, but
there is no short way to ask for a comparison of things already on screen.

## 5. Go through a list one item at a time, with more detail

Built as `packages/one-by-one`, for lists whose bundling is not a fault
(`mate` splits those that are).
It takes one item per reply, waiting for the answer before the next.
`/individually`, `/separately` and `/obo` are aliases.

**What.** A skill that takes several questions or items already asked and
deals with each on its own, adding the context the list left out: what it is,
what happens today, what each option changes. Built as `/one-by-one`, with
`/individually` and `/separately` as aliases, one item per reply.

**Why.** Taken separately, each question or point in a list gets the detail
it needs; taken together, each gets too little.

## 6. A skill that keeps a project's backlog, todo, completed, decisions and answers docs

**What.** A skill that maintains a set of tracking docs in any project, as
the conversation goes:

1. **Adding an item.** The skill adds it to the backlog or todo doc, creating the doc
   if it does not exist. Numbers each new item one higher than the highest
   number already used in that doc, counting items that have moved out. Each
   item gets requirements, acceptance criteria and a definition of done.
2. **Keeping items current.** A test case raised in general
   conversation goes into the acceptance criteria of the item it
   belongs to; a test that has run updates that item's status.
3. **Moving finished items.** An item that meets its definition of done
   moves out of the backlog or todo doc into a completed doc, keeping its
   number, with the date and what closed it.
4. **A decisions and assumptions log.** Records each decision and each
   assumption, with its date, what it covers and the item it belongs to.
5. **An answers log.** Records each question the user answered, with the
   answer, so it is not asked again.

**Why.** Hand-written backlogs each have their own
layout, and their status lines go stale when a package is released.
Finished items stay in the backlog with a DONE mark, and none of the items
has acceptance criteria or a definition of done. Decisions, such as the
branch handling in `flutter-hot-reload-mac` item 14, are buried in the item
text, with no log of them anywhere.

**Open question: where it lives.** Either a package here (a skill plus
any hooks, as `mate` ships its hook) or a repo of its own made with
`claude-package-kit`. A package here fits best: every other skill is
here, and the release workflow already handles one package per tag. Making
it a repo of its own would only pay off if it grew past a skill, for example
a CLI that other tools call.

**To settle before building.**
- File names and where they go: the repo root, or beside each package as
  this repo's `BACKLOG.md` files are.
- Whether it migrates existing backlogs, such as this file's DONE items,
  into the new layout.
- What starts an update from chat (the user asks, or a hook spots a test
  result or a decision), since a write nobody asked for breaks the rule
  against starting work unasked in `~/.claude/CLAUDE.md`.
- How it sits beside GSD's `add-todo`, `add-backlog` and `note` in
  repositories with `.planning/`, where every change goes through GSD.
