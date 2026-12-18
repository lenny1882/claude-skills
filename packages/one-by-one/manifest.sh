# shellcheck shell=bash disable=SC2034  # read by the installer, which sources this file
# What this package installs. Sourced by install.sh and uninstall.sh.
#
# The skill, a directory under ~/.claude/skills, and hooks/one-by-one-bare-word.sh,
# the UserPromptSubmit hook that turns a message of only the skill's word into
# the skill.

PKG="one-by-one"
OWNS="one-by-one"

# A skill installs as a whole directory. install.sh copies or symlinks it.
# aliases/individually, aliases/separately and aliases/obo are thin skills
# pointing at one-by-one, because /<name> only resolves when a skill directory
# of that name exists and its frontmatter name matches.
DIRS=(
  "skill:$CLAUDE_DIR/skills/one-by-one"
  "aliases/individually:$CLAUDE_DIR/skills/individually"
  "aliases/separately:$CLAUDE_DIR/skills/separately"
  "aliases/obo:$CLAUDE_DIR/skills/obo"
)
FILES=(
  "hooks/one-by-one-bare-word.sh:$CLAUDE_DIR/hooks/one-by-one-bare-word.sh"
)
# Other directories uninstall.sh removes. Not for state: uninstall.sh already
# removes the skill's state/ (unless --keep-state) and ~/.local/share/one-by-one.
# See reference/layout.md.
STATE_DIRS=()

# A message that is only "one-by-one", "individually", "separately" or "obo"
# runs the skill: see the hook's header for why it injects the skill text. No
# matcher: UserPromptSubmit has none, and the script itself decides whether
# the message is a bare word.
settings_merge() {
  jq --arg cmd "~/.claude/hooks/one-by-one-bare-word.sh" '
    .hooks //= {}
    | .hooks.UserPromptSubmit = ((.hooks.UserPromptSubmit // []) + [
        { hooks: [{ type: "command", command: $cmd }] }
      ])
  '
}

REGISTRATIONS=(
  "skills/one-by-one, skills/individually, skills/separately, skills/obo"
  "UserPromptSubmit: hooks/one-by-one-bare-word.sh"
)

# Each skill is well formed and still typed-only. A name must match its
# directory, or the slash command stops resolving, and without
# disable-model-invocation Claude would load it uninvited mid-answer.
verify_probe() {
  local n f
  for n in one-by-one individually separately obo; do
    f="$CLAUDE_DIR/skills/$n/SKILL.md"
    [ -f "$f" ] || return 1
    head -1 "$f" | grep -q '^---$' || return 1
    grep -qx "name: $n" "$f" && grep -q '^description:' "$f" || return 1
    grep -qx 'disable-model-invocation: true' "$f" || return 1
  done
  local hout h="$CLAUDE_DIR/hooks/one-by-one-bare-word.sh"
  hout=$(printf '{"prompt":"obo"}' | CLAUDE_DIR="$CLAUDE_DIR" "$h") || return 1
  printf '%s' "$hout" | jq -e '.hookSpecificOutput.additionalContext | contains("One item per reply")' >/dev/null || return 1
  hout=$(printf '{"prompt":"one-by-one, why?"}' | CLAUDE_DIR="$CLAUDE_DIR" "$h") || return 1
  [ -z "$hout" ]
}

# Optional. Run by the release workflow at the tag, in this directory, with $1
# the version, before the tarball is packed. Each path in BUILD_OUTPUTS is then
# added to the tarball — for files that are generated, not committed. Non-zero
# stops the release.
# BUILD_OUTPUTS=(bin/one-by-one)
# build() {
#   go build -ldflags "-X main.version=$1" -o bin/one-by-one ./cmd/one-by-one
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
# ~/.local/state/one-by-one/update_available.log. Skipped when
# KIT_SKIP_MACHINE_HOOKS=1.
# update_available() {
#   notify-send "one-by-one v$2 is available" "$3" 2>/dev/null || true
# }

# Optional. Run in the background at session start when Claude Code's version
# has changed since last time, with $1 the old version and $2 the new one.
# Output goes to ~/.local/state/one-by-one/claude_updated.log. Skipped when
# KIT_SKIP_MACHINE_HOOKS=1.
# claude_updated() {
#   systemctl --user restart "$PKG.service" 2>/dev/null || true
# }

# install.sh registers lib/update-check.sh on SessionStart, to show a waiting
# release and run the daily check. Set this to 0 to leave that out.
# UPDATE_NOTICE=0

# Optional. Runs in uninstall.sh before anything is removed, while the files
# are still installed: stop services started from the package's directory.
# Non-zero stops the uninstall with nothing removed. Skipped when
# KIT_SKIP_MACHINE_HOOKS=1 (the tests set it).
# pre_uninstall() {
#   systemctl --user stop "$PKG.service" 2>/dev/null || true
# }

# Optional. Runs in uninstall.sh after everything is removed, to undo a change
# outside $HOME that needs none of the package's files. Skipped when
# KIT_SKIP_MACHINE_HOOKS=1. Non-zero is reported; nothing is put back.
# post_uninstall() {
#   loginctl disable-linger "$USER"
# }
