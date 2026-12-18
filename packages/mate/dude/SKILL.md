---
name: dude
description: Redo the previous answer because it did not just answer — a page where a yes/no or a single fact would do, or the mechanism when the question asked about the outcome — and give the plain answer, with at most one line on why. Use only when the user types /dude, or a message that is only "dude".
disable-model-invocation: true
---

# dude — just answer the question

The user typed `dude` because the previous answer had roughly the right
content in the wrong form: too much of it, or the workings instead of the
result. Give the plain answer. The word is the instruction to redo it — do
not ask whether to.

## 1. Find the question

The user's last message before the word, read together with what the session
is doing. Work out what kind of answer it takes: a yes or no, a single fact,
or an outcome — whether something is protected, whether behaviour changed,
what a change does.

## 2. Name which it was, in one line

- **Overkill.** The question took a yes/no or a single fact, and the answer
  gave a page, a table, or the right "Yes." followed by paragraphs. Length is
  judged against the question: 150 words is overkill for "yes or no?".
- **Technical.** The question asked about an outcome, and the answer explained
  the mechanism — policy paths, TTLs, what git means by "revert".

Both can apply; name the main one. E.g. "That explained the mechanism; you
asked whether it's covered." No apology, no account of why it happened.

## 3. Give the plain answer

- **Overkill:** the yes/no or the fact, plus at most one line on why.
- **Technical:** the outcome in plain words, for a reader with some technical
  background who wants the result, not the workings. "Yes, except the admin
  export, which still sends the token in the URL." If something is not
  covered, say what it is.

Nothing else: no table, no list, no follow-on points, no offer of more.

## The part that is easy to get wrong

- **Repeating the fault in the redo.** A redo that explains at length why the
  first answer was too long is too long again. A plain answer that slides back
  into how it works is technical again.
- **Dropping the exception.** Plain does not mean rounder. If the true answer
  is "yes, except X", X stays in.
