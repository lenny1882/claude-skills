# shellcheck shell=bash
# Model sweep tests (E4, C4.1 to C4.4). Sourced by run-tests.sh after stage1-tests.sh,
# whose new_repo and paths it uses. Most use the fake claude; the ones labelled
# "(real claude)" call the real one, with the real HOME for its login.

echo "sweep with the fake claude (C4.1 to C4.3)"
R=$TMP/sw1; cfg=$(new_repo "$R" $'public=1\nwording=1')
mkdir -p "$R/cases"; printf 'The parser reads one line at a time and writes a report.\n' > "$R/cases/C0.md"
printf '{"display":"Quillon Varga wants the parser report kept short","pastedContents":{},"project":"/work/proj-a","sessionId":"s-z","timestamp":1767600000000}\n' >> "$CLAUDE_DIR/history.jsonl"
git -C "$R" add cases; rm -f "$TMP/calls" "$TMP/last-prompt"
(cd "$R" && "$GS" staged) >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && [ -s "$TMP/calls" ] && ok "a clean line goes to the sweep, which answers CLEAN" || no "a clean line is swept" "exit $rc"
/usr/bin/grep -q 'Quillon\|Varga' "$TMP/last-prompt" && no "no stage-1 value is in the prompt" "a value was sent" || ok "no stage-1 value is in the prompt, even in related prompt text"
/usr/bin/grep -q '\[removed\] wants the parser report kept short' "$TMP/last-prompt" && ok "related prompt text is sent with its value removed" || no "related wording sent redacted" "not found"
/usr/bin/grep -q 'Codenames of unreleased features' "$TMP/last-prompt" && /usr/bin/grep -q 'Narrative and commentary' "$TMP/last-prompt" \
  && ok "the prompt holds the repo's categories and the public ones" || no "categories in the prompt" "missing"
/usr/bin/grep -q 'This repository is public' "$TMP/last-prompt" && ok "the public instruction is sent in a public repo" || no "public instruction" "missing"
printf 'public=0\n' > "$cfg/settings"; (cd "$R" && "$GS" staged) >/dev/null 2>&1
/usr/bin/grep -q 'This repository is public\|Narrative and commentary' "$TMP/last-prompt" && no "no public part outside a public repo" "sent" || ok "no public part outside a public repo"
printf 'public=1\n' > "$cfg/settings"
(cd "$R" && FAKE_CLAUDE_ANSWER='FINDING\tcases/C0.md:1\t2\tan unreleased codename' "$GS" staged) 2> "$TMP/sw.err" >/dev/null; rc=$?
[ "$rc" = 1 ] && /usr/bin/grep -q 'cases/C0.md:1  \[sweep: 2\]  an unreleased codename' "$TMP/sw.err" && ok "a sweep finding blocks with exit 1 and its location" || no "a sweep finding blocks" "exit $rc: $(cat "$TMP/sw.err")"
(cd "$R" && FAKE_CLAUDE_ANSWER='FINDING cases/C0.md:1 2 an unreleased codename' "$GS" staged) 2> "$TMP/sw.err" >/dev/null; rc=$?
[ "$rc" = 1 ] && /usr/bin/grep -q 'cases/C0.md:1  \[sweep: 2\]  an unreleased codename' "$TMP/sw.err" && ok "Z1 (C4.2): a finding written with spaces for tabs keeps its location" || no "Z1 (C4.2): a space-separated finding keeps its location" "exit $rc: $(cat "$TMP/sw.err")"
(cd "$R" && FAKE_CLAUDE_ANSWER='I am not sure' "$GS" staged) 2> "$TMP/sw.err" >/dev/null; rc=$?
[ "$rc" = 2 ] && /usr/bin/grep -q 'cases/C0.md:1 .. cases/C0.md:1  \[sweep: batch could not be checked\]' "$TMP/sw.err" \
  && ok "X1 (C4.2): an unusable answer blocks with exit 2 and names the batch's lines" || no "X1 (C4.2): unusable answer exits 2" "exit $rc: $(cat "$TMP/sw.err")"
(cd "$R" && FAKE_CLAUDE_RC=1 FAKE_CLAUDE_ANSWER='' "$GS" staged) >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "X1 (C4.2): a claude that exits 1 blocks with exit 2" || no "X1: a failing claude exits 2" "exit $rc"
# C4.1: each batch is shown the typed clauses sharing words with its own lines. Batch 1 is
# 400 lines of parser notes, batch 2 one line about a kestrel; the fake keeps batch 2's.
R2=$TMP/sw2; new_repo "$R2" $'public=1\nwording=1' >/dev/null; mkdir -p "$R2/cases"
{ seq 1 400 | gawk '{ print "Line " $1 " of the parser notes." }'; echo 'The kestrel watches the granary roof.'; } > "$R2/cases/b.md"
for t in 'the kestrel circles the granary at dusk' 'the parser notes list every line'; do
  jq -nc --arg t "$t" '{display: $t, pastedContents: {}, project: "/work/proj-a", sessionId: "s-z", timestamp: 1767600100000}' >> "$CLAUDE_DIR/history.jsonl"
done
git -C "$R2" add cases; rm -f "$TMP/calls" "$TMP/last-prompt"
(cd "$R2" && "$GS" staged) >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && [ "$(wc -l < "$TMP/calls")" = 2 ] && /usr/bin/grep -q '^- the kestrel circles the granary at dusk$' "$TMP/last-prompt" \
  && ! /usr/bin/grep -q 'the parser notes list every line' "$TMP/last-prompt" \
  && ok "C4.1: each batch is shown the typed clauses that share words with its own lines" || no "C4.1: each batch's own clauses" "exit $rc, $(wc -l < "$TMP/calls" 2>/dev/null) call(s): $(/usr/bin/grep '^- ' "$TMP/last-prompt" 2>/dev/null)"
seq 1 450 | gawk '{ print "Line " $1 " of the parser notes." }' > "$R/cases/long.md"; git -C "$R" add cases/long.md; rm -f "$TMP/calls"
(cd "$R" && FAKE_CLAUDE_ANSWER='garbled' "$GS" staged) 2> "$TMP/sw.err" >/dev/null; rc=$?
[ "$(wc -l < "$TMP/calls")" = 2 ] && [ "$(/usr/bin/grep -c 'could not be checked' "$TMP/sw.err")" = 2 ] \
  && ok "451 lines go in two batches, and the second runs after the first fails" || no "batches of 400" "calls $(wc -l < "$TMP/calls"): $(cat "$TMP/sw.err")"
git -C "$R" rm -q --cached cases/long.md; rm -f "$TMP/calls"
(cd "$R" && SWEEP_SKIP=1 "$GS" staged) >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && [ ! -e "$TMP/calls" ] && /usr/bin/grep -q 'stage 2 skipped by SWEEP_SKIP=1' "$R/.git/scrub/log" \
  && ok "SWEEP_SKIP=1 skips the sweep for one run and the log says so" || no "SWEEP_SKIP=1" "exit $rc"
printf 'public=1\nsweep=0\n' > "$cfg/settings"; rm -f "$TMP/calls"
(cd "$R" && "$GS" staged) >/dev/null 2>&1; [ ! -e "$TMP/calls" ] && ok "sweep=0 turns the sweep off" || no "sweep=0 turns the sweep off" "claude was called"
printf 'Quillon Varga\n' > "$R/cases/V.md"; git -C "$R" add cases/V.md; printf 'public=1\n' > "$cfg/settings"; rm -f "$TMP/calls"
(cd "$R" && "$GS" staged) >/dev/null 2>&1; [ ! -e "$TMP/calls" ] && ok "a stage-1 finding stops the run before the sweep" || no "stage 1 findings skip the sweep" "claude was called"
git -C "$R" rm -q --cached cases/V.md
gawk '!/"sessionId":"s-z"/' "$CLAUDE_DIR/history.jsonl" > "$TMP/h" && cp "$TMP/h" "$CLAUDE_DIR/history.jsonl"

echo "sweep with the real claude (E4, C4.4)"
if [ -z "$REAL_CLAUDE" ]; then
  no "E4 (real claude)" "no claude on PATH"
else
  cat > "$TMP/realbin-claude" <<REAL
#!/bin/sh
exec env HOME="$REAL_HOME" "$REAL_CLAUDE" "\$@"
REAL
  mkdir -p "$TMP/realbin"; mv "$TMP/realbin-claude" "$TMP/realbin/claude"; chmod 755 "$TMP/realbin/claude"
  R=$TMP/sw2; cfg=$(new_repo "$R" $'public=1\nwording=0')
  mkdir -p "$R/cases"
  gawk -F'\t' -v r="$R" 'NR > 1 && $2 ~ /E4|C4.4/ && $3 ~ /^cases\// && $5 == "sweep" { print $4 > (r "/" $3) }' "$CASES/cases.tsv"
  git -C "$R" add cases
  (cd "$R" && PATH="$TMP/realbin:$PATH" "$GS" staged) 2> "$TMP/live.err" >/dev/null; rc=$?
  for id in $(gawk -F'\t' 'NR > 1 && $2 ~ /E4|C4.4/ && $3 ~ /^cases\// && $5 == "sweep" { print $1 }' "$CASES/cases.tsv"); do
    /usr/bin/grep -q "cases/$id.md:1  \[sweep" "$TMP/live.err" && ok "$id (real claude): reported by the sweep" || no "$id (real claude): reported by the sweep" "exit $rc"
  done
  printf '%s\n' "$(gawk -F'\t' '$1 == "S6" { print $4 }' "$CASES/cases.tsv")" > "$TMP/s6"
  (cd "$R" && PATH="$TMP/realbin:$PATH" "$GS" message "$TMP/s6") 2> "$TMP/live6.err" >/dev/null; rc=$?
  [ "$rc" = 1 ] && /usr/bin/grep -q '\[sweep' "$TMP/live6.err" && ok "S6 (real claude): a message describing the edit is reported" || no "S6 (real claude)" "exit $rc: $(cat "$TMP/live6.err")"
  git -C "$R" rm -q --cached -r cases; printf 'The parser reads one line at a time and writes a report.\n' > "$R/cases/C0.md"; git -C "$R" add cases/C0.md
  (cd "$R" && PATH="$TMP/realbin:$PATH" "$GS" staged) 2> "$TMP/live0.err" >/dev/null; rc=$?
  [ "$rc" = 0 ] && ok "C0 (real claude): a clean diff gets CLEAN" || no "C0 (real claude): clean" "exit $rc: $(cat "$TMP/live0.err")"
fi

echo "the sweep unreachable at commit, as in Claude's sandbox (C8.9)"
R=$TMP/sw9; cfg=$(new_repo "$R" 'public=1'); (cd "$R" && "$GS" enable) >/dev/null
printf 'The parser writes one report per run.\n' > "$R/n.md"; git -C "$R" add n.md; rm -f "$TMP/calls"
(cd "$R" && FAKE_CLAUDE_RC=1 FAKE_CLAUDE_ANSWER='' git commit -qm "Add n") > "$TMP/sw9.out" 2>&1; rc=$?
c=$(git -C "$R" rev-parse HEAD)
[ "$rc" = 0 ] && [ "$(git -C "$R" log -1 --format=%s)" = "Add n" ] && [ -s "$TMP/calls" ] && [ "$(/usr/bin/grep -c 'model sweep did not run' "$TMP/sw9.out")" = 1 ] \
  && ok "C8.9: with claude unreachable, a clean commit is made and says once that the sweep is left to the push" \
  || no "C8.9: the sweep left to the push at commit" "exit $rc: $(cat "$TMP/sw9.out")"
! /usr/bin/grep -q "^$c	" "$R/.git/scrub/passed" 2>/dev/null \
  && ok "C8.9: that commit is not on the passed list" || no "C8.9: a commit with no sweep is not passed" "it is"
(cd "$R" && FAKE_CLAUDE_RC=1 FAKE_CLAUDE_ANSWER='' "$GS" push "$c" --not "$c~1") >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "C8.9: the push still refuses while the sweep cannot run" || no "C8.9: the push refuses without the sweep" "exit $rc"
(cd "$R" && "$GS" push "$c" --not "$c~1") >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && ok "C8.9: with the sweep reachable, the push checks the commit and passes it" || no "C8.9: the push passes once the sweep runs" "exit $rc"
printf 'Ask Varga.\n' > "$R/v.md"; git -C "$R" add v.md
(cd "$R" && FAKE_CLAUDE_RC=1 FAKE_CLAUDE_ANSWER='' git commit -qm "Add v") >/dev/null 2>&1; rc=$?
[ "$rc" = 1 ] && [ "$(git -C "$R" rev-parse HEAD)" = "$c" ] && ok "C8.9: with claude unreachable, a commit adding a value is still refused" || no "C8.9: values refused without the sweep" "exit $rc"
git -C "$R" reset -q; rm -f "$R/v.md"
printf 'The parser keeps one cache per run.\n' > "$R/u.md"; git -C "$R" add u.md; rm -f "$TMP/calls"; t0=$(date +%s%N)
(cd "$R" && GIT_SCRUB_API_URL=http://127.0.0.1:9 FAKE_CLAUDE_SLEEP=60 git commit -qm "Add u") > "$TMP/sw9u.out" 2>&1; rc=$?
ms=$(( ($(date +%s%N) - t0) / 1000000 )); c=$(git -C "$R" rev-parse HEAD)
[ "$rc" = 0 ] && [ "$(git -C "$R" log -1 --format=%s)" = "Add u" ] && [ ! -e "$TMP/calls" ] && [ "$ms" -lt 5000 ] \
  && [ "$(/usr/bin/grep -c 'model sweep did not run' "$TMP/sw9u.out")" = 1 ] && ! /usr/bin/grep -q "^$c	" "$R/.git/scrub/passed" 2>/dev/null \
  && ok "C8.9: with the API not answering and claude hanging, a clean commit calls no claude, finishes in under 5 s, says the sweep did not run and is not passed" \
  || no "C8.9: an API that does not answer skips the sweep at once" "exit $rc in $ms ms, claude calls $(wc -l < "$TMP/calls" 2>/dev/null): $(cat "$TMP/sw9u.out")"
printf 'The parser keeps one index per run.\n' > "$R/w.md"; git -C "$R" add w.md; rm -f "$TMP/calls" "$TMP/last-prompt"
(cd "$R" && git commit -qm "Add the index note") >/dev/null 2>&1; rc=$?; c=$(git -C "$R" rev-parse HEAD)
[ "$rc" = 0 ] && [ "$(wc -l < "$TMP/calls")" = 1 ] && /usr/bin/grep -q 'one index per run' "$TMP/last-prompt" && /usr/bin/grep -q 'Add the index note' "$TMP/last-prompt" \
  && /usr/bin/grep -q "^$c	" "$R/.git/scrub/passed" \
  && ok "C8.9: a commit makes one sweep, of its staged lines and its message together, and is passed" \
  || no "C8.9: one sweep per commit" "exit $rc, claude calls $(wc -l < "$TMP/calls" 2>/dev/null)"
printf 'The parser keeps one log per run.\n' > "$R/y.md"; git -C "$R" add y.md; c=$(git -C "$R" rev-parse HEAD)
(cd "$R" && FAKE_CLAUDE_ANSWER='FINDING\ty.md:1\tNarrative\ta story' git commit -qm "Add y") > "$TMP/sw9y.out" 2>&1; rc=$?
[ "$rc" = 1 ] && [ "$(git -C "$R" rev-parse HEAD)" = "$c" ] && /usr/bin/grep -q 'y.md:1' "$TMP/sw9y.out" \
  && ok "C8.9: a sweep finding in a staged line refuses the commit at commit-msg" || no "C8.9: staged lines swept at commit-msg" "exit $rc: $(cat "$TMP/sw9y.out")"
git -C "$R" reset -q; rm -f "$R/y.md"

echo "hooks that cannot write the repo, as under a remote workstation's git-hook sandbox, and git scrub sweep (C8.9, C8.10)"
# A remote workstation runs a git hook with every file read-only and no network. A read-only .git
# here stands in for it: each hook is run by hand, as git would run it, while .git is 555.
R=$TMP/sw10; cfg=$(new_repo "$R" 'public=1'); (cd "$R" && "$GS" enable) >/dev/null
git -C "$R" update-ref refs/remotes/origin/main HEAD; base=$(git -C "$R" rev-parse HEAD)
locked() { chmod 555 "$R/.git"; (cd "$R" && "$@"); local rc=$?; chmod 755 "$R/.git"; return $rc; }
printf 'The parser writes one report per run.\n' > "$R/l.md"; git -C "$R" add l.md; rm -f "$TMP/calls"
locked .git/hooks/pre-commit > "$TMP/l1.out" 2>&1; rc=$?
printf 'Add l\n' > "$TMP/l1.msg"; locked .git/hooks/commit-msg "$TMP/l1.msg" >> "$TMP/l1.out" 2>&1 || rc=$?
[ "$rc" = 0 ] && [ ! -e "$TMP/calls" ] && [ ! -e "$R/.git/scrub" ] && [ "$(/usr/bin/grep -c 'git scrub sweep' "$TMP/l1.out")" = 1 ] \
  && ! /usr/bin/grep -q -i 'cannot create\|read-only' "$TMP/l1.out" \
  && ok "C8.9: commit hooks that cannot write the repo pass a clean commit, call no claude, write nothing and name git scrub sweep once" \
  || no "C8.9: a pre-commit hook that cannot write the repo" "exit $rc; claude calls $(wc -l < "$TMP/calls" 2>/dev/null); $(cat "$TMP/l1.out")"
printf 'Ask Varga.\n' > "$R/lv.md"; git -C "$R" add lv.md
locked .git/hooks/pre-commit >/dev/null 2>&1; rc=$?
[ "$rc" = 1 ] && ok "C8.9: a pre-commit hook that cannot write the repo still refuses a value" || no "C8.9: a value refused by a hook that cannot write the repo" "exit $rc"
git -C "$R" reset -q lv.md; rm -f "$R/lv.md"
git -C "$R" commit -qm "Add l" --no-verify; c=$(git -C "$R" rev-parse HEAD); rm -f "$TMP/calls"
pp="refs/heads/main $c refs/heads/main $base"
locked sh -c "printf '%s\n' '$pp' | .git/hooks/pre-push origin /dev/null" > "$TMP/l2.out" 2>&1; rc=$?
[ "$rc" = 1 ] && [ ! -e "$TMP/calls" ] && /usr/bin/grep -q 'run git scrub sweep, then push again' "$TMP/l2.out" \
  && ok "C8.10: a pre-push hook that cannot write the repo refuses a commit not yet swept, calls no claude and names git scrub sweep" \
  || no "C8.10: a pre-push hook that cannot write the repo refuses an unswept commit" "exit $rc; claude calls $(wc -l < "$TMP/calls" 2>/dev/null); $(cat "$TMP/l2.out")"
(cd "$R" && FAKE_CLAUDE_ANSWER='FINDING\tl.md:1\t2\tan unreleased codename' "$GS" sweep) > "$TMP/l3.out" 2>&1; rc=$?
[ "$rc" = 1 ] && ! /usr/bin/grep -q "^$c	" "$R/.git/scrub/passed" 2>/dev/null \
  && ok "C8.10: git scrub sweep with a finding exits 1 and records nothing" || no "C8.10: a sweep finding records nothing" "exit $rc: $(cat "$TMP/l3.out")"
rm -f "$TMP/calls"; (cd "$R" && "$GS" sweep) > "$TMP/l4.out" 2>&1; rc=$?
[ "$rc" = 0 ] && [ -s "$TMP/calls" ] && /usr/bin/grep -q "^$c	" "$R/.git/scrub/passed" 2>/dev/null \
  && ok "C8.10: git scrub sweep checks the commits not yet pushed and records them as passed" || no "C8.10: git scrub sweep records the commit" "exit $rc: $(cat "$TMP/l4.out")"
rm -f "$TMP/calls"; (cd "$R" && "$GS" sweep) >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && [ ! -e "$TMP/calls" ] && ok "C8.10: a second sweep with nothing new calls no claude" || no "C8.10: nothing new, no claude" "exit $rc"
locked sh -c "printf '%s\n' '$pp' | .git/hooks/pre-push origin /dev/null" > "$TMP/l5.out" 2>&1; rc=$?
[ "$rc" = 0 ] && [ ! -e "$TMP/calls" ] && ok "C8.10: after the sweep, the pre-push hook that cannot write the repo passes the push" \
  || no "C8.10: the push passes after the sweep" "exit $rc: $(cat "$TMP/l5.out")"
printf 'The parser keeps one report per day.\n' > "$R/m.md"; git -C "$R" add m.md; git -C "$R" commit -qm "Add m" --no-verify
c2=$(git -C "$R" rev-parse HEAD); rm -f "$TMP/calls"
printf '{"session_id":"s10","cwd":"%s","hook_event_name":"Stop","stop_hook_active":false}' "$R" | "$GS" write-hook > "$TMP/l6.out" 2>&1
[ -s "$TMP/calls" ] && /usr/bin/grep -q "^$c2	" "$R/.git/scrub/passed" 2>/dev/null \
  && ok "C8.10: the end-of-reply check sweeps a commit no hook could sweep and records it" || no "C8.10: the end-of-reply check sweeps" "$(cat "$TMP/l6.out")"
git -C "$R" commit -q --allow-empty -m "Ask Varga" --no-verify; c3=$(git -C "$R" rev-parse HEAD)
out=$(printf '{"session_id":"s10","cwd":"%s","hook_event_name":"Stop","stop_hook_active":false}' "$R" | "$GS" write-hook 2>/dev/null)
jq -e '.decision == "block"' >/dev/null 2>&1 <<< "$out" && /usr/bin/grep -q 'git scrub sweep' <<< "$(jq -r .reason <<< "$out")" \
  && ! /usr/bin/grep -q "^$c3	" "$R/.git/scrub/passed" 2>/dev/null \
  && ok "C8.10: a commit the end-of-reply sweep refuses is reported to Claude and not recorded" || no "C8.10: the end-of-reply sweep reports a finding" "$out"
git -C "$R" reset -q --hard "$c2"
printf 'One line.\n' > "$R/p.md"; printf 'First line.\nThe second line tells a story.\n' > "$R/q.md"
git -C "$R" add p.md q.md; git -C "$R" commit -qm "Add p and q" --no-verify; c4=$(git -C "$R" rev-parse HEAD)
out=$(printf '{"session_id":"s10","cwd":"%s","hook_event_name":"Stop","stop_hook_active":false}' "$R" \
  | FAKE_CLAUDE_ANSWER="FINDING\t${c4:0:12} q.md:2\tNarrative\ta story" "$GS" write-hook 2>/dev/null)
/usr/bin/grep -qx -- "- ${c4:0:12} q.md:2  \[sweep: Narrative\]" <<< "$(jq -r .reason <<< "$out")" \
  && ok "C8.10: the end-of-reply sweep names a finding's commit, file and line" || no "C8.10: the finding's file and line" "$out"
