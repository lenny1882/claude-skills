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

Still untested: a real `/gsd:execute-phase` run in a session started inside a
phase worktree, where Claude Code creates the subagent worktrees itself rather
than through Bash.
