# shellcheck shell=bash disable=SC2034  # read by the installer, which sources this file
# What this package installs. Sourced by install.sh and uninstall.sh.
#
# The skill, a directory under ~/.claude/skills, and hooks/again-bare-word.sh,
# the UserPromptSubmit hook that turns a message of only the skill's word into
# the skill.

PKG="again"
OWNS="again"

# A skill installs as a whole directory. install.sh copies or symlinks it.
DIRS=(
  "skill:$CLAUDE_DIR/skills/again"
)
FILES=(
  "hooks/again-bare-word.sh:$CLAUDE_DIR/hooks/again-bare-word.sh"
)
# Other directories uninstall.sh removes. Not for state: uninstall.sh already
# removes the skill's state/ (unless --keep-state) and ~/.local/share/again.
# See reference/layout.md.
STATE_DIRS=()

# A message that is only "again" runs the skill: see the hook's header for why
# it injects the skill text. No matcher: UserPromptSubmit has none, and the
# script itself decides whether the message is a bare word.
settings_merge() {
  jq --arg cmd "~/.claude/hooks/again-bare-word.sh" '
    .hooks //= {}
    | .hooks.UserPromptSubmit = ((.hooks.UserPromptSubmit // []) + [
        { hooks: [{ type: "command", command: $cmd }] }
      ])
  '
}

REGISTRATIONS=(
  "skills/again"
  "UserPromptSubmit: hooks/again-bare-word.sh"
)

# Confirm the installed skill is well formed — a SKILL.md with frontmatter
# Claude Code can actually read — and that it is still typed-only. Its name
# must match the directory, or /<name> stops resolving, and without
# disable-model-invocation Claude would load it uninvited mid-answer.
verify_probe() {
  local f="$CLAUDE_DIR/skills/$PKG/SKILL.md"
  [ -f "$f" ] || return 1
  head -1 "$f" | grep -q '^---$' || return 1
  grep -qx "name: $PKG" "$f" && grep -q '^description:' "$f" || return 1
  grep -qx 'disable-model-invocation: true' "$f" || return 1
  local hout h="$CLAUDE_DIR/hooks/again-bare-word.sh"
  hout=$(printf '{"prompt":"again"}' | CLAUDE_DIR="$CLAUDE_DIR" "$h") || return 1
  printf '%s' "$hout" | jq -e '.hookSpecificOutput.additionalContext | contains("Give every item in full")' >/dev/null || return 1
  hout=$(printf '{"prompt":"again, why?"}' | CLAUDE_DIR="$CLAUDE_DIR" "$h") || return 1
  [ -z "$hout" ]
}
