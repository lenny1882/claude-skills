# E3, C3.2's order applied to the prompt log: start from the lines being checked, not from
# every prompt. Every candidate wording.awk can report for these lines comes from a prompt
# that holds certain words of them, so only prompts holding those words are read.
#
# A prompt can give a candidate only if its text holds:
#   - every word of some k-word window of a line, k = the smaller of runlen and floor
#     (a run, or a whole clause, starts with such a window);
#   - or 4 or more of the content words of one of a line's clauses (C3.3's paraphrase rule
#     needs 4 shared content words; words common in the repo are left in, which only
#     lets more prompts through).
#
# Files, in order:
#   1 stop     stop words (C3.3), # lines skipped
#   2 lines    where<TAB>text
#   3 counts   "count word" lines (uniq -c), how often each word of mode=words occurs in
#              the log; modes pick and filter
#   4 log      each prompt's display field, after its log line number and a tab, with its
#              JSON escapes turned to spaces, lower case, and every character but a-z, 0-9
#              and ' a space; mode filter
# Variables: runlen, floor (as wording.awk); mode:
#   words   every word a condition could be tried on, for counting
#   pick    the words to search the log for: each window's rarest word and each
#           paraphrase's p - 3 rarest (4 of p present means one of any p - 3 is)
#   filter  the log line numbers whose display holds every word of a window or 4 of a
#           paraphrase
#
# The counts only choose which words are searched for: any choice lets every prompt
# through that could give a candidate. The search is for whole words of the split display
# field, and for each word with an s added, since content() drops a trailing s. Stop
# words are never searched for unless a window holds nothing else, so mode=words leaves
# them out.

BEGIN { FS = "\n"; if (!runlen) runlen = 6; if (!floor) floor = 5; k = runlen < floor ? runlen : floor }

ARGIND == 1 { if ($0 !~ /^#/) { n = split($0, x, /[[:space:]]+/); for (i = 1; i <= n; i++) if (x[i] != "") stop[x[i]] = 1 } next }

ARGIND == 2 {
  text = substr($0, index($0, "\t") + 1)
  n = words(text, w)
  for (i = 1; i + k - 1 <= n; i++) {
    key = join(w, i, k); if (key in seenkey) continue
    seenkey[key] = 1; nc++; need[nc] = k; cwn[nc] = k; win[nc] = 1
    for (j = 1; j <= k; j++) cw[nc, j] = w[i + j - 1]
  }
  m = clauses(text, cl)
  for (c = 1; c <= m; c++) {
    s = content(cl[c]); if (s == "" || (("p " s) in seenkey)) continue
    p = split(s, x, " "); if (p < 4) continue
    seenkey["p " s] = 1; nc++; need[nc] = 4; cwn[nc] = p
    for (j = 1; j <= p; j++) cw[nc, j] = x[j]
  }
  next
}

ARGIND == 3 { cnt[$2] = $1 + 0; next }

ARGIND == 4 {
  if (!picked) pick()
  lwords(); delete tried
  for (r in has) if (r in npost) for (q = 1; q <= npost[r]; q++) {
    c = post[r, q]
    # A window is posted under its rarest word only, so it is tried once per line, and
    # needs every word: its second rarest is tested first, as most lines fail there.
    if (c in win) { if (!(cw2[c] in has)) continue }
    else { if (c in tried) continue; tried[c] = 1 }
    got = 0; miss = cwn[c] - need[c]   # words that may be missing
    for (j = 1; j <= cwn[c]; j++) if (cw[c, j] in has) { if (++got >= need[c]) { print substr($0, 1, index($0, "\t") - 1); next } } else if (--miss < 0) break
  }
  next
}

END {
  if (mode == "words") { for (c = 1; c <= nc; c++) for (j = 1; j <= cwn[c]; j++) if (!(cw[c, j] in stop)) all[cw[c, j]] = 1; for (r in all) print r }
  if (mode == "pick") { pick(); for (r in npost) print r }
}

# Each condition's search words: a window's rarest word, a paraphrase's p - 3 rarest. A
# stop word counts as common, since it is in most prompts.
function pick(   c, j, z) {
  picked = 1
  for (c = 1; c <= nc; c++) {
    delete z; for (j = 1; j <= cwn[c]; j++) z[j] = cw[c, j]
    asort(z, z, "rarer")
    for (j = 1; j <= cwn[c]; j++) cw[c, j] = z[j]   # rarest first, so a test stops early
    cw2[c] = z[2]
    for (j = 1; j <= (c in win ? 1 : cwn[c] - 3); j++) post[z[j], ++npost[z[j]]] = c
  }
}
function often(word) { return (word in stop) ? 1e9 : cnt[word] + 0 }
function rarer(i1, v1, i2, v2) { return often(v1) != often(v2) ? often(v1) - often(v2) : length(v2) - length(v1) }

# The words of a display field, and each with a trailing s dropped as content() drops it.
function lwords(   n, x, i) {
  delete has
  n = split(substr($0, index($0, "\t") + 1), x, " ")
  for (i = 1; i <= n; i++) { has[x[i]] = 1; if (x[i] ~ /s$/ && length(x[i]) > 4) has[substr(x[i], 1, length(x[i]) - 1)] = 1 }
}

function words(text, w,   t) { t = tolower(text); gsub(/[^a-z0-9']+/, " ", t); return split(t, w, " ") }
function join(w, i, n,   s, j) { s = w[i]; for (j = 1; j < n; j++) s = s " " w[i + j]; return s }

# As wording.awk's clauses() and content().
function clauses(text, out,   t) {
  t = text
  gsub(/`[^`]*`/, " ", t); gsub(/[^[:space:]\036]*\/[^[:space:]\036]*/, " ", t)
  gsub(/[.!?;:][[:space:]]+/, "&\037", t); gsub(/\036/, "\037", t)
  gsub(/[[:space:]]+-[[:space:]]+/, "\037", t); gsub(/,[[:space:]]+but[[:space:]]+/, "\037", t)
  return split(t, out, "\037")
}
function content(text,   w, n, i, x, seen, out, m, s) {
  n = words(text, w); m = 0; delete seen
  for (i = 1; i <= n; i++) {
    x = w[i]
    if ((x in stop) || length(x) < 3 || x ~ /^[0-9]+$/) continue
    if (x ~ /s$/ && length(x) > 4) x = substr(x, 1, length(x) - 1)
    if (!(x in seen)) { seen[x] = 1; out[++m] = x }
  }
  if (!m) return ""
  asort(out); s = out[1]; for (i = 2; i <= m; i++) s = s " " out[i]
  return s
}
