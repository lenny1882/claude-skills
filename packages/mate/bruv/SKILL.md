---
name: bruv
description: Redo the previous answer because it went off on a tangent — left the session's mode or subject, did work nobody asked for, or raised parked items — list anything it changed, undo nothing, and answer the actual question inside the session's mode. Use only when the user types /bruv, or a message that is only "bruv".
disable-model-invocation: true
---

# bruv — that's not what we're doing

The user typed `bruv` because the previous answer went off on a tangent: it
left what the session is doing, or what the question was about. Go back and
answer the question. The word is the instruction to redo it — do not ask
whether to.

## 1. Find the question and the mode

The question is the user's last message before the word, read together with
what the session is doing: planning, discussing, executing a phase, in the
middle of a test, reviewing. That mode is part of the question. "What's left"
asked during planning means what is left to plan, not to build.

If the user's last message held an instruction as well as a question, both
count.

## 2. Name the tangent in one line

What the answer went off into, against what was asked, e.g. "That went off
into build work; the question was what is left to plan." No apology, no
account of why it happened. A tangent is any of:

- building or changing things during planning or discussion;
- working in another repo or package than the one in hand;
- reaching for a different workflow mid-execution;
- raising items the user had parked or dropped.

## 3. List what the tangent changed

If it ran commands, wrote files, committed or changed any other state, list
each change — file, command, commit — before anything else. Undo nothing
unless told to. If it changed nothing, skip this.

## 4. Answer the question

Answer what was asked, inside the session's mode. Do not carry on the
tangent's work, and do not offer to.

## The part that is easy to get wrong

- **Finishing the tangent first.** Completing the work "since it's half done"
  before answering is the tangent again.
- **Undoing its changes unasked.** Listing them is the job; reverting them is
  the user's call, and an unasked revert is a second tangent.
- **Answering a neighbouring question.** Check the answer against the words of
  the question and the mode, not against what would be useful next.
