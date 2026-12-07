# shellcheck shell=bash
# The case data holds {.} inside every value and label git-scrub flags, so the stored files
# hold none of them. A run reads a copy with it removed: expand_cases SRC DEST.
expand_cases() {
  rm -rf "$2" && cp -r "$1" "$2" \
    && find "$2" -type f ! -name '*.sh' -exec sed -i 's/{\.}//g' {} +
}
