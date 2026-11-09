# phase-worktrees — backlog


---

## 1. Default the worktree root to `${project_root}/.worktrees`

The default is `<repo>/.worktrees`; a
relative `--root` is taken from the repo root. `/.worktrees/` (the root,
anchored) goes into `info/exclude` alongside `.claude/`, and only when the root
is inside the repo. `--remove` also finds a phase's worktree by its branch, so
worktrees made at the old default can still be removed. `SKILL.md` and
`README.md` give the reason for the location inside the repo.

**Problem.** A sandboxed session cannot create a worktree at the default
root.

`WT_ROOT` currently defaults to `<repo-parent>/<repo-name>-worktrees`, chosen so
that git never sees the worktrees. The Bash sandbox only permits
writes inside the repo working directory, so both steps that touch the sibling
directory fail:

    mkdir: cannot create directory
      '<repo-parent>/app-worktrees':
      Read-only file system

and, if that directory already exists:

    fatal: could not create leading directories of
      '.../app-worktrees/p2-.../.git':
      Read-only file system

The skill is therefore unusable from a sandboxed session at its default setting.
`--root .worktrees` works.

Make `${project_root}/.worktrees` the default.

Two things the change has to carry with it:

- **Ignore the root.** The script appends `.claude/` to `.git/info/exclude` and
  nothing else. With the root inside the repo, `git status` in the main checkout
  lists the whole worktree as untracked, unless `.worktrees/` is added to
  `info/exclude` by hand. The script should do it, in the same place and the same
  way it does `.claude/`.
- **Say what it costs.** SKILL.md's stated reason for the current location is
  "outside the repo so git never sees them". Replace that line rather than
  leaving it contradicting the code.

**Open question.** GSD's `/gsd:execute-phase` creates
subagent worktrees under `<worktree>/.claude/worktrees/`. With the phase worktree
inside the repo, those nest two levels deep in the working directory. Untested
whether the sandbox's read-only remount of `.claude/skills`, `.claude/hooks` and
`.claude/commands` in the main checkout extends to a nested `.claude/` and blocks
them.

**Sandbox behaviour (Bash tool):**

- `git worktree add` into `.worktrees/` from the main checkout works, and so
  does a nested `git worktree add` into `.worktrees/<wt>/.claude/worktrees/`.
- The sandbox's read-only mounts are exact paths under the session's own
  working directory (`<cwd>/.claude/skills`, `<cwd>/.claude/hooks`, parts of
  `<cwd>/.git`), read from `/proc/self/mountinfo`. A nested `.claude/skills`,
  `.claude/hooks` and `.claude/commands` in a repo inside the working
  directory are writable.
- `<cwd>/.claude/worktrees` is writable, though `.claude` itself is listed as
  a read-only mount. That is where a session started in a phase worktree puts
  its subagent worktrees.
- `.git/info/exclude` is writable.
- With `.worktrees/` not excluded, `git status` lists it as untracked.

**How `/gsd:execute-phase` behaves in a phase worktree** (two plans in wave 1,
`workflow.use_worktrees: true`):

- **Plans run as background subagents**
  with `isolation="worktree"`, dispatched in separate messages, so a plan
  can commit before the next agent starts; overlap between agents is
  measured by item 2's probes instead.
  Each agent makes its commits on a `worktree-agent-<id>` branch, and the orchestrator
  merges them into the phase branch, which ends ahead of
  `main`. `main` does not move.
- **Where the subagent worktrees go:** `<repo>/.claude/worktrees/agent-<id>`,
  in the main checkout, not `<phase worktree>/.claude/worktrees/`. Claude Code
  roots them at the main checkout. Agent worktrees under the main checkout
  are normal, not a symptom of a symlinked `.claude`.
- **When the session ends,** GSD deletes both
  `worktree-agent-<id>` branches and their directories, but `git worktree
  list` still shows both as detached at `0000000` until `git worktree prune`.
  The phase worktree has `.planning/config.json` modified (GSD adds
  `"_auto_chain_active": false` and a final newline) and an untracked
  `.planning/HANDOFF.json` for `/gsd:resume-work`. The main checkout is
  clean. None of this is phase-worktrees' doing, but `--remove` hits it:
  without `--force` it refuses a worktree holding those two files.

Item 2 covers three related behaviours outside this item.

## 2. Agent worktrees under execute-phase

These apply to `/gsd:execute-phase` in a session started inside a phase
worktree.

- **Which commit the agents fork from: the phase
  branch.** An agent worktree holds the phase branch's commits, which
  survive the merges, even with a symlinked `.claude`;
  and `main` does not move.
- **Whether `.claude/` needs copying: it does not,
  for agent worktrees.** Copied or symlinked, `.claude` makes no difference
  to them: agent worktrees are created and a wave's plans run in parallel
  either way, with the phase branch one commit ahead of `main`:

  | | copied `.claude/` | symlink to main's |
  |---|---|---|
  | plans overlap | yes | yes |
  | agent worktrees in | main checkout's `.claude/worktrees/` | the same |
  | forked from | the phase branch | the phase branch |
  | `main` moved | no | no |

  Claude Code creates the agent worktrees itself, outside the Bash sandbox,
  and roots them at the main checkout either way, so the symlink changes
  nothing there. The script
  symlinks `.claude` to the main checkout's, so permission approvals carry
  between worktrees, and copies only when the repo tracks anything under
  `.claude/` (a symlink there makes git see the tracked files as deleted).
  `git worktree remove` unlinks the symlink and leaves the main checkout's
  `.claude` alone, with and without `--force` (as of git 2.25.1). Known
  cost: several phase sessions write one `settings.local.json`; two approvals
  at the same moment could lose one.
- **`--remove` and GSD's own leftovers.**
  `real_changes` leaves an untracked `.planning/HANDOFF.json` and a
  `config.json` that differs only in `_auto_chain_active` or formatting out of
  the count; with only those present, `--remove` says it is discarding them and
  removes the worktree. A phase worktree that GSD has run in holds
  a modified `.planning/config.json` (GSD adds `"_auto_chain_active": false`
  and a final newline) and an untracked `.planning/HANDOFF.json`. `--remove`
  would otherwise count those as uncommitted work and refuse without `--force`,
  `--force` also discards real work.
