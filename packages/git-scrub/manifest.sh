# shellcheck shell=bash disable=SC2034  # read by the installer, which sources this file
# What this package installs. Sourced by install.sh and uninstall.sh.
#
# This is the skill variant: a directory under ~/.claude/skills. Skills need no
# settings.json entry — Claude Code reads anything under skills/ at startup.

PKG="git-scrub"
OWNS="git-scrub"

# A skill installs as a whole directory. install.sh copies or symlinks it.
DIRS=(
  "skill:$CLAUDE_DIR/skills/git-scrub"
)
# git-scrub on PATH, so `git scrub` works (P2). The copy finds lib/ in the installed skill.
FILES=(
  "skill/bin/git-scrub:$HOME/.local/bin/git-scrub"
)
# Other directories uninstall.sh removes. Not for state: uninstall.sh already
# removes the skill's state/ (unless --keep-state) and ~/.local/share/git-scrub.
# See reference/layout.md.
STATE_DIRS=()

# E12: the write hook at the end of every reply, and its clean-up when a session ends.
settings_merge() {
  jq --arg post "~/.local/bin/git-scrub write-hook" --arg fin "~/.local/bin/git-scrub write-hook-end" '
    .hooks //= {}
    | .hooks.Stop = ((.hooks.Stop // []) + [{ hooks: [{ type: "command", command: $post }] }])
    | .hooks.SessionEnd = ((.hooks.SessionEnd // []) + [{ hooks: [{ type: "command", command: $fin }] }])
  '
}

REGISTRATIONS=(
  "skills/git-scrub"
  "Stop (end of every reply): git-scrub write-hook"
  "SessionEnd: git-scrub write-hook-end"
)

# EDIT, or delete. Confirm the installed skill is well formed — a SKILL.md with
# frontmatter Claude Code can actually read.
verify_probe() {
  local f="$CLAUDE_DIR/skills/$PKG/SKILL.md"
  [ -f "$f" ] || return 1
  head -1 "$f" | grep -q '^---$' || return 1
  grep -q '^name:' "$f" && grep -q '^description:' "$f"
}

# Optional. Run by the release workflow at the tag, in this directory, with $1
# the version, before the tarball is packed. Each path in BUILD_OUTPUTS is then
# added to the tarball — for files that are generated, not committed. Non-zero
# stops the release.
# BUILD_OUTPUTS=(bin/git-scrub)
# build() {
#   go build -ldflags "-X main.version=$1" -o bin/git-scrub ./cmd/git-scrub
# }

# Optional, both. Changes outside $HOME around a real install. pre_install
# runs before any file is placed — stop services running from the package's
# directory, which a reinstall deletes and copies again; non-zero stops the
# install with nothing placed. post_install runs after the files and settings,
# before verify_probe; non-zero fails the install. Each gets $1: "install" the
# first time, "reinstall" when the package's files were already there. Neither
# runs on --dry-run or when KIT_SKIP_MACHINE_HOOKS=1 (the tests set it). Both
# must be safe to run again.
# pre_install() {
#   [ "$1" = reinstall ] && systemctl --user stop "$PKG.service" 2>/dev/null
#   return 0
# }
# post_install() {
#   loginctl enable-linger "$USER" && systemctl --user restart "$PKG.service"
# }

# Optional. Runs when install.sh stops after pre_install has run, with $1 the
# mode and $2 the reason, so services pre_install stopped are not left down.
# Skipped when KIT_SKIP_MACHINE_HOOKS=1.
# install_failed() {
#   systemctl --user start "$PKG.service" 2>/dev/null || true
# }

# Optional, both. Run by update.sh with $1 the installed version and $2 the
# new one, from the new release's manifest.sh. pre_update runs before the new
# files are unpacked; non-zero stops the update with nothing changed.
# post_update runs after install.sh succeeds; use it to migrate from an older
# version. Skipped with --dry-run and when KIT_SKIP_MACHINE_HOOKS=1.
# pre_update() {
#   systemctl --user stop "$PKG.service" 2>/dev/null || true
# }
# post_update() {
#   case "$1" in 1.*) mv "$CLAUDE_DIR/$PKG/old.conf" "$CLAUDE_DIR/$PKG/new.conf" 2>/dev/null ;; esac
#   return 0
# }

# Optional. Run by lib/update-check.sh check, in the background, once for each
# newly found release, with $1 the installed version, $2 the new one and $3 the
# release URL. It cannot show anything in a session; output goes to
# ~/.local/state/git-scrub/update_available.log. Skipped when
# KIT_SKIP_MACHINE_HOOKS=1.
# update_available() {
#   notify-send "git-scrub v$2 is available" "$3" 2>/dev/null || true
# }

# Optional. Run in the background at session start when Claude Code's version
# has changed since last time, with $1 the old version and $2 the new one.
# Output goes to ~/.local/state/git-scrub/claude_updated.log. Skipped when
# KIT_SKIP_MACHINE_HOOKS=1.
# claude_updated() {
#   systemctl --user restart "$PKG.service" 2>/dev/null || true
# }

# install.sh registers lib/update-check.sh on SessionStart, to show a waiting
# release and run the daily check. Set this to 0 to leave that out.
# UPDATE_NOTICE=0

# C8.5: uninstalling would delete every repo's config (state/ in the skill). Refuse
# unless --keep-state was given or "delete" is typed at the prompt; --yes does not count,
# and with no terminal to ask on, the answer is no. Non-zero stops the uninstall with
# nothing removed.
pre_uninstall() {
  local st="$CLAUDE_DIR/skills/$PKG/state" n reply
  [ "${KEEP_STATE:-0}" -eq 1 ] && return 0
  n=$(find "$st" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l)
  [ "$n" -gt 0 ] || return 0
  printf 'git-scrub: %s holds the config of %d repo(s): their forbidden lists, allowlists and maps.\n' "$st" "$n" >&2
  printf 'Run ./uninstall.sh --keep-state to keep them, or type delete to remove them: ' >&2
  read -r reply </dev/tty 2>/dev/null || reply=""
  [ "$reply" = delete ] && return 0
  echo "git-scrub: the config is kept; nothing was removed." >&2
  return 1
}

# Optional. Runs in uninstall.sh after everything is removed, to undo a change
# outside $HOME that needs none of the package's files. Skipped when
# KIT_SKIP_MACHINE_HOOKS=1. Non-zero is reported; nothing is put back.
# post_uninstall() {
#   loginctl disable-linger "$USER"
# }
