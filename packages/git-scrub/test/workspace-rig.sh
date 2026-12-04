#!/usr/bin/env bash
# C8.9 under the WorkSpace's git-hook sandbox, in aws-workspace's test box (the setuptest
# container that scripts/setup-container-test.sh up builds with the real setup.sh). Runs as
# the box's user in a login shell, so git's core.hooksPath comes from GIT_CONFIG_* and every
# hook runs through git-hook-sandbox in bwrap, as on the WorkSpace.
#
#   test/workspace-rig.sh [AWS-WORKSPACE-CHECKOUT]
#
# Brings the box up first if it isn't running. Copies this checkout's payload and test cases
# into the box (nothing is installed: git-scrub runs from the copy, with CLAUDE_DIR and the
# state in a scratch folder), makes a test repo with a bare remote, and reports what a clean
# commit, a commit adding a value and a push do through the WorkSpace's hooks, what the
# same push does with the hooks run directly, and that after git scrub sweep (run outside
# git's hooks) the push through the WorkSpace's hooks passes (C8.10). The model sweep is a
# stand-in claude that answers CLEAN when it can reach api.anthropic.com and fails when it
# can't. Logs to /tmp/git-scrub-workspace-rig.log.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
pkg=$(cd "$here/.." && pwd)
aws=${1:-$(cd "$pkg/../../../aws-workspace" 2>/dev/null && pwd)}
log=/tmp/git-scrub-workspace-rig.log
exec > >(tee "$log") 2>&1
BOX=setuptest ME=dev
echo "git-scrub: $(git -C "$pkg" log -1 --format=%h)  $(date -u +%FT%TZ)"

if [ "$(docker inspect -f '{{.State.Running}}' "$BOX" 2>/dev/null)" != true ]; then
  [ -x "$aws/scripts/setup-container-test.sh" ] || { echo "DONE: no box and no aws-workspace checkout at $aws"; exit 2; }
  echo "box: not running; bringing it up with $aws/scripts/setup-container-test.sh up (its own log)"
  "$aws/scripts/setup-container-test.sh" up >/dev/null 2>&1 || { echo "DONE: setup-container-test.sh up failed; see its log"; exit 2; }
fi
echo "box: running"
docker exec "$BOX" bash -c 'command -v gawk >/dev/null || DEBIAN_FRONTEND=noninteractive apt-get install -y -qq gawk >/dev/null' \
  || { echo "DONE: could not install gawk in the box"; exit 2; }

t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/gs-rig/pkg" "$t/gs-rig/cases"
( cd "$pkg" && tar -cf - $(cat PAYLOAD) ) | ( cd "$t/gs-rig/pkg" && tar -xf - )
cp -r "$here/cases/sources" "$t/gs-rig/cases/"
tar -C "$t" -cf "$t/gs-rig.tar" gs-rig
docker cp "$t/gs-rig.tar" "$BOX:/tmp/gs-rig.tar" >/dev/null
docker exec "$BOX" bash -c "rm -rf /home/$ME/gs-rig && tar -xf /tmp/gs-rig.tar -C /home/$ME && chown -R $ME: /home/$ME/gs-rig && rm /tmp/gs-rig.tar"

docker exec -i -u "$ME" -w "/home/$ME" \
  -e XDG_RUNTIME_DIR=/run/user/1500 -e DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1500/bus \
  "$BOX" bash -l <<'BOXSCRIPT'
set -u
B=$HOME/gs-rig; GS=$B/pkg/skill/bin/git-scrub
export CLAUDE_DIR=$B/claude GIT_SCRUB_STATE=$B/state
mkdir -p "$CLAUDE_DIR/projects" "$B/fakebin" "$GIT_SCRUB_STATE"
printf '{"display":"keep the parser report short and plain for everyone","pastedContents":{},"project":"/x","sessionId":"s1","timestamp":1767600000000}\n' > "$CLAUDE_DIR/history.jsonl"
# Each call logs, to the one folder a sandboxed hook can write, what it was run from and
# whether it reached the API.
cat > "$B/fakebin/claude" <<'EOF'
#!/bin/sh
cat > /dev/null
api=https://api.anthropic.com/
curl --silent --max-time 5 --write-out '%{http_code}' --output /dev/null "$api" > /tmp/gs-rig-code 2> /tmp/gs-rig-err; rc=$?
printf '%s claude called (cwd %s, parent %s): curl exit %s, HTTP %s %s\n' "$(date +%T)" "$PWD" "$(ps -o comm= $PPID)" "$rc" "$(cat /tmp/gs-rig-code)" "$(head -c 120 /tmp/gs-rig-err)" >> "$HOME/.cache/aws-workspace-tests/gs-rig-claude.log"
[ "$rc" = 0 ] || exit 1
echo CLEAN
EOF
chmod 755 "$B/fakebin/claude"; export PATH=$B/fakebin:$PATH

echo; echo "== the box's hook setup"
echo "git $(git --version | cut -d' ' -f3); GIT_CONFIG_COUNT=${GIT_CONFIG_COUNT:-unset}"
git config --show-origin --get-all core.hooksPath
command -v bwrap git-hook-sandbox
curl -s -m 5 -o /dev/null https://api.anthropic.com/ && echo "network outside a hook: api.anthropic.com reachable" || echo "network outside a hook: api.anthropic.com NOT reachable"

R=$B/repo
git init -q "$R"; cd "$R"; git symbolic-ref HEAD refs/heads/main
git config user.name "Rig Tester"; git config user.email rig-tester
printf 'Base text.\n' > base.md; git add base.md; git commit -qm base
cfg=$GIT_SCRUB_STATE/$(git rev-list --max-parents=0 HEAD); mkdir -p "$cfg"; cp -r "$B/cases/sources/." "$cfg/"
sed -i "s#@EXPORT@#/data/exports/slack-archive#" "$cfg/build-inputs.json"
printf 'public=1\n' > "$cfg/settings"
git init -q --bare "$B/remote.git"; git remote add origin "$B/remote.git"
GIT_CONFIG_COUNT=0 git push -q origin main
"$GS" enable

# the one folder a sandboxed hook can write, so git inside a hook adds to the same trace
TR=$HOME/.cache/aws-workspace-tests; mkdir -p "$TR"; rm -f "$TR"/gs-rig-*.trace "$TR"/gs-rig-claude.log
echo; echo "== 0. diagnostics"
echo "DIAG GIT_ environment:"; env | grep '^GIT_' | sed 's/^/  | /'
echo "DIAG .git/hooks: $(ls .git/hooks | grep -v '\.sample$' | tr '\n' ' ')"
echo "DIAG init.templateDir: $(git config --get init.templateDir || echo none)"
echo "DIAG user.max_user_namespaces: $(cat /proc/sys/user/max_user_namespaces)"
bwrap --ro-bind / / --dev /dev --proc /proc --tmpfs /tmp --unshare-all --die-with-parent -- /bin/true 2>&1 \
  && echo "DIAG bwrap alone: starts" || echo "DIAG bwrap alone: fails"
bwrap --ro-bind / / --dev /dev --proc /proc --tmpfs /tmp --unshare-all --die-with-parent -- \
  bwrap --ro-bind / / --dev /dev --proc /proc --tmpfs /tmp --unshare-all --die-with-parent -- /bin/true 2>&1 \
  && echo "DIAG bwrap inside bwrap: starts" || echo "DIAG bwrap inside bwrap: fails"

echo; echo "== 1. a clean commit, through the WorkSpace's hooks"
printf 'The parser reads one line at a time.\n' > a.md; git add a.md
GIT_TRACE=$TR/gs-rig-t1.trace git commit -qm "Add a" > "$B/c1.out" 2>&1; rc=$?
echo "DIAG hooks git ran for the commit (in order, hooks inside hooks included):"
grep -E "run_command:.*(hooks|hook-sandbox)" "$TR/gs-rig-t1.trace" | sed -E "s/^.*run_command: //" | cut -c1-160 | sed 's/^/  | /' | head -40
echo "RESULT clean commit: exit $rc; made: $([ "$(git log -1 --format=%s)" = "Add a" ] && echo yes || echo no)"
sed 's/^/  | /' "$B/c1.out"
echo "RESULT .git/scrub: $(ls -A .git/scrub 2>/dev/null | tr '\n' ' ' || true)$( [ -d .git/scrub ] || echo 'not there')"
grep -q "^$(git rev-parse HEAD)	" .git/scrub/passed 2>/dev/null && echo "RESULT passed list: holds the commit" || echo "RESULT passed list: does not hold the commit"

echo; echo "== 2. a commit adding a value, through the WorkSpace's hooks"
printf 'Ask Varga.\n' > v.md; git add v.md
git commit -qm "Add v" > "$B/c2.out" 2>&1; rc=$?
echo "RESULT value commit: exit $rc; made: $([ "$(git log -1 --format=%s)" = "Add v" ] && echo yes || echo no)"
sed 's/^/  | /' "$B/c2.out"
git reset -q; rm -f v.md

echo; echo "== 3. the push, through the WorkSpace's hooks"
git push -q origin main > "$B/p1.out" 2>&1; rc=$?
echo "RESULT push (WorkSpace hooks): exit $rc"
sed 's/^/  | /' "$B/p1.out"

echo; echo "== 4. the same push, hooks run directly (no git-hook-sandbox)"
GIT_TRACE=$TR/gs-rig-t4.trace GIT_CONFIG_COUNT=0 git push -q --dry-run origin main > "$B/p2.out" 2>&1; rc=$?
echo "RESULT push (hooks direct, dry run): exit $rc"
echo "DIAG hooks git ran for this push:"
grep -E "run_command:.*(hooks|hook-sandbox)" "$TR/gs-rig-t4.trace" | sed -E "s/^.*run_command: //" | cut -c1-160 | sed 's/^/  | /' | head -40
sed 's/^/  | /' "$B/p2.out"

echo; echo "== 5. git scrub sweep, run outside git's hooks (as the end-of-reply check runs it)"
"$GS" sweep > "$B/s1.out" 2>&1; rc=$?
echo "RESULT sweep: exit $rc"
sed 's/^/  | /' "$B/s1.out"
grep -q "^$(git rev-parse HEAD)	" .git/scrub/passed 2>/dev/null && echo "RESULT passed list after the sweep: holds the commit" || echo "RESULT passed list after the sweep: does not hold the commit"

echo; echo "== 6. the push again, through the WorkSpace's hooks"
GIT_TRACE=$TR/gs-rig-t6.trace git push -q origin main > "$B/p3.out" 2>&1; rc=$?
echo "RESULT push after the sweep (WorkSpace hooks): exit $rc; remote main is $( [ "$(git --git-dir="$B/remote.git" rev-parse main)" = "$(git rev-parse HEAD)" ] && echo HEAD || echo 'not HEAD')"
sed 's/^/  | /' "$B/p3.out"
echo "DIAG hooks git ran for this push:"
grep -E "run_command:.*(hooks|hook-sandbox)" "$TR/gs-rig-t6.trace" | sed -E "s/^.*run_command: //" | cut -c1-160 | sed 's/^/  | /' | head -20

echo; echo "== every call to the stand-in claude"
sed 's/^/DIAG claude: /' "$TR/gs-rig-claude.log" 2>/dev/null || echo "DIAG claude: never called"
BOXSCRIPT
echo; echo "DONE: workspace-rig finished, exit $?"
