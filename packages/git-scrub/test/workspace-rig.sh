#!/usr/bin/env bash
# C8.9 and C8.10 under the workstation's git-hook sandbox. Runs as the user in a login shell,
# so git's core.hooksPath comes from GIT_CONFIG_* and every hook runs through
# git-hook-sandbox in bwrap, as setup.sh sets it up.
#
#   test/workspace-rig.sh [SETUP-REPO-CHECKOUT]
#   TARGET=real test/workspace-rig.sh [SETUP-REPO-CHECKOUT]
#
# TARGET=box (the default) runs in the setup repo's test box, the setuptest container that
# its scripts/setup-container-test.sh up builds with the real setup.sh, and brings the box up
# first if it isn't running. TARGET=real runs on the workstation itself, over SSH (WS_SSH,
# set by target.sh) as the workstation's user, through the setup repo's scripts/target.sh; it needs no
# root, and stops if gawk is missing there.
#
# Copies this checkout's payload and test cases to ~/gs-rig on the target (nothing is
# installed: git-scrub runs from the copy, with CLAUDE_DIR and the state in that folder),
# makes a test repo with a bare remote there, and reports what a clean commit, a commit
# adding a value and a push do through the workstation's hooks, what the same push does with
# the hooks run directly, and that after git scrub sweep (run outside git's hooks) the push
# through the workstation's hooks passes. The model sweep is a stand-in claude that answers
# CLEAN when it can reach api.anthropic.com and fails when it can't. Logs to
# /tmp/git-scrub-workspace-rig-box.log or -real.log on this machine.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
pkg=$(cd "$here/.." && pwd)
aws=${1:-${WS_CHECKOUT:?set WS_CHECKOUT to the workstation setup repo checkout}}
log=/tmp/git-scrub-workspace-rig-${TARGET:-box}.log
exec > >(tee "$log") 2>&1
echo "git-scrub: $(git -C "$pkg" log -1 --format=%h)  $(date -u +%FT%TZ)"
[ -f "$aws/scripts/target.sh" ] || { echo "DONE: no setup repo checkout at $aws (its scripts/target.sh)"; exit 2; }
BOX=setuptest
. "$aws/scripts/target.sh"
tgt_docker_shim "$BOX"

if tgt_real; then
  ME=$(tgt_user 'id -un') && ME_UID=$(tgt_user 'id -u') && ME_HOME=$(tgt_user 'echo $HOME') \
    || { echo "DONE: TARGET=real: $WS_SSH doesn't answer over SSH"; exit 2; }
  echo "target: the workstation ($WS_SSH) as $ME"
else
  ME=dev ME_UID=1500 ME_HOME=/home/dev
  if [ "$(docker inspect -f '{{.State.Running}}' "$BOX" 2>/dev/null)" != true ]; then
    [ -x "$aws/scripts/setup-container-test.sh" ] || { echo "DONE: no box and no box setup script in $aws/scripts"; exit 2; }
    echo "box: not running; bringing it up with its setup script (its own log)"
    "$aws/scripts/setup-container-test.sh" up >/dev/null 2>&1 || { echo "DONE: the box's setup script failed; see its log"; exit 2; }
  fi
  echo "box: running"
  docker exec "$BOX" bash -c 'command -v gawk >/dev/null || DEBIAN_FRONTEND=noninteractive apt-get install -y -qq gawk >/dev/null' \
    || { echo "DONE: could not install gawk in the box"; exit 2; }
fi
docker exec -u "$ME" "$BOX" bash -c 'command -v gawk >/dev/null && command -v jq >/dev/null' \
  || { echo "DONE: gawk or jq is not installed for $ME on the target; git-scrub needs both"; exit 2; }

t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/gs-rig/pkg" "$t/gs-rig/cases"
# shellcheck disable=SC2046  # PAYLOAD lists paths with no spaces, one per word
( cd "$pkg" && tar -cf - $(cat PAYLOAD) ) | ( cd "$t/gs-rig/pkg" && tar -xf - )
. "$here/cases/expand.sh"; expand_cases "$here/cases/sources" "$t/gs-rig/cases/sources"
tar -C "$t" -cf "$t/gs-rig.tar" gs-rig
# The copy is owned by the user: on the workstation through scp as its user, in the box
# through docker cp (written as root) and a chown.
if tgt_real; then
  tgt_cp "$t/gs-rig.tar" "$ME_HOME/gs-rig.tar" || { echo "DONE: could not copy the payload to $WS_SSH"; exit 2; }
else
  docker cp "$t/gs-rig.tar" "$BOX:$ME_HOME/gs-rig.tar" >/dev/null && docker exec "$BOX" chown "$ME:" "$ME_HOME/gs-rig.tar"
fi
docker exec -u "$ME" "$BOX" bash -c 'cd && rm -rf gs-rig && tar -xf gs-rig.tar && rm gs-rig.tar' \
  || { echo "DONE: could not unpack the payload in $ME_HOME"; exit 2; }

docker exec -i -u "$ME" -w "$ME_HOME" \
  -e XDG_RUNTIME_DIR=/run/user/$ME_UID -e DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$ME_UID/bus \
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

echo; echo "== 1. a clean commit, through the workstation's hooks"
printf 'The parser reads one line at a time.\n' > a.md; git add a.md
GIT_TRACE=$TR/gs-rig-t1.trace git commit -qm "Add a" > "$B/c1.out" 2>&1; rc=$?
echo "DIAG hooks git ran for the commit (in order, hooks inside hooks included):"
grep -E "run_command:.*(hooks|hook-sandbox)" "$TR/gs-rig-t1.trace" | sed -E "s/^.*run_command: //" | cut -c1-160 | sed 's/^/  | /' | head -40
echo "RESULT clean commit: exit $rc; made: $([ "$(git log -1 --format=%s)" = "Add a" ] && echo yes || echo no)"
sed 's/^/  | /' "$B/c1.out"
echo "RESULT .git/scrub: $(ls -A .git/scrub 2>/dev/null | tr '\n' ' ' || true)$( [ -d .git/scrub ] || echo 'not there')"
grep -q "^$(git rev-parse HEAD)	" .git/scrub/passed 2>/dev/null && echo "RESULT passed list: holds the commit" || echo "RESULT passed list: does not hold the commit"

echo; echo "== 2. a commit adding a value, through the workstation's hooks"
printf 'Ask Varga.\n' > v.md; git add v.md
git commit -qm "Add v" > "$B/c2.out" 2>&1; rc=$?
echo "RESULT value commit: exit $rc; made: $([ "$(git log -1 --format=%s)" = "Add v" ] && echo yes || echo no)"
sed 's/^/  | /' "$B/c2.out"
git reset -q; rm -f v.md

echo; echo "== 3. the push, through the workstation's hooks"
git push -q origin main > "$B/p1.out" 2>&1; rc=$?
echo "RESULT push (workstation hooks): exit $rc"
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

echo; echo "== 6. the push again, through the workstation's hooks"
GIT_TRACE=$TR/gs-rig-t6.trace git push -q origin main > "$B/p3.out" 2>&1; rc=$?
echo "RESULT push after the sweep (workstation hooks): exit $rc; remote main is $( [ "$(git --git-dir="$B/remote.git" rev-parse main)" = "$(git rev-parse HEAD)" ] && echo HEAD || echo 'not HEAD')"
sed 's/^/  | /' "$B/p3.out"
echo "DIAG hooks git ran for this push:"
grep -E "run_command:.*(hooks|hook-sandbox)" "$TR/gs-rig-t6.trace" | sed -E "s/^.*run_command: //" | cut -c1-160 | sed 's/^/  | /' | head -20

echo; echo "== every call to the stand-in claude"
sed 's/^/DIAG claude: /' "$TR/gs-rig-claude.log" 2>/dev/null || echo "DIAG claude: never called"
BOXSCRIPT
echo; echo "DONE: workspace-rig finished, exit $?"
