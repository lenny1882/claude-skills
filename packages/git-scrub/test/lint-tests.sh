# shellcheck shell=bash
# D9: shellcheck over every script the package owns, with .shellcheckrc. The files in
# .kit/files are claude-package-kit's copies, checked and fixed in that kit.
echo "lint (D9)"
if ! command -v shellcheck >/dev/null 2>&1; then
  no "D9: shellcheck passes on every script" "shellcheck is not installed"
else
  mapfile -t own < <(cd "$REPO" && { find . -name '*.sh' -not -path './.kit/*'; echo ./skill/bin/git-scrub; } \
    | sed 's#^\./##' | while read -r f; do [ -e ".kit/files/$f" ] || echo "$f"; done | sort)
  if (cd "$REPO" && shellcheck "${own[@]}") > "$TMP/shellcheck.out" 2>&1; then
    ok "D9: shellcheck passes on every script (${#own[@]} files)"
  else
    no "D9: shellcheck passes on every script" "$(head -20 "$TMP/shellcheck.out")"
  fi
fi
