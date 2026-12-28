#!/usr/bin/env bash
# E10's acceptance timing, against the running user's prompt logs and transcripts, which
# are only read. Checks a clone of claude-skills, marked public so wording is on, with the
# model sweep skipped. Prints timings and finding counts, never a finding's text. Logs to
# ${TMPDIR:-/tmp}/measure-e10.log.
#   1. stage 1 and wording on a 200-line staged diff of code with no hit (budget 3 s)
#   2. the same diff with one 6-word run quoted from a real prompt (budget 5 s)
#   3. the write hook on the same 200 lines, at the end of a reply (budget 3 s), ten calls
#   4. the commit check over the repo's last 30 commits' added lines, the median
#   5. stage 1 and wording on a staged diff of 100 or more lines of Markdown (budget 5 s)
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GS="$here/../skill/bin/git-scrub"
src=$(git -C "$here" rev-parse --show-toplevel)
exec > >(tee "${TMPDIR:-/tmp}/measure-e10.log") 2>&1
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export CLAUDE_DIR=${CLAUDE_DIR:-$HOME/.claude} GIT_SCRUB_STATE=$T/state SWEEP_SKIP=1
export HOME=$T/home GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@''example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@''example.invalid
mkdir -p "$HOME"
R=$T/repo; git clone -q "$src" "$R"
mkdir -p "$GIT_SCRUB_STATE/$(git -C "$R" rev-list --max-parents=0 HEAD | tail -1)"
cfg=$(cd "$R" && "$GS" id | cut -f2); printf 'public=1\n' > "$cfg/settings"
logs=(); for f in "$CLAUDE_DIR/history.jsonl" "$CLAUDE_DIR"-*/history.jsonl; do [ -s "$f" ] && logs+=("$f"); done   # C3.1
[ ${#logs[@]} -gt 0 ] || { echo "no prompt log in $CLAUDE_DIR or $CLAUDE_DIR-*"; exit 2; }
echo "prompt logs: ${#logs[@]}, $(cat "${logs[@]}" | wc -l) prompts, $(du -ch "${logs[@]}" | tail -1 | cut -f1); transcripts: $(du -sh "$CLAUDE_DIR/projects" | cut -f1)"
echo "HEAD: $(git -C "$R" grep -I -h -c -e . HEAD | gawk -F: '{ n += $NF } END { print n }') text lines, at $(git -C "$R" rev-parse --short HEAD)"
ms() { echo $(( ($(date +%s%N) - $1) / 1000000 )); }
findings() { tail -1 "$R/.git/scrub/log" | /usr/bin/grep -o '[0-9]* finding(s)' || echo '? finding(s)'; }

# 200 lines of real code, in a new file: words prompts hold, so prompts and HEAD are read.
code() { sed -n 400,599p "$R/packages/git-scrub/skill/bin/git-scrub"; }
code > "$R/e10-plain.md"
git -C "$R" add e10-plain.md
for i in 1 2 3; do t0=$(date +%s%N); (cd "$R" && "$GS" staged) >/dev/null 2>&1; echo "1. 200 lines of code: $(ms "$t0") ms, $(findings)"; done

# The same with one line quoting the first 6 words of the longest typed prompt of 8+ words.
quote=$(jq -r 'select(.display | type == "string") | .display' "${logs[@]}" 2>/dev/null \
  | gawk '{ n = split($0, w, " "); if (n >= 8 && n > best && $0 ~ /^[A-Za-z ,]+$/) { best = n; q = w[1] " " w[2] " " w[3] " " w[4] " " w[5] " " w[6] } } END { print q }')
printf 'Seen in the notes: %s, and more.\n' "$quote" >> "$R/e10-plain.md"; git -C "$R" add e10-plain.md
for i in 1 2 3; do t0=$(date +%s%N); (cd "$R" && "$GS" staged) >/dev/null 2>&1; echo "2. 201 lines, one quoted run: $(ms "$t0") ms, $(findings)"; done
git -C "$R" rm -q --cached e10-plain.md; rm "$R/e10-plain.md"

# The write hook: each call a new session, so all 200 lines are new.
code > "$R/e10-hook.md"
times=()
for i in $(seq 1 10); do
  t0=$(date +%s%N)
  printf '{"session_id":"e10-%s","cwd":"%s","hook_event_name":"Stop","stop_hook_active":false}' "$i" "$R" | "$GS" write-hook >/dev/null 2>&1
  times+=("$(ms "$t0")")
done
echo "3. write hook, 200 lines of code, ten calls: $(printf '%s\n' "${times[@]}" | sort -n | paste -sd' ') ms"
rm -f "$R/e10-hook.md"

# The commit check: each commit's added lines, as `text` reads them.
times=()
for c in $(git -C "$R" rev-list -30 HEAD); do
  git -C "$R" show --format= -U0 "$c" | gawk '/^\+\+\+ / { f = substr($0, 7); next } /^@@/ { match($0, /\+[0-9]+/); n = substr($0, RSTART + 1, RLENGTH - 1) + 0; next }
    /^\+/ { print f ":" n "\t" substr($0, 2); n++ }' > "$T/added"
  t0=$(date +%s%N); (cd "$R" && "$GS" text < "$T/added") >/dev/null 2>&1; times+=("$(ms "$t0")")
done
echo "4. commit check, last 30 commits: median $(printf '%s\n' "${times[@]}" | sort -n | sed -n 15p) ms, range $(printf '%s\n' "${times[@]}" | sort -n | sed -n '1p;$p' | paste -sd-) ms"
# Prose: the newest commit adding 100 or more lines of Markdown, its .md changes staged on
# its parent, so none of them is in HEAD yet (C3.7) and every rule, paraphrase included,
# sees them as new.
for c in $(git -C "$R" rev-list -200 HEAD); do
  n=$(git -C "$R" diff --numstat "$c~1" "$c" -- '*.md' 2>/dev/null | gawk '{ n += $1 } END { print n + 0 }')
  [ "$n" -ge 100 ] && break
done
git -C "$R" checkout -q "$c~1" && git -C "$R" diff "$c~1" "$c" -- '*.md' | git -C "$R" apply --cached
for i in 1 2 3; do t0=$(date +%s%N); (cd "$R" && "$GS" staged) >/dev/null 2>&1; echo "5. $n lines of Markdown from $(git -C "$R" rev-parse --short "$c"): $(ms "$t0") ms, $(findings)"; done
echo "measure-e10: done"
