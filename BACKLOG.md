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
