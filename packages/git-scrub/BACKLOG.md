# git-scrub — backlog

Open items. Finished items, with their tests and the faults each test fails against, are
in `BACKLOG-DONE.md`. Requirements are in `REQUIREMENTS.md`; an item here that blocks a
requirement says which.

---

## 35. The rewrite in the differential test — **OPEN** for D3

D3 compares the commit checks only. It also compares `rewrite` against the public repo's
history rewrites, from a copy of its history before them. No backup bundle of that history
is kept, so this runs only from the pre-rewrite commits in the public repo's reflog, while it
holds them.
