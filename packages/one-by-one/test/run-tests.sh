#!/usr/bin/env bash
# Tests for one-by-one.
#
# Redirects HOME and CLAUDE_DIR into a temp directory, so the real config is
# never touched. The installer tests come free, from installer-tests.sh, which
# claude-package-kit keeps up to date. This file is the package's own: add the
# behaviour tests below — they are the point.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home"; mkdir -p "$HOME"
export CLAUDE_DIR="$TMP/claude"; mkdir -p "$CLAUDE_DIR"
export KIT_SKIP_MACHINE_HOOKS=1   # pre_install and post_install change the real machine, not $HOME

pass=0; fail=0
ok(){ printf '  ok    %s\n' "$1"; pass=$((pass+1)); }
no(){ printf '  FAIL  %s\n    %s\n' "$1" "$2"; fail=$((fail+1)); }

. "$REPO/test/installer-tests.sh"

echo "behaviour"
# The skill is instructions, so its behaviour is what SKILL.md tells Claude to
# do. These check the frontmatter Claude Code reads and that each instruction
# the skill needs is still there — a rewrite that drops one passes
# every installer test.
S="$REPO/skill/SKILL.md"
fm=$(awk 'NR==1 && $0=="---" {on=1; next} on && $0=="---" {exit} on' "$S")
# Line breaks and runs of spaces folded to one space, so a phrase the text
# happens to wrap across two lines still counts as present.
flat(){ tr '\n' ' ' | tr -s ' '; }
body=$(flat < "$S")
has(){ case "$body" in *"$(printf '%s' "$2" | flat)"*) ok "$1" ;; *) no "$1" "SKILL.md has no: $2" ;; esac; }

[ "$(printf '%s\n' "$fm" | sed -n 's/^name: //p')" = "one-by-one" ] \
  && ok "frontmatter name matches the directory, so /one-by-one resolves" \
  || no "frontmatter name matches the directory" "got: $(printf '%s\n' "$fm" | grep '^name:')"
printf '%s\n' "$fm" | grep -q '^description: .\{40,\}' \
  && ok "frontmatter has a real description" || no "frontmatter has a real description" "missing or short"
printf '%s\n' "$fm" | grep -qx 'disable-model-invocation: true' \
  && ok "typed-only: Claude never loads it uninvited" || no "typed-only" "no disable-model-invocation: true"
grep -qE '<(What|The|One) ' "$S" \
  && no "no template placeholders left" "$(grep -nE '<(What|The|One) ' "$S" | head -1)" \
  || ok "no template placeholders left"
for field in "What it is" Now Options; do has "each item gives $field" "**$field**"; done
has "one item per reply" "Give only the current item"
has "stops after the item" "Do not give the next item, or a preview of it, in the same reply"
has "says where the item sits" '"2 of 5'
has "keeps the original numbering" "Keep the original numbering"
has "checks the current state" "checked rather than remembered"
has "marks the recommended option" "Mark the recommended one"
has "handles skip, next and back" '"skip", "next" or "back"'
has "closing list of every answer" "one closing list"
has "never splits a run of commands" "A run of commands meant to be pasted together"
for n in individually separately obo; do
  f="$REPO/aliases/$n/SKILL.md"
  grep -qx "name: $n" "$f" && grep -qx 'disable-model-invocation: true' "$f" \
    && grep -q 'skills/one-by-one/SKILL.md' "$f" && ok "/$n points at one-by-one" || no "/$n points at one-by-one" "$f"
done

# The per-item format is kept word for word in again, one-by-one and mate, so
# that each package still installs on its own. A change to one copy fails
# every package's tests until the other two match it.
item_format(){ awk '/^<!-- item-format/ {on=1} on {print} /^<!-- \/item-format -->/ {exit}' "$1"; }
mine=$(item_format "$S")
[ -n "$mine" ] && ok "has the shared item format block" || no "has the shared item format block" "no <!-- item-format --> block in $S"
for other in again one-by-one mate; do
  o="$REPO/../$other/skill/SKILL.md"
  [ -f "$o" ] || continue   # outside the monorepo
  [ "$(cd "$(dirname "$o")" && pwd -P)" = "$(cd "$(dirname "$S")" && pwd -P)" ] && continue
  [ "$(item_format "$o")" = "$mine" ] && ok "item format matches $other's" \
    || no "item format matches $other's" "$(diff <(printf '%s\n' "$mine") <(item_format "$o") | head -4 | tr '\n' ' ')"
done

# A message that is only one of the skill's words runs it, through the
# UserPromptSubmit hook; anything else passes through untouched.
HOOK="$REPO/hooks/one-by-one-bare-word.sh"
SK="$TMP/hooktest"; mkdir -p "$SK/skills"; ln -s "$REPO/skill" "$SK/skills/one-by-one"
ctx(){ jq -n --arg p "$1" '{prompt:$p}' | CLAUDE_DIR="$SK" "$HOOK" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null; }
for p in 'one-by-one' 'One-by-one!' '  ONE-BY-ONE?  ' 'individually' 'Individually!' '  INDIVIDUALLY?  ' 'separately' 'Separately!' '  SEPARATELY?  ' 'obo' 'OBO!' $'one-by-one\n'; do
  case "$(ctx "$p")" in *"One item per reply"*) ok "bare word $(printf '%q' "$p") runs the skill" ;;
    *) no "bare word $(printf '%q' "$p") runs the skill" "no skill text in the context" ;; esac
done
case "$(ctx separately)" in *'only "separately", which runs the one-by-one skill'*) ok "context names the word typed" ;;
  *) no "context names the word typed" "$(ctx separately | head -1)" ;; esac
case "$(ctx one-by-one)" in *"disable-model-invocation"*) no "frontmatter left out of context" "frontmatter present" ;;
  *) ok "frontmatter left out of context" ;; esac
for p in 'one by one' 'separately, please' '/one-by-one' 'do them separately' 'obo F3' 'oboe' ""; do
  out=$(jq -n --arg p "$p" '{prompt:$p}' | CLAUDE_DIR="$SK" "$HOOK"); rc=$?
  if [ "$rc" = 0 ] && [ -z "$out" ]; then ok "passes through $(printf '%q' "$p")"
  else no "passes through $(printf '%q' "$p")" "rc=$rc out=${out:0:80}"; fi
done
out=$(printf 'not json' | CLAUDE_DIR="$SK" "$HOOK"); rc=$?
if [ "$rc" = 0 ] && [ -z "$out" ]; then ok "bad input fails open"; else no "bad input fails open" "rc=$rc"; fi
out=$(printf '{"prompt":"one-by-one"}' | CLAUDE_DIR="$TMP/nowhere" "$HOOK"); rc=$?
if [ "$rc" = 0 ] && [ -z "$out" ]; then ok "missing skill fails open"; else no "missing skill fails open" "rc=$rc"; fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
