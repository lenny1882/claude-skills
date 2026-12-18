---
name: mate
description: Redo the previous answer because it asked or bundled several things at once — say so in one line, then give only the first question or decision, in full, and wait for the answer before the next. Use only when the user types /mate, or a message that is only "mate".
disable-model-invocation: true
---

# mate — that was several things at once

The user typed `mate` because the previous answer bundled separate questions
or decisions, so answering it would mean answering all of them in one message.
Take them one at a time. The word is the instruction to redo it — do not ask
whether to.

## 1. Find what was bundled

It is the previous answer, read together with the user's message before it
and what the session is doing: planning, discussing, executing a phase,
reviewing. List to yourself every separate question or decision the answer
asked the user to settle, in the order they depend on each other — one whose
answer changes another goes first.

## 2. Name it in one line

The first line says what was bundled, in plain words, e.g. "That asked four
things at once; here is the first." No apology, no account of why it happened.

## 3. Give only the first one

Head it with where it sits: "1 of 4 — <what it is>". For that item:

<!-- item-format: kept word for word in again, one-by-one and mate; each package's tests fail if the copies differ -->
- **What it is** — in full sentences: what it concerns, and which file,
  package, phase or system it is about. Every id or reference written out.
- **Now** — what happens today, checked rather than remembered: read the file,
  run the status command.
- **Options** — each option with what it changes and what it rules out later.
  Mark the recommended one and give the reason in one line. A point that is
  information, not a choice, gets what it means for the user instead.
<!-- /item-format -->

Then stop, and say in one line how many are still to come. Do not give the
next one, or a preview of it, in the same reply.

## 4. Move on when the user answers

The user's reply answers the current item. Act on it only as far as it tells
you to, then give the next item in the next reply. If the answer makes a later
item moot or changes its options, say so when that item comes up.

## The part that is easy to get wrong

- **Splitting a sequence of steps.** This is about questions and decisions the
  user has to answer. A run of commands meant to be pasted as one, or a set of
  steps to run in order, stays together, as one command.
- **Two items in one reply.** "And while we're here…" is the bundle `mate`
  was typed to break up. One item, then stop.
- **Explaining the fault at length.** One line names it; the rest of the reply
  is the first item.
