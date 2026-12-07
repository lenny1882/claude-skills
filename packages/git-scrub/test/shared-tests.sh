# shellcheck shell=bash
# Lists every repo shares (C8.8): the state/all/ folder, read before each repo's own.
# Sourced by run-tests.sh after e8-tests.sh, whose new_repo and paths it uses. Removes
# state/all/ when done, so the later tests see no shared lists.

echo "lists every repo shares (C8.8)"
ALLDIR=$STATE/all; rm -rf "$ALLDIR"; mkdir -p "$ALLDIR/data"
printf 'brindlewort\n' > "$ALLDIR/values.txt"
printf '# a comment line is skipped\nkestrelhaven-[0-9]+\n' > "$ALLDIR/patterns.ere"
printf '[{"name": "quorvantine"}]\n' > "$ALLDIR/data/people.json"
printf 'data/people.json\twhole\t.[].name\n' > "$ALLDIR/sources.tsv"
RA=$TMP/c88a; cfga=$(new_repo "$RA" 'public=0')
RB=$TMP/c88b; cfgb=$(GIT_AUTHOR_DATE=@1000000000 GIT_COMMITTER_DATE=@1000000000 new_repo "$RB" 'public=0')   # another root hash, so its own folder
[ "$cfga" != "$cfgb" ] && ok "the two repos have folders of their own" || no "two config folders" "both $cfga"
try_staged() { # repo file line -> exit code of git scrub staged, stderr in $TMP/c88.err
  printf '%s\n' "$3" > "$1/$2"; git -C "$1" add "$2"
  (cd "$1" && "$GS" staged) >/dev/null 2>"$TMP/c88.err"; local rc=$?
  git -C "$1" rm -q --cached "$2"; rm -f "$1/$2"; return $rc
}
for r in "$RA" "$RB"; do
  n=$(basename "$r")
  try_staged "$r" s.md "Ask brindlewort first."; rc=$?
  [ "$rc" = 1 ] && /usr/bin/grep -q 'brindlewort' "$TMP/c88.err" && ok "$n: a value only in all/values.txt is refused" || no "$n: all/values.txt" "exit $rc: $(head -2 "$TMP/c88.err")"
  try_staged "$r" s.md "Deploy to kestrelhaven-42 today."; rc=$?
  [ "$rc" = 1 ] && /usr/bin/grep -q '\[pattern\]  kestrelhaven-42' "$TMP/c88.err" && ok "$n: a match only in all/patterns.ere is refused" || no "$n: all/patterns.ere" "exit $rc: $(head -2 "$TMP/c88.err")"
  try_staged "$r" s.md "Ask quorvantine first."; rc=$?
  [ "$rc" = 1 ] && /usr/bin/grep -q 'quorvantine' "$TMP/c88.err" && ok "$n: a value from a file all/sources.tsv names, relative to all/, is refused" || no "$n: all/sources.tsv" "exit $rc: $(head -2 "$TMP/c88.err")"
done
printf 'brindlewort\n' >> "$cfga/allow.txt"
try_staged "$RA" s.md "Ask brindlewort first."; rc=$?
[ "$rc" = 0 ] && ok "a shared value in one repo's allow.txt passes there" || no "the repo's allow.txt clears a shared value" "exit $rc: $(head -2 "$TMP/c88.err")"
try_staged "$RB" s.md "Ask brindlewort first."; rc=$?
[ "$rc" = 1 ] && ok "and is still refused in the other repo" || no "the other repo still refuses it" "exit $rc"

R=$TMP/c88c; rm -rf "$R"; git init -q "$R"; printf 'x\n' > "$R/a"; git -C "$R" add a; git -C "$R" commit -qm a
(cd "$R" && "$GS" staged) >/dev/null 2>"$TMP/c88.err"; rc=$?
[ "$rc" = 2 ] && /usr/bin/grep -q 'no config found' "$TMP/c88.err" && ok "a repo with no folder of its own still exits 2 (C8.4)" || no "all/ alone is not a config" "exit $rc: $(cat "$TMP/c88.err")"

SRC=$TMP/c88-remote.git; rm -rf "$SRC"; git init -q --bare "$SRC"
git -C "$RB" remote add origin "$SRC"; (cd "$RB" && "$GS" enable) >/dev/null
(cd "$RB" && git push -q origin main) >/dev/null 2>&1
printf 'The parser reads one line.\n' > "$RB/ok.md"; git -C "$RB" add ok.md; (cd "$RB" && git commit -qm "Add a note")
c=$(git -C "$RB" rev-parse HEAD)
(cd "$RB" && "$GS" push "$c" --not origin/main) 2>/dev/null; n1=$(tail -1 "$RB/.git/scrub/log" | gawk '{ print $3 }')
printf 'trellisfold\n' >> "$ALLDIR/values.txt"
(cd "$RB" && "$GS" push "$c" --not origin/main) 2>/dev/null; n2=$(tail -1 "$RB/.git/scrub/log" | gawk '{ print $3 }')
[ "$n1" = 0 ] && [ "$n2" -gt 0 ] && ok "after a value is added to all/values.txt, a passed commit is checked again at push ($n1 then $n2 lines)" \
  || no "a change in all/ rechecks passed commits" "$n1 then $n2 lines"

printf '^Tracker-Ref: \n' > "$ALLDIR/message-lines.ere"
printf 'clean\n' > "$RA/m.md"; git -C "$RA" add m.md; git -C "$RA" commit -q -m $'Add m\n\nTracker-Ref: 7781'
(cd "$RA" && "$GS" rewrite) >/dev/null 2>&1
git -C "$RA" log --format=%B | /usr/bin/grep -q '^Tracker-Ref: ' && no "rewrite deletes a message line all/message-lines.ere matches" "still in the history" \
  || ok "rewrite deletes a message line all/message-lines.ere matches"
rm -rf "$ALLDIR"
