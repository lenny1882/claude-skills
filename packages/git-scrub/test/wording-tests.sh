# shellcheck shell=bash
# Wording tests (E3, C3) over the planted cases. Sourced by run-tests.sh after
# stage1-tests.sh, whose new_repo, by_case, same_set and paths it uses.

mkdir -p "$CLAUDE_DIR/projects"
cp "$CASES/prompts/history.jsonl" "$CLAUDE_DIR/history.jsonl"
cp -r "$CASES/prompts/projects/." "$CLAUDE_DIR/projects/"

wording_rows() { gawk -F'\t' 'NR > 1 && $3 ~ /^cases\// && $2 ~ /^(C3|E3)/' "$CASES/cases.tsv"; }

echo "wording (E3, C3) over the planted cases"
R=$TMP/w1
cfg=$(new_repo "$R" $'public=1')
mkdir -p "$R/cases"
wording_rows | gawk -F'\t' -v r="$R" '{ print $4 > (r "/" $3) }'
git -C "$R" add cases
(cd "$R" && "$GS" staged) 2> "$TMP/w.err" >/dev/null; rc=$?
[ "$rc" = 1 ] && ok "staged exits 1 on wording" || no "staged exits 1 on wording" "exit $rc: $(head -3 "$TMP/w.err")"
by_case < "$TMP/w.err" > "$TMP/wgot.tsv"
while IFS=$'\t' read -r id req _ _ expect _ _; do
  got=$(gawk -F'\t' -v i="$id" '$1 == i { print $2 }' "$TMP/wgot.tsv"); got=${got:-pass}
  same_set "$got" "$expect" && ok "$id ($req): $expect" || no "$id ($req): $expect" "got: $got"
done < <(wording_rows)

echo "wording scenarios"
w() { # settings file -> categories found for that one case file
  printf '%s\n' "$1" > "$cfg/settings"
  (cd "$R" && "$GS" staged) 2>&1 | by_case | gawk -F'\t' -v i="$2" '$1 == i { print $2 }'
}
git -C "$R" rm -q --cached -r cases; git -C "$R" add cases/W4.md cases/W1.md
got=$(w 'public=1' W4); [ "$got" = wording ] && ok "W15 (E3): on by default in a public repo" || no "W15 (E3): on by default in a public repo" "got: ${got:-pass}"
got=$(w 'public=0' W1); [ -z "$got" ] && ok "W16 (E3): off by default elsewhere" || no "W16 (E3): off by default elsewhere" "got: $got"
got=$(w $'public=0\nwording=1' W1); [ "$got" = wording ] && ok "E3: wording=1 turns it on" || no "E3: wording=1 turns it on" "got: ${got:-pass}"
got=$(w $'public=1\nrun_length=8' W1); [ -z "$got" ] && ok "C3.6: run_length=8 lets W1's 6-word run through" || no "C3.6: run_length=8" "got: $got"
mv "$CLAUDE_DIR/history.jsonl" "$CLAUDE_DIR/history.off"
printf 'public=1\n' > "$cfg/settings"
(cd "$R" && "$GS" staged) >/dev/null 2>"$TMP/w2.err"; rc=$?
[ "$rc" = 2 ] && /usr/bin/grep -q 'prompt log' "$TMP/w2.err" && ok "C8.4: wording on with no prompt log exits 2" || no "C8.4: no prompt log exits 2" "exit $rc: $(cat "$TMP/w2.err")"
echo "C3.1: a prompt log per config folder"
# Exit status, then the message, of a staged check of W1 with these settings.
pl() { printf '%s\n' "$1" > "$cfg/settings"; (cd "$R" && "$GS" staged) >/dev/null 2>"$TMP/pl.err"; echo $?; }
acct=$CLAUDE_DIR-work; mkdir -p "$acct" "$CLAUDE_DIR-nolog"
cp "$CLAUDE_DIR/history.off" "$acct/history.jsonl"
got=$(pl public=1); [ "$got" = 1 ] && /usr/bin/grep -q wording "$TMP/pl.err" && ok "C3.1: only a second config folder has a log: it is read" || no "C3.1: only a second config folder has a log" "exit $got: $(head -3 "$TMP/pl.err")"
jq -nc '{display: "unrelated filler typed elsewhere", pastedContents: {}, project: "/x", sessionId: "s-pl", timestamp: 1767600000000}' > "$CLAUDE_DIR/history.jsonl"
got=$(pl public=1); [ "$got" = 1 ] && /usr/bin/grep -q wording "$TMP/pl.err" && ok "C3.1: the second folder's log is read beside the first" || no "C3.1: the second folder's log is read beside the first" "exit $got: $(head -3 "$TMP/pl.err")"
: > "$acct/history.jsonl"
got=$(pl public=1); [ "$got" = 2 ] && /usr/bin/grep -qF "$acct/history.jsonl" "$TMP/pl.err" && ok "C8.4: an empty log in a second folder exits 2 and is named" || no "C8.4: an empty log in a second folder" "exit $got: $(head -3 "$TMP/pl.err")"
rm "$acct/history.jsonl" "$CLAUDE_DIR/history.jsonl"
got=$(pl "public=1"$'\n'"prompt_logs=$CLAUDE_DIR/history.off"); [ "$got" = 1 ] && /usr/bin/grep -q wording "$TMP/pl.err" && ok "C3.1: prompt_logs alone is enough" || no "C3.1: prompt_logs alone is enough" "exit $got: $(head -3 "$TMP/pl.err")"
cp "$CLAUDE_DIR/history.off" "$acct/history.jsonl"
got=$(pl "public=1"$'\n'"prompt_logs=$TMP/no-such-log"); [ "$got" = 2 ] && /usr/bin/grep -qF "$TMP/no-such-log" "$TMP/pl.err" && ok "C8.4: a missing prompt_logs file exits 2 and is named" || no "C8.4: a missing prompt_logs file" "exit $got: $(head -3 "$TMP/pl.err")"
ln -s "$acct/history.jsonl" "$CLAUDE_DIR/history.jsonl"
# shellcheck disable=SC2034,SC2329  # read by the function eval defines
got=$(CDIR=$CLAUDE_DIR; setting() { echo "$acct/history.jsonl"; }; eval "$(sed -n '/^prompt_logs() {/,/^}/p' "$GS")"; prompt_logs | wc -l)
[ "$got" = 1 ] && ok "C3.1: a log reached by three paths is read once" || no "C3.1: a log reached by three paths is read once" "$got listed"
rm -r "$CLAUDE_DIR/history.jsonl" "$acct" "$CLAUDE_DIR-nolog"
printf 'public=1\n' > "$cfg/settings"
mv "$CLAUDE_DIR/history.off" "$CLAUDE_DIR/history.jsonl"
/usr/bin/grep -q -i -E 'lamps|flicker|calendar|porter' "$R/.git/scrub/log" && no "E9: the log holds no test prompt words" "test prompt words found in the log" || ok "E9: the log holds no test prompt words"

echo "C3.2's order: the prompt's own session first"
# O1 is held in its own session and in another; O2 only in another. O3 is a run from a
# longer typed sentence, quoted in a line too unlike it to be a paraphrase, so its prompt
# leaves only a run key; held only in another session. A fake jq records which
# transcripts produced() reads.
cp "$CLAUDE_DIR/history.jsonl" "$TMP/history.keep"; cp "$CLAUDE_DIR/projects/-work-proj-a/s-a1.jsonl" "$TMP/s-a1.keep"
o1='The ferry timetable changes twice before the winter storms arrive.'
o2='Every lantern on the quay is checked against the harbour ledger.'
o3='The night porter counts every barrel in the cellar before the tide turns at midnight.'
o3line='Logbook: every barrel in the cellar before the inspection, said the clerk with orange gloves and brass buttons.'
for t in "$o1" "$o2" "$o3"; do
  jq -nc --arg t "$t" '{type: "assistant", isSidechain: false, sessionId: "s-b1", timestamp: "2026-01-06T09:00:00.000Z", message: {role: "assistant", content: [{type: "text", text: $t}]}}'
done > "$TMP/s-b1.jsonl"; mkdir -p "$CLAUDE_DIR/projects/-work-proj-b"; mv "$TMP/s-b1.jsonl" "$CLAUDE_DIR/projects/-work-proj-b/s-b1.jsonl"
jq -nc --arg t "$o1" '{type: "assistant", isSidechain: false, sessionId: "s-a1", timestamp: "2026-01-06T08:59:00.000Z", message: {role: "assistant", content: [{type: "text", text: $t}]}}' >> "$CLAUDE_DIR/projects/-work-proj-a/s-a1.jsonl"
n=0; for t in "$o1" "$o2" "$o3"; do n=$((n + 1))
  jq -nc --arg t "yes, ${t,}" --argjson ts $((1767690000000 + n * 60000)) '{display: $t, pastedContents: {}, project: "/work/proj-a", sessionId: "s-a1", timestamp: $ts}' >> "$CLAUDE_DIR/history.jsonl"
done
mkdir -p "$TMP/jqbin"; realjq=$(command -v jq)
# It keeps its file arguments, and the lines it reads on stdin when it has none.
printf '#!/bin/sh\nprintf "%%s\\n" "$@" >> "%s"\ncase "$*" in *.jsonl*) exec "%s" "$@" ;; esac\ntee -a "%s" | "%s" "$@"\n' "$TMP/jq.args" "$realjq" "$TMP/jq.stdin" "$realjq" > "$TMP/jqbin/jq"; chmod 755 "$TMP/jqbin/jq"
read_s() { /usr/bin/grep -q "$1\\.jsonl\$" "$TMP/jq.args" || /usr/bin/grep -q "\"sessionId\":\"$1\"" "$TMP/jq.stdin"; }   # SESSION: did jq read any of it
# A fake grep records every search over the whole transcript folder.
printf '#!/bin/sh\ncase "$*" in *"/projects/"*) echo x >> "%s" ;; esac\nexec /usr/bin/grep "$@"\n' "$TMP/grep.calls" > "$TMP/jqbin/grep"; chmod 755 "$TMP/jqbin/grep"
printf 'public=1\n' > "$cfg/settings"
o() { # ID TEXT: categories found for that one file, with the transcripts read in jq.args
  git -C "$R" rm -q --cached -r --ignore-unmatch cases; printf '%s\n' "$2" > "$R/cases/$1.md"; git -C "$R" add "cases/$1.md"; : > "$TMP/jq.args"; : > "$TMP/jq.stdin"; : > "$TMP/grep.calls"
  (cd "$R" && PATH="$TMP/jqbin:$PATH" GIT_SCRUB_GREP=$TMP/jqbin/grep "$GS" staged) 2>&1 | by_case | gawk -F'\t' -v i="$1" '$1 == i { print $2 }'
}
got=$(o O1 "$o1")
[ -z "$got" ] && ok "O1 (C3.2): held in its own session, so not reported" || no "O1 (C3.2): not reported" "got: $got"
read_s s-b1 && no "O1 (C3.2): no other session's transcript is read" "s-b1.jsonl was read" || ok "O1 (C3.2): no other session's transcript is read"
[ -s "$TMP/grep.calls" ] && no "O1 (C3.2): no search over every transcript" "$(wc -l < "$TMP/grep.calls") run" || ok "O1 (C3.2): no search over every transcript"
got=$(o O2 "$o2")
[ -z "$got" ] && ok "O2 (C3.2): held only in another session, so not reported" || no "O2 (C3.2): not reported" "got: $got"
read_s s-b1 && ok "O2 (C3.2): the other session's transcript is read" || no "O2 (C3.2): the other session's transcript is read" "s-b1.jsonl not read"
got=$(o O3 "$o3line")
[ -z "$got" ] && ok "O3 (C3.2): a run held only in another session, so not reported" || no "O3 (C3.2): not reported" "got: $got"
read_s s-b1 && ok "O3 (C3.2): the other session's transcript is read" || no "O3 (C3.2): the other session's transcript is read" "s-b1.jsonl not read"
rm "$CLAUDE_DIR/projects/-work-proj-b/s-b1.jsonl"
got=$(o O3 "$o3line")
[ "$got" = "wording" ] && ok "O3 (C3.6): with no transcript holding it, reported as wording" || no "O3 (C3.6): reported as wording" "got: ${got:-pass}"
# O4: one session's transcript serves two prompts typing the same sentence, Claude's
# copy of it falling between them. It rules out the later prompt, not the earlier one.
o4='The ropemaker splices every mooring line by lamplight on Thursdays.'
jq -nc --arg t "$o4" '{type: "assistant", isSidechain: false, sessionId: "s-a1", timestamp: "2026-01-06T11:50:00.000Z", message: {role: "assistant", content: [{type: "text", text: $t}]}}' >> "$CLAUDE_DIR/projects/-work-proj-a/s-a1.jsonl"
cp "$CLAUDE_DIR/history.jsonl" "$TMP/history.o4"
for ts in 1767700000000 1767700400000; do
  jq -nc --arg t "$o4" --argjson ts "$ts" '{display: $t, pastedContents: {}, project: "/work/proj-a", sessionId: "s-a1", timestamp: $ts}' >> "$CLAUDE_DIR/history.jsonl"
done
got=$(o O4 "$o4")
[ -n "$got" ] && ok "O4 (C3.2): text its session produced after a prompt does not rule that prompt out" || no "O4 (C3.2): the earlier prompt is reported" "got: pass"
cp "$TMP/history.o4" "$CLAUDE_DIR/history.jsonl"
jq -nc --arg t "$o4" '{display: $t, pastedContents: {}, project: "/work/proj-a", sessionId: "s-a1", timestamp: 1767700400000}' >> "$CLAUDE_DIR/history.jsonl"
got=$(o O4 "$o4")
[ -z "$got" ] && ok "O4 (C3.2): text its session produced before a prompt rules it out" || no "O4 (C3.2): the later prompt alone is not reported" "got: $got"
git -C "$R" rm -q --cached -r --ignore-unmatch cases
mv "$TMP/history.keep" "$CLAUDE_DIR/history.jsonl"; mv "$TMP/s-a1.keep" "$CLAUDE_DIR/projects/-work-proj-a/s-a1.jsonl"; rm -rf "$CLAUDE_DIR/projects/-work-proj-b"

echo "C3.2's paraphrase search: only files holding every word of the key"
# P1 paraphrases a typed sentence. s-c1 holds a clause of Claude's with every shared
# word; s-d1 holds only some of them, so it can never rule P1 out and is never read.
cp "$CLAUDE_DIR/history.jsonl" "$TMP/history.keep"
p1='Before any fog rolls in, the pilot signals the trawler from the harbour.'
mkdir -p "$CLAUDE_DIR/projects/-work-proj-c" "$CLAUDE_DIR/projects/-work-proj-d"
a() { jq -nc --arg s "$1" --arg t "$2" '{type: "assistant", isSidechain: false, sessionId: $s, timestamp: "2026-01-07T09:00:00.000Z", message: {role: "assistant", content: [{type: "text", text: $t}]}}'; }
a s-c1 'The pilot signals the trawler in the harbour when fog rolls in.' > "$CLAUDE_DIR/projects/-work-proj-c/s-c1.jsonl"
a s-d1 'The pilot and the trawler met in the harbour.' > "$CLAUDE_DIR/projects/-work-proj-d/s-d1.jsonl"
jq -nc '{display: "the harbour pilot should signal the trawler before the fog rolls in", pastedContents: {}, project: "/work/proj-a", sessionId: "s-a1", timestamp: 1767780000000}' >> "$CLAUDE_DIR/history.jsonl"
mv "$CLAUDE_DIR/projects/-work-proj-c" "$TMP/proj-c.off"
got=$(o P1 "$p1")
[ "$got" = "close to wording" ] && ok "P1 (C3.3): with no transcript holding it, reported as a paraphrase" || no "P1 (C3.3): reported as a paraphrase" "got: ${got:-pass}"
mv "$TMP/proj-c.off" "$CLAUDE_DIR/projects/-work-proj-c"
got=$(o P1 "$p1")
[ -z "$got" ] && ok "P1 (C3.2): held in another session, so not reported" || no "P1 (C3.2): not reported" "got: $got"
read_s s-c1 && ok "P1 (C3.2): the transcript holding every word is read" || no "P1 (C3.2): s-c1 read" "s-c1.jsonl not read"
read_s s-d1 && no "P1 (C3.2): a transcript holding only some words is not read" "s-d1.jsonl was read" || ok "P1 (C3.2): a transcript holding only some words is not read"
git -C "$R" rm -q --cached -r --ignore-unmatch cases
mv "$TMP/history.keep" "$CLAUDE_DIR/history.jsonl"; rm -rf "$CLAUDE_DIR/projects/-work-proj-c" "$CLAUDE_DIR/projects/-work-proj-d"

echo "BACKLOG item 25: only the prompts that could give a candidate are read"
# The prompt log gets 250 filler prompts, then the prompts under test, so each lies past
# the first 200 lines, which are read to check the log's format. K1 is quoted as a 6-word
# run; K2 shares two words with K1's line, too few to give a candidate; K4 shares 5 of
# the 7 content words of K4's line, each only in the plural; K5 is a log in another format.
# The fake jq records which prompts are read: the whole log when jq is given it as a file.
# A staged check with no finding reads every prompt again for the model sweep, so a check
# that a prompt is read also checks that a filler prompt is not.
cp "$CLAUDE_DIR/history.jsonl" "$TMP/history.keep"
pr() { jq -nc --arg t "$1" --argjson ts "$2" '{display: $t, pastedContents: {}, project: "/work/proj-k", sessionId: "s-k1", timestamp: $ts}'; }
for n in $(seq 1 250); do pr "filler prompt alpha bravo charlie number $n" $((1767800000000 + n)); done >> "$CLAUDE_DIR/history.jsonl"
k1p='remember the copper kettle whistles loudly on the stove when it boils'
k2p='the copper pot is on the shelf'
k4p='keepers trims lanterns as gulls circle lighthouses and beacons'
pr "$k1p" 1767800001000 >> "$CLAUDE_DIR/history.jsonl"
pr "$k2p" 1767800002000 >> "$CLAUDE_DIR/history.jsonl"
pr "$k4p" 1767800003000 >> "$CLAUDE_DIR/history.jsonl"
read_p() { /usr/bin/grep -q 'history\.jsonl$' "$TMP/jq.args" || /usr/bin/grep -q -F "\"display\":\"$1\"" "$TMP/jq.stdin"; }   # TEXT: did jq read that prompt
got=$(o K1 'The copper kettle whistles loudly on the stove every evening.')
same_set "$got" "wording,close to wording" && ok "K1 (C3.6): a prompt past line 200 quoted as a run is reported" || no "K1 (C3.6): reported as wording and close to wording" "got: ${got:-pass}"
filler='filler prompt alpha bravo charlie number 240'
read_p "$k1p" && ! read_p "$filler" && ok "K1 (E10): the prompt quoted is read, and not every prompt" || no "K1 (E10): the prompt quoted is read, and not every prompt" "quoted read: $(read_p "$k1p" && echo yes || echo no); filler read: $(read_p "$filler" && echo yes || echo no)"
read_p "$k2p" && no "K2 (E10): a prompt with too few of the line's words is not read" "read" || ok "K2 (E10): a prompt with too few of the line's words is not read"
read_p "$filler" && no "K3 (E10): a prompt with none of the line's words is not read" "read" || ok "K3 (E10): a prompt with none of the line's words is not read"
got=$(o K4 'A keeper trimmed the lantern while a gull circled the lighthouse beacon.')
[ "$got" = "close to wording" ] && ok "K4 (C3.3): a paraphrase sharing words only in the plural is reported" || no "K4 (C3.3): reported as a paraphrase" "got: ${got:-pass}"
read_p "$k4p" && ! read_p "$filler" && ok "K4 (E10): the paraphrased prompt is read, and not every prompt" || no "K4 (E10): the paraphrased prompt is read, and not every prompt" "paraphrased read: $(read_p "$k4p" && echo yes || echo no); filler read: $(read_p "$filler" && echo yes || echo no)"
# K6: with no finding and the sweep off, no prompt is read for the sweep.
printf 'public=1\nsweep=0\n' > "$cfg/settings"
got=$(o K6 'The parser reads one line at a time.')
[ -z "$got" ] && ok "K6: a line with no finding is not reported" || no "K6: not reported" "got: $got"
read_p "$filler" && no "K6 (E10): with the sweep off, the prompts are not read for it" "a filler prompt was read" || ok "K6 (E10): with the sweep off, the prompts are not read for it"
# K7: HEAD's text is read only when the wording check asks about its words. A fake git
# records each read of it.
realgit=$(command -v git)
printf '#!/bin/sh\ncase "$*" in *"grep -I -h -e . HEAD"*) echo x >> "%s" ;; esac\nexec "%s" "$@"\n' "$TMP/headreads" "$realgit" > "$TMP/jqbin/git"; chmod 755 "$TMP/jqbin/git"
: > "$TMP/headreads"; got=$(o K7 'Quorvane zibbet plinth.')
[ -z "$got" ] && [ ! -s "$TMP/headreads" ] && ok "K7 (E10): with no prompt that could give a candidate, HEAD's text is not read" || no "K7 (E10): HEAD's text is not read" "got: ${got:-pass}; HEAD read $(wc -l < "$TMP/headreads") time(s)"
: > "$TMP/headreads"; got=$(o K7 'The copper kettle whistles loudly on the stove every evening.')
[ "$(wc -l < "$TMP/headreads")" = 1 ] && ok "K7 (C6.4): with a prompt that could, HEAD's text is read once" || no "K7 (C6.4): HEAD's text is read once" "read $(wc -l < "$TMP/headreads") time(s)"
rm "$TMP/jqbin/git"
# K8 (C3.3): words on many of HEAD's lines don't count. With K4's words on 6 lines of HEAD
# each, more than its limit of 5, K4's line shares too few words to be reported.
for n in 1 2 3 4 5 6; do echo "Note $n: the keeper, the lantern, the gull, the lighthouse and the beacon."; done > "$R/common.md"
git -C "$R" rm -q --cached -r --ignore-unmatch cases; git -C "$R" add common.md; git -C "$R" commit -qm common
got=$(o K8 'A keeper trimmed the lantern while a gull circled the lighthouse beacon.')
[ -z "$got" ] && ok "K8 (C3.3): words common in HEAD don't count towards a paraphrase" || no "K8 (C3.3): words common in HEAD don't count" "got: $got"
git -C "$R" rm -q --cached -r --ignore-unmatch cases; git -C "$R" reset -q --hard HEAD~1
# K9 (C3.7): K1's line already committed is not reported when a commit repeats it, and
# tree, which checks the committed text itself, still reports it.
printf '%s\n' 'The copper kettle whistles loudly on the stove every evening.' > "$R/kept.md"
git -C "$R" rm -q --cached -r --ignore-unmatch cases; git -C "$R" add kept.md; git -C "$R" commit -qm kept
got=$(o K9 'Moved here: the copper kettle whistles loudly on the stove every evening.')
same_set "$got" "close to wording" && ok "K9 (C3.7): a run and clause already committed are not reported again, a paraphrase is" || no "K9 (C3.7): only the paraphrase reported" "got: ${got:-pass}"
git -C "$R" rm -q --cached -r --ignore-unmatch cases
(cd "$R" && "$GS" tree) >"$TMP/k9.err" 2>&1; rc=$?
/usr/bin/grep -q ' kept\.md:1  \[wording\]' "$TMP/k9.err" && ok "K9 (C3.7): tree still reports the committed run" || no "K9 (C3.7): tree reports kept.md" "exit $rc: $(head -3 "$TMP/k9.err")"
git -C "$R" reset -q --hard HEAD~1
printf 'public=1\n' > "$cfg/settings"
jq -c '{text: .display, ts: .timestamp}' "$CLAUDE_DIR/history.jsonl" > "$TMP/history.other"; mv "$TMP/history.other" "$CLAUDE_DIR/history.jsonl"
git -C "$R" rm -q --cached -r --ignore-unmatch cases; printf '%s\n' 'The copper kettle whistles loudly on the stove every evening.' > "$R/cases/K5.md"; git -C "$R" add cases/K5.md
(cd "$R" && "$GS" staged) >/dev/null 2>"$TMP/k5.err"; rc=$?
[ "$rc" = 2 ] && /usr/bin/grep -q 'no prompt could be read' "$TMP/k5.err" && ok "K5 (C8.4): a prompt log in another format exits 2" || no "K5 (C8.4): a prompt log in another format exits 2" "exit $rc: $(head -3 "$TMP/k5.err")"
git -C "$R" rm -q --cached -r --ignore-unmatch cases
mv "$TMP/history.keep" "$CLAUDE_DIR/history.jsonl"

echo "commands and allowed lines (C3.1, C3.8)"
# Q1: a prompt run as a shell command (a leading !) is not wording, so a line quoting it
# passes; Q2: the same words typed as a sentence are still reported.
cp "$CLAUDE_DIR/history.jsonl" "$TMP/history.keep"
jq -nc '{display: "! rsync --archive --delete the-harbour-ledger/ spare-copy-of-the-old-ledger/ --exclude lantern-notes", pastedContents: {}, project: "/work/proj-a", sessionId: "s-x1", timestamp: 1767700000000}' >> "$CLAUDE_DIR/history.jsonl"
jq -nc '{display: "the gulls nest under the pier every spring and leave by the autumn gales", pastedContents: {}, project: "/work/proj-a", sessionId: "s-x2", timestamp: 1767700060000}' >> "$CLAUDE_DIR/history.jsonl"
got=$(o Q1 'rsync --archive --delete the-harbour-ledger/ spare-copy-of-the-old-ledger/ --exclude lantern-notes')
[ -z "$got" ] && ok "Q1 (C3.1): a prompt starting with ! is a command, not wording" || no "Q1 (C3.1): a ! prompt is not wording" "got: $got"
got=$(o Q2 'Note: the gulls nest under the pier every spring and leave by the autumn gales.')
[ -n "$got" ] && ok "Q2 (C3.1): the same kind of line typed as a sentence is reported" || no "Q2 (C3.1): a typed sentence is reported" "got: pass"
# Q3: a line listed in allow-lines.txt, whatever its indentation, is not checked for
# wording, in a commit and in tree; Q4: the file does not let other lines through.
printf '%s\n' '  Note: the gulls nest under the pier every spring and leave by the autumn gales.' > "$cfg/allow-lines.txt"
got=$(o Q3 '	Note: the gulls nest under the pier every spring and leave by the autumn gales.')
[ -z "$got" ] && ok "Q3 (C3.8): a line in allow-lines.txt is not checked for wording" || no "Q3 (C3.8): an allowed line passes" "got: $got"
git -C "$R" commit -qm x3 --no-verify
(cd "$R" && "$GS" tree) >"$TMP/x3.err" 2>&1
/usr/bin/grep -q 'Q3\.md' "$TMP/x3.err" && no "Q3 (C3.8): tree skips the allowed line" "$(head -3 "$TMP/x3.err")" || ok "Q3 (C3.8): tree skips the allowed line"
git -C "$R" reset -q --hard HEAD~1
got=$(o Q4 'Aside: the gulls nest under the pier every spring and leave by the autumn gales.')
[ -n "$got" ] && ok "Q4 (C3.8): a line not in allow-lines.txt is still reported" || no "Q4 (C3.8): an unlisted line is reported" "got: pass"
rm -f "$cfg/allow-lines.txt"
# Q5 to Q11: slash commands and options. Each prompt is typed once, in a session with no
# transcript, and each line repeats six or more of its words in a row.
typed() { jq -nc --arg t "$1" --argjson ts "$2" '{display: $t, pastedContents: {}, project: "/work/proj-a", sessionId: "s-x3", timestamp: $ts}' >> "$CLAUDE_DIR/history.jsonl"; }
typed '/plugin marketplace add tidewater/barnacle-scraper-plugin-for-hulls' 1767700120000
typed '/quayside:mend the winch handle keeps slipping when the crew hauls the net' 1767700180000
typed '/moor /berth it is up to you when the morning crowd arrives' 1767700240000
typed 'fetchtide -s -o /dev/null -w code --retry 3 --max-time 5 harbour.example' 1767700300000
typed 'tell the skipper that the --ballast option empties both tanks whenever the pump restarts' 1767700360000
typed 'when the dredger stops please run /anchor and note the depth on the chart' 1767700420000
got=$(o Q5 'run "sailor plugin marketplace add tidewater/barnacle-scraper-plugin-for-hulls"')
[ -z "$got" ] && ok "Q5 (C3.1): a built-in command that takes no sentence is not wording" || no "Q5 (C3.1): a built-in command is not wording" "got: $got"
got=$(o Q6 'Fix: the winch handle keeps slipping when the crew hauls the net.')
[ -n "$got" ] && ok "Q6 (C3.1): text typed after any other slash command is reported" || no "Q6 (C3.1): text after a slash command is reported" "got: pass"
got=$(o Q7 'Use quayside:mend the winch handle keeps')
[ -z "$got" ] && ok "Q7 (C3.1): a slash command's name is not part of a run" || no "Q7 (C3.1): a slash command's name is not part of a run" "got: $got"
got=$(o Q8 'Use berth it is up to you here')
[ -z "$got" ] && ok "Q8 (C3.1): nor is a second command's name after it" || no "Q8 (C3.1): a second command's name is not part of a run" "got: $got"
got=$(o Q9 'code=$(fetchtide -s -o /dev/null -w code --retry 3 --max-time 5 "$url")')
[ -z "$got" ] && ok "Q9 (C3.1): a run does not cross an option" || no "Q9 (C3.1): a run does not cross an option" "got: $got"
got=$(o Q10 'The option empties both tanks whenever the pump restarts.')
[ -n "$got" ] && ok "Q10 (C3.1): the words beside an option are still reported" || no "Q10 (C3.1): the words beside an option are reported" "got: pass"
got=$(o Q11 'Then please run /anchor and note the depth on the chart.')
[ -n "$got" ] && ok "Q11 (C3.1): a slash command inside a sentence is part of the sentence" || no "Q11 (C3.1): a slash command inside a sentence" "got: pass"
# Q12: a log that opens with 200 prompts that are not wording is still read.
{ for n in $(seq 1 200); do printf '{"display":"/color teal","pastedContents":{},"project":"/work/proj-a","sessionId":"s-x4","timestamp":%d}\n' $((1767500000000 + n)); done; cat "$CLAUDE_DIR/history.jsonl"; } > "$TMP/history.q12"
mv "$TMP/history.q12" "$CLAUDE_DIR/history.jsonl"
got=$(o Q12 'Fix: the winch handle keeps slipping when the crew hauls the net.')
[ -n "$got" ] && ok "Q12 (C8.4): a log opening with 200 commands is read" || no "Q12 (C8.4): a log opening with 200 commands is read" "got: ${got:-nothing}"
git -C "$R" rm -q --cached -r --ignore-unmatch cases
mv "$TMP/history.keep" "$CLAUDE_DIR/history.jsonl"
