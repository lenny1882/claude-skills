#!/usr/bin/env bash
# Tests for mate.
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
HOOK="$REPO/hooks/mate-bare-word.sh"
SK="$TMP/hooktest"; mkdir -p "$SK/skills"
ln -s "$REPO/skill" "$SK/skills/mate"; ln -s "$REPO/bruv" "$SK/skills/bruv"; ln -s "$REPO/dude" "$SK/skills/dude"
run_hook(){ printf '%s' "$1" | CLAUDE_DIR="$SK" "$HOOK"; }
ctx(){ run_hook "$(jq -n --arg p "$1" '{prompt:$p}')" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null; }

# Each word runs its own skill, and only that one: a line found in one
# skill's body and in neither of the others'.
# shellcheck disable=SC2034  # read indirectly, as ${!m}
mark_mate="Give only the first one"; mark_bruv="List what the tangent changed"; mark_dude="Give the plain answer"
for p in "mate" "  Mate!  " $'mate\n' "bruv" "bruv..." "Bruv" "dude" "DUDE?"; do
  w=$(printf '%s' "$p" | tr -d '[:space:][:punct:]' | tr '[:upper:]' '[:lower:]')
  c=$(ctx "$p"); good=1
  for n in mate bruv dude; do
    m="mark_$n"
    case "$c" in *"${!m}"*) [ "$n" = "$w" ] || good=0 ;; *) [ "$n" = "$w" ] && good=0 ;; esac
  done
  [ "$good" = 1 ] && ok "bare word $(printf '%q' "$p") runs the $w skill alone" \
    || no "bare word $(printf '%q' "$p") runs the $w skill alone" "got: ${c:0:80}"
done
c=$(ctx "Bruv"); case "$c" in *'only "bruv", which runs the bruv skill'*) ok "context names the word typed" ;;
  *) no "context names the word typed" "got: ${c:0:80}" ;; esac
case "$(ctx mate)" in *"disable-model-invocation"*) no "frontmatter left out of context" "frontmatter present" ;;
  *) ok "frontmatter left out of context" ;; esac

for p in "mate, why is that?" "thanks mate" "what does /mate do" "matey" "/mate" "dudes" ""; do
  out=$(run_hook "$(jq -n --arg p "$p" '{prompt:$p}')"); rc=$?
  [ "$rc" = 0 ] && [ -z "$out" ] && ok "passes through $(printf '%q' "$p")" \
    || no "passes through $(printf '%q' "$p")" "rc=$rc out=${out:0:80}"
done

out=$(printf 'not json' | CLAUDE_DIR="$SK" "$HOOK"); rc=$?
[ "$rc" = 0 ] && [ -z "$out" ] && ok "bad input fails open" || no "bad input fails open" "rc=$rc"
out=$(printf '{"prompt":"mate"}' | CLAUDE_DIR="$TMP/nowhere" "$HOOK"); rc=$?
[ "$rc" = 0 ] && [ -z "$out" ] && ok "missing skill fails open" || no "missing skill fails open" "rc=$rc"

# Each skill is typed-only, named after its directory, and holds the
# instructions that make it that skill — a rewrite that drops one passes every
# installer test.
flat(){ tr '\n' ' ' | tr -s ' '; }
has(){ case "$(flat < "$1")" in *"$(printf '%s' "$3" | flat)"*) ok "$2" ;; *) no "$2" "$1 has no: $3" ;; esac; }
for d in skill:mate bruv:bruv dude:dude; do
  f="$REPO/${d%%:*}/SKILL.md"; n="${d#*:}"
  grep -qx "name: $n" "$f" && grep -qx 'disable-model-invocation: true' "$f" \
    && ok "/$n is typed-only and named after its directory" || no "/$n is typed-only" "$f"
  has "$f" "/$n names the fault in one line, with no apology" "No apology"
done
has "$REPO/skill/SKILL.md" "mate gives only the first item" "Give only the first one"
has "$REPO/skill/SKILL.md" "mate stops after it" "Do not give the next one, or a preview of it, in the same reply"
has "$REPO/skill/SKILL.md" "mate never splits a run of commands" "A run of commands meant to be pasted as one"
has "$REPO/bruv/SKILL.md" "bruv reads the session's mode" "That mode is part of the question"
has "$REPO/bruv/SKILL.md" "bruv lists what the tangent changed" "list each change"
has "$REPO/bruv/SKILL.md" "bruv undoes nothing unasked" "Undo nothing unless told to"
has "$REPO/dude/SKILL.md" "dude covers overkill" "**Overkill.**"
has "$REPO/dude/SKILL.md" "dude covers a technical answer" "**Technical.**"
has "$REPO/dude/SKILL.md" "dude keeps to one line on why" "plus at most one line on why"
for n in mate bruv dude; do
  for other in mate bruv dude; do
    [ "$n" = "$other" ] && continue
    m="mark_$other"; d=skill; [ "$n" = mate ] || d=$n
    grep -qF "${!m}" "$REPO/$d/SKILL.md" && no "/$n holds none of /$other's redo" "found: ${!m}" \
      || ok "/$n holds none of /$other's redo"
  done
done

S="$REPO/skill/SKILL.md"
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

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
