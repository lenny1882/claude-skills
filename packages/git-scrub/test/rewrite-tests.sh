# shellcheck shell=bash
# Rewrite tests (E7, C7.1 to C7.5, and E8's after-a-rewrite case). Sourced by
# run-tests.sh after stage1-tests.sh, whose new_repo and paths it uses.

echo "rewrite (E7, C7.1 to C7.5)"
R=$TMP/rw1; cfg=$(new_repo "$R" $'public=0\nidentity=Scrub Owner <owner@'$'example.invalid>')
printf '^Session-Trace:\n' > "$cfg/message-lines.ere"
printf 'secret/\n' > "$cfg/drop-paths.txt"
printf 'Ask Varga about it.\n' > "$R/a.md"; git -C "$R" add a.md; git -C "$R" commit -qm "Add a"
printf 'Deploy zarnok-tide tonight.\nkeep this line\n' > "$R/b.md"; git -C "$R" add b.md
git -C "$R" commit -qm $'Add b for vell_quor\n\nThe body stays.\n\nSession-Trace: a1b2c3'
mkdir -p "$R/secret"; printf 'plimset.io keys\n' > "$R/secret/k.md"; printf 'See plimset.io.\n' > "$R/c.md"
git -C "$R" add secret c.md; GIT_AUTHOR_NAME="Quillon Varga" git -C "$R" commit -qm $'Add c\n\nSession-Trace: d4e5f6'
(cd "$R" && "$GS" history --map) >/dev/null 2>"$TMP/map.err"
[ -s "$cfg/map.tsv" ] && /usr/bin/grep -q $'^zarnok-tide\t\\[name-' "$cfg/map.tsv" && ok "history --map writes a starting map with numbered placeholders" || no "history --map" "$(cat "$TMP/map.err")"
printf 'Quillon Varga\t<reviewer>\nVarga\t<reviewer>\nzarnok-tide\tclient_a\nvell_quor\tclient_b\nplimset.io\tclient-c.example\n' > "$cfg/map.tsv"
old=$(git -C "$R" rev-list --max-parents=0 HEAD)
SRC=$TMP/rw-remote.git; rm -rf "$SRC"; git init -q --bare "$SRC"; git -C "$R" remote add origin "$SRC"
printf 'dirty\n' >> "$R/a.md"
(cd "$R" && "$GS" rewrite) >/dev/null 2>"$TMP/rw.err"; rc=$?
[ "$rc" = 2 ] && [ "$(git -C "$R" rev-list --max-parents=0 HEAD)" = "$old" ] && ! ls "$R/.git/scrub/"rewrite-*.bundle >/dev/null 2>&1 \
  && ok "a dirty working tree makes rewrite refuse before doing anything" || no "a dirty tree refuses" "exit $rc"
git -C "$R" checkout -q a.md
(cd "$R" && "$GS" rewrite) >/dev/null 2>"$TMP/rw.err"; rc=$?
[ "$rc" = 0 ] && ok "rewrite ends with history finding nothing" || no "rewrite ends clean" "exit $rc: $(head -20 "$TMP/rw.err")"
new=$(git -C "$R" rev-list --max-parents=0 HEAD)
all=$(git -C "$R" log --all -p --format='%an <%ae>|%cn <%ce>|%B')
for v in Varga zarnok-tide vell_quor plimset.io; do
  /usr/bin/grep -q -F "$v" <<< "$all" && no "no trace of $v is left" "still there" || ok "no trace of $v is left"
done
/usr/bin/grep -q 'Ask <reviewer> about it.' <<< "$all" && /usr/bin/grep -q 'Deploy client_a tonight.' <<< "$all" && /usr/bin/grep -q 'Add b for client_b' <<< "$all" \
  && ok "every replaced value reads as its placeholder" || no "values read as placeholders" "$all"
msg=$(git -C "$R" log --all --format=%B)
/usr/bin/grep -q 'Session-Trace' <<< "$msg" && no "no message holds the trailer line" "still there" || ok "no message holds the trailer line"
[ "$(git -C "$R" log -1 --format=%B HEAD~1)" = $'Add b for client_b\n\nThe body stays.' ] && ok "the rest of each message is unchanged" || no "the rest of each message is unchanged" "$(git -C "$R" log -1 --format=%B HEAD~1 | od -c | head -3)"
[ -z "$(git -C "$R" log --all --format= --name-only | /usr/bin/grep '^secret/')" ] && ok "the dropped path is in no commit" || no "the dropped path is in no commit" "still there"
[ "$(git -C "$R" log --all --format='%an <%ae> %cn <%ce>' | sort -u)" = "Scrub Owner <owner@""example.invalid> Scrub Owner <owner@""example.invalid>" ] \
  && ok "every identity is rewritten to the configured one" || no "identities rewritten" "$(git -C "$R" log --all --format='%an <%ae>' | sort -u)"
b=$(ls "$R/.git/scrub/"rewrite-*.bundle 2>/dev/null | head -1)
[ -n "$b" ] && [ "$(stat -c %a "$b")" = 600 ] && ok "the bundle is in .git/scrub, mode 0600" || no "the bundle in .git/scrub" "$b"
git clone -q "$b" "$TMP/rw-restored" 2>/dev/null
[ "$(git -C "$TMP/rw-restored" rev-list --max-parents=0 HEAD)" = "$old" ] && /usr/bin/grep -q Varga "$TMP/rw-restored/a.md" \
  && ok "the bundle restores the old history" || no "the bundle restores the old history" "root $(git -C "$TMP/rw-restored" rev-list --max-parents=0 HEAD 2>&1)"
(cd "$R" && git push -q --no-verify origin main) >/dev/null 2>&1
[ -z "$(find "$SRC" -name '*.bundle')" ] && [ "$(git -C "$SRC" rev-list --all | wc -l)" = "$(git -C "$R" rev-list --all | wc -l)" ] \
  && ok "a push to a test remote does not send the bundle" || no "the bundle is not pushed" "$(find "$SRC" -name '*.bundle')"
[ "$new" != "$old" ] && [ -d "$STATE/$new" ] && [ ! -e "$STATE/$old" ] && [ "$(git -C "$R" config scrub.id)" = "$new" ] \
  && ok "E8: after a rewrite the config is at the new root hash and scrub.id follows" || no "the config follows the rewrite" "new $new"
/usr/bin/grep -q 'force-push every rewritten ref' "$TMP/rw.err" && /usr/bin/grep -q 'Delete .*bundle' "$TMP/rw.err" \
  && ok "the last output lists the outward steps, the bundle's deletion included" || no "outward steps listed" "$(tail -8 "$TMP/rw.err")"
R=$TMP/rw2; cfg=$(new_repo "$R" $'public=0\nwording=1'); printf 'x\tY\n' > "$cfg/map.tsv"
printf 'the harbour lamps flicker whenever the tide turns early in spring\n' > "$R/q.md"; git -C "$R" add q.md; git -C "$R" commit -qm q
(cd "$R" && "$GS" rewrite) >/dev/null 2>"$TMP/rw2.err"; rc=$?
[ "$rc" = 1 ] && /usr/bin/grep -q 'not clean yet' "$TMP/rw2.err" && /usr/bin/grep -q '\[wording\]' "$TMP/rw2.err" \
  && ok "C7.3: wording has no placeholder, is listed, and the history is not called clean" || no "C7.3: wording listed, not clean" "exit $rc: $(cat "$TMP/rw2.err")"

echo "rewrite drops empty commits (C7.7)"
R=$TMP/rw3; cfg=$(new_repo "$R" 'public=0')
printf 'secret/\n' > "$cfg/drop-paths.txt"; printf 'Varga\t<reviewer>\n' > "$cfg/map.tsv"
printf 'Ask Varga about it.\n' > "$R/a.md"; git -C "$R" add a.md; git -C "$R" commit -qm "Add a" --no-verify
git -C "$R" branch side; git -C "$R" branch side2; git -C "$R" branch topic
mkdir -p "$R/secret"; printf 'k\n' > "$R/secret/k.md"; git -C "$R" add secret; git -C "$R" commit -qm "Add only secret" --no-verify
printf 'See the notes.\n' > "$R/c.md"; git -C "$R" add c.md; git -C "$R" commit -qm "Add c" --no-verify
printf 'Ask <reviewer> about it.\n' > "$R/a.md"; git -C "$R" commit -qam "Use the placeholder" --no-verify
printf 'More notes.\n' >> "$R/c.md"; git -C "$R" commit -qam "Extend c" --no-verify
git -C "$R" checkout -q side; mkdir -p "$R/secret"; printf 's\n' > "$R/secret/s.md"
git -C "$R" add secret; git -C "$R" commit -qm "Side secret only" --no-verify
git -C "$R" checkout -q side2; printf 'u\n' > "$R/secret/u.md"; git -C "$R" add secret; git -C "$R" commit -qm "Side2 secret only" --no-verify
git -C "$R" checkout -q topic; mkdir -p "$R/secret"; printf 't\n' > "$R/secret/t.md"; git -C "$R" add secret; git -C "$R" commit -qm "Topic secret only" --no-verify
git -C "$R" checkout -q main; git -C "$R" merge -q --no-ff --no-verify -m "Merge topic" topic
c_tree=$(git -C "$R" ls-tree -r --name-only "main^{/Extend c}" | /usr/bin/grep -v '^secret/')
(cd "$R" && "$GS" rewrite) >/dev/null 2>"$TMP/rw3.err"; rc=$?
subjects=$(git -C "$R" log --all --format=%s)
! /usr/bin/grep -q 'Add only secret' <<< "$subjects" && /usr/bin/grep -q '^Add c$' <<< "$subjects" \
  && [ "$(git -C "$R" log -1 --format=%s "main^{/Add c}~1")" = "Add a" ] \
  && ok "C7.7: a commit whose only change was a dropped path is in no branch, and its child follows its parent" \
  || no "C7.7: an empty commit is dropped" "exit $rc: $subjects"
[ "$(git -C "$R" ls-tree -r --name-only "main^{/Extend c}")" = "$c_tree" ] && [ "$(git -C "$R" show "main^{/Extend c}:c.md")" = $'See the notes.\nMore notes.' ] \
  && ok "C7.7: the child's tree is unchanged but for the dropped path" || no "C7.7: the child's tree is unchanged" "$(git -C "$R" ls-tree -r --name-only "main^{/Extend c}" 2>&1)"
! /usr/bin/grep -q 'Use the placeholder' <<< "$subjects" \
  && ok "C7.7: a commit left with no change by the value map is dropped" || no "C7.7: a commit emptied by the map is dropped" "$subjects"
# Two branches, since their shared parent is exported under only one of their names.
[ "$(git -C "$R" log -1 --format=%s side)" = "Add a" ] && [ "$(git -C "$R" log -1 --format=%s side2)" = "Add a" ] \
  && [ "$(git -C "$R" rev-parse side)" = "$(git -C "$R" rev-parse "main^{/Add c}~1")" ] \
  && ok "C7.7: a branch whose tip was dropped points at its parent" || no "C7.7: a dropped tip's branch moves to its parent" "$(git -C "$R" log -1 --format=%s side side2 2>&1)"
[ "$(git -C "$R" rev-list --merges --count main)" = 1 ] && [ "$(git -C "$R" log -1 --format=%s main)" = "Merge topic" ] \
  && ok "C7.7: a merge commit is kept" || no "C7.7: a merge is kept" "$(git -C "$R" log --format=%s main)"

echo "rewrite replaces whole messages (C7.6)"
R=$TMP/rw4; cfg=$(new_repo "$R" 'public=0')
printf 'one\n' > "$R/1.md"; git -C "$R" add 1.md; git -C "$R" commit -qm $'Write the plan for the week\n\nWe talked it over first.' --no-verify
printf 'two\n' > "$R/2.md"; git -C "$R" add 2.md; git -C "$R" commit -qm $'Add two\n\nThe second file.' --no-verify
printf 'three\n' > "$R/3.md"; git -C "$R" add 3.md; git -C "$R" commit -qm 'Fix the parser loop' --no-verify
printf 'Write the plan for the week\tAdd the plan\nFix the parser loop\tRestore the parser\\n\\nThe parser reads one line at a time.\n' > "$cfg/messages.tsv"
(cd "$R" && "$GS" rewrite) >/dev/null 2>"$TMP/rw4.err"; rc=$?
[ "$(git -C "$R" log -1 --format=%B HEAD~2)" = 'Add the plan' ] \
  && [ "$(git -C "$R" log -1 --format=%B HEAD)" = $'Restore the parser\n\nThe parser reads one line at a time.' ] \
  && ok "C7.6: two commits' whole messages are replaced from messages.tsv, one with a body" \
  || no "C7.6: messages replaced" "exit $rc: $(git -C "$R" log --format='%B--' 2>&1; head -5 "$TMP/rw4.err")"
[ "$(git -C "$R" log -1 --format=%B HEAD~1)" = $'Add two\n\nThe second file.' ] \
  && ok "C7.6: a message whose subject is not in the map is unchanged" || no "C7.6: other messages unchanged" "$(git -C "$R" log -1 --format=%B HEAD~1)"

echo "rewrite removes or replaces whole lines (C7.3)"
R=$TMP/rw5; cfg=$(new_repo "$R" 'public=1')
printf 'Intro.\n(the owner, 11 N''ov 2026) chose this.\nOutro.\n' > "$R/f.md"; git -C "$R" add f.md; git -C "$R" commit -qm "Add f" --no-verify
printf 'Intro.\n(the owner, 11 N''ov 2026) chose this.\nOutro.\nMore.\n' > "$R/f.md"; git -C "$R" commit -qam "Extend f" --no-verify
printf 'Intro.\n(the owner, 11 N''ov 2026) chose this.\nEnd.\nMore.\n' > "$R/f.md"; git -C "$R" commit -qam "Change f" --no-verify
printf 'Keep.\nthe harbour lamps flicker whenever the tide turns early in spring\n' > "$R/q.md"; git -C "$R" add q.md; git -C "$R" commit -qm "Add q" --no-verify
(cd "$R" && "$GS" history --map) >/dev/null 2>"$TMP/rw5map.err"
[ "$(sort "$cfg/lines.tsv" 2>/dev/null)" = "$(printf '(the owner, 11 N''ov 2026) chose this.\t\nthe harbour lamps flicker whenever the tide turns early in spring\t\n' | sort)" ] \
  && ok "C7.3: history --map writes each narrative and wording line once to lines.tsv, with an empty replacement" \
  || no "C7.3: history --map writes lines.tsv" "$(cat "$cfg/lines.tsv" 2>&1; head -5 "$TMP/rw5map.err")"
printf '(the owner, 11 N''ov 2026) chose this.\t\nthe harbour lamps flicker whenever the tide turns early in spring\tThe lamps run on a timer.\n' > "$cfg/lines.tsv"
(cd "$R" && "$GS" rewrite) >/dev/null 2>"$TMP/rw5.err"; rc=$?
v() { git -C "$R" show "main^{/$1}:$2" 2>&1; }
[ "$(v 'Add f' f.md)" = $'Intro.\nOutro.' ] && [ "$(v 'Extend f' f.md)" = $'Intro.\nOutro.\nMore.' ] && [ "$(v 'Change f' f.md)" = $'Intro.\nEnd.\nMore.' ] \
  && ok "C7.3: a line with an empty replacement is gone from every version, the rest of each unchanged" \
  || no "C7.3: an emptied line is deleted from every version" "exit $rc: $(v 'Add f' f.md)|$(v 'Extend f' f.md)|$(v 'Change f' f.md)"
[ "$(v 'Add q' q.md)" = $'Keep.\nThe lamps run on a timer.' ] \
  && ok "C7.3: a line given a replacement reads as the replacement" || no "C7.3: a line reads as its replacement" "$(v 'Add q' q.md)"
[ "$rc" = 0 ] && ok "C7.3: with every line handled, rewrite ends with the history clean" || no "C7.3: rewrite ends clean" "exit $rc: $(head -8 "$TMP/rw5.err")"

echo "lines.tsv rows starting with #, and escapes in replacements (C7.3)"
R=$TMP/rw5b; cfg=$(new_repo "$R" 'public=0')
printf '# Old heading\nname\tcount\nprintf '\''a\\tb\\n'\''\nkeep\n' > "$R/g.md"
git -C "$R" add g.md; git -C "$R" commit -qm "Add g" --no-verify
{ printf '# Old heading\t# New heading\n'
  printf 'name\tcount\tkey\\tsize\n'
  printf 'printf '\''a\\tb\\n'\''\tprintf '\''c\\\\td\\n'\'' \\\\ \\x2d\n'; } > "$cfg/lines.tsv"
(cd "$R" && "$GS" rewrite) >/dev/null 2>"$TMP/rw5b.err"
g=$(git -C "$R" show "main^{/Add g}:g.md" 2>&1)
[ "$(sed -n 1p <<< "$g")" = '# New heading' ] \
  && ok "C7.3: a lines.tsv row starting with # is an entry, not a comment" || no "C7.3: a # row is an entry" "$g"
[ "$(sed -n 2p <<< "$g")" = $'key\tsize' ] \
  && ok "C7.3: \\t in a replacement is a tab" || no "C7.3: \\t is a tab" "$(sed -n 2p <<< "$g" | od -c | head -2)"
[ "$(sed -n 3p <<< "$g")" = 'printf '\''c\td\n'\'' \ \x2d' ] \
  && ok "C7.3: \\\\ in a replacement is one backslash; any other backslash is kept" || no "C7.3: \\\\ and other backslashes" "$(sed -n 3p <<< "$g")"
[ "$(sed -n 4p <<< "$g")" = keep ] && ok "C7.3: a line not in lines.tsv is unchanged" || no "C7.3: other lines unchanged" "$g"
