# claude-skills — backlog

Packages not yet created. Once a package exists under `packages/`, its items
move to that package's own `BACKLOG.md`.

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

## 3. A skill to say the last answer again, shorter and in plain English — **OPEN**

**What.** A skill that rewrites the last answer shorter and in plain English:
the same facts and decisions, with the jargon replaced by what it means. It
runs on its slash command, and also on a message that is
just the command's name. A plain-word trigger needs more than a typed
skill, such as a `UserPromptSubmit` hook that expands the bare word into the
skill. Open: which of the two names to use, or both.

**Why.** A long or jargon-heavy answer can be redone leaner with one word,
with no need to say how to change it.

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
