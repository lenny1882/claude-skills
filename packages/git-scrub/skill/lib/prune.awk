# C7.7: drops empty commits from a `git fast-export` stream of the rewritten history, for
# `git fast-import --force`. Run with LC_ALL=C, so lengths are bytes.
#
# A commit with a parent, no merge parent and no file change has the same tree as its
# parent: it is dropped, every later reference to its mark points at its parent, and its
# ref is reset to its parent, so a branch whose tip was dropped keeps its place. Root
# commits and merges are kept.

function target(m) { while (m in alias) m = alias[m]; return m }

function readdata(n,   got, d, L, need, rest) {
  got = 0; d = ""; pending = ""
  if (n == 0) return ""
  while ((getline L) > 0) {
    need = n - got
    if (length(L) + 1 <= need) { d = d L "\n"; got += length(L) + 1; if (got == n) return d; continue }
    d = d substr(L, 1, need); rest = substr(L, need + 1)
    if (rest != "") pending = rest
    return d
  }
  return d
}

function out(s) { if (inc) buf = buf s; else printf "%s", s }

function finish() {
  if (!inc) return
  inc = 0
  if (from != "" && !merges && !changes && mark != "") {
    alias[mark] = from
    printf "reset %s\nfrom %s\n\n", ref, from
  } else printf "%s", buf
  buf = ""
}

function handle(line,   n, d, w) {
  if (line ~ /^(blob|commit |tag |reset |feature |option |done$|progress )/) {
    finish()
    if (line ~ /^commit /) { inc = 1; buf = ""; ref = substr(line, 8); mark = from = ""; merges = changes = 0 }
    out(line "\n"); return
  }
  if (line ~ /^data [0-9]+$/) {
    n = substr(line, 6) + 0; d = readdata(n)
    out(line "\n" d)
    if (pending != "") { w = pending; pending = ""; handle(w) }
    return
  }
  if (inc && line == "") { out("\n"); finish(); return }
  if (line ~ /^mark :[0-9]+$/) { if (inc) mark = substr(line, 6); out(line "\n"); return }
  if (line ~ /^from :[0-9]+$/) { w = target(substr(line, 6)); if (inc) from = w; out("from " w "\n"); return }
  if (line ~ /^merge :[0-9]+$/) { merges++; out("merge " target(substr(line, 7)) "\n"); return }
  if (inc && line ~ /^(M|D|C|R) |^deleteall$/) changes++
  out(line "\n")
}

{ handle($0) }
END { finish() }
