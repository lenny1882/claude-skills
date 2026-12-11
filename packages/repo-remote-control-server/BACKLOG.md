# repo-remote-control-server — backlog

Further open items are in
`DESIGN.md`, under "Still open".

---

## 1. Servers' sessions get the user's login-shell PATH

**Problem.** A unit that sets
`Environment=PATH=%h/.local/bin:/usr/local/bin:/usr/bin:/bin`, so that a
server's sessions can run `rrcd` by name. systemd can't
expand `$PATH` in `Environment=`, so the line replaces the user manager's
PATH: `/usr/sbin`, `/sbin` and `/snap/bin` go, and nothing from `~/.profile`
or `~/.bashrc` reaches a server. The servers' sessions miss nvm's `node`,
SDKs, asdf shims and the rest, as does everything they start, such as
`rrc session` sessions, which inherit the caller's PATH, and
`rrcd start` servers. Only a `claude` run from a terminal, and the
`rrc` sessions it opens, get the full PATH.

A provisioning script can cover this with a
drop-in (`rrc-server@.service.d/50-path.conf`) naming
`~/.nvm/current/bin` as well, so there the servers get Node and nothing else.

**The change.** `rrcd serve` runs `bash -l -i` once at each server start and
takes its PATH, with `~/.local/bin` put first; the unit's `Environment=PATH=`
line goes, so the shell starts from the manager's PATH, which has the system
directories. `-l` reads `~/.profile` (which on Ubuntu runs `~/.bashrc` and
adds `~/.local/bin`); `-i` gets past `.bashrc`'s return for shells that aren't
interactive. Works the same for a `.bashrc` with installers' lines inline and
for one that sources split files (`~/.bashrc_*`).
The shell runs with no terminal, its output thrown away, the PATH written to
a file, and a time limit; if it fails, the server keeps the manager's PATH
with `~/.local/bin` first. Cost: the user's whole `.bashrc` runs at every
server start, including the 30-second retries while a folder is refused;
loading nvm is about half a second.

**Release and checks:**

1. Release with `/release repo-remote-control-server`; the tag is
   listed in `versions.txt`. Push tags one at a time:
   GitHub creates no push events, so no workflow runs, when
   more than three tags are pushed at once.
2. Docker checks, on Ubuntu
   24.04: `confirm.sh sandbox-rrc`, `integration.sh --app`, and a check of a
   running server's `/proc/<pid>/environ`:
   `~/.local/bin` first, a line added below `.bashrc`'s interactive check
   present, `/usr/sbin` present, `rrcd` runnable by name. `rrcd serve` keeps
   each directory on the PATH once, so `~/.local/bin` is not repeated;
   the same check covers that.
3. What a setup that adds the PATH drop-in changes:
   - Remove `setup.sh`'s `server-path` step (`body_server_path`,
     `scripts/setup.sh:926`) and delete `50-path.conf` on boxes that have it.
     Left in place it sets the starting PATH to its own short list, so
     servers lose `/usr/sbin` and `/sbin`; and its `~/.nvm/current/bin` is no
     longer needed, since the login shell loads nvm's default.
   - Change the check at `scripts/ad-user-access-test.sh:559`, which looks for
     the drop-in's exact line. The one at line 863, which reads a running
     server's `/proc/<pid>/environ`, is what shows what a session gets.
   - Cache settings in `~/.profile` would now reach server sessions directly;
     `body_claude_settings` copies them into Claude's settings because they
     do not otherwise (`setup.sh:868`); the copy is optional now.
   - The orchestrator's unit (`setup.sh:1119`) runs `claude` through
     tmux, not `rrcd serve`, so it keeps its own PATH line.
   - An SDK added later needs only an export in the box's `~/.bashrc` or
     `~/.profile`, then `rrcd restart-all`.


## 2. Servers and sessions run under a chosen login

Covers repo-remote-control-session too: the shared parts are in its
`lib/rrc-lib.sh`.

**Problem.** Both packages assume one login, in `~/.claude` and
`~/.claude.json`. A machine can run several: each login is a config folder,
`~/.claude-<name>`, picked with `CLAUDE_CONFIG_DIR`, and keeps its own
`.claude.json` there. `~/.claude` then holds only the files every login shares,
and nobody signs in to it (claude-sync's `docs/multi-login.md`). Remote Control
belongs to the account that starts it, so a server or session has to run under
a login, and today neither can be told which:

- Trust goes into `CLAUDE_JSON=${RRC_CLAUDE_JSON:-$HOME/.claude.json}`
  (`rrc-lib.sh:33`). With `CLAUDE_CONFIG_DIR` set, Claude reads
  `$CLAUDE_CONFIG_DIR/.claude.json` instead, so the repo stays untrusted and
  the start waits out `WAIT` on "Workspace not trusted".
- `rrc-server@.service` runs `rrcd serve` with no `CLAUDE_CONFIG_DIR`, so
  every server runs as `~/.claude` itself: signed in to the shared folder, or
  not signed in at all.
- `rrc session` inherits the caller's environment, so a session started from a
  login's Claude gets that login's `CLAUDE_CONFIG_DIR`; only its trust write
  goes to the wrong file.
- State is keyed by repo alone (`repos/<inst>.env`, `sessions/<inst>.pid`,
  `logs/`), so two logins serving one repo would share an env file, a pid file
  and a log.

**The change.**

1. `rrc-lib.sh`: `CLAUDE_JSON` defaults to `$CLAUDE_CONFIG_DIR/.claude.json`
   when the variable is set, else `~/.claude.json`. The lock stays in
   `$CLAUDE_DIR`, the shared folder, so it covers every login's file.
2. `rrcd start --login <name>` (default: the caller's `CLAUDE_CONFIG_DIR`, so
   `rrcd start` from a login's Claude needs no option) records
   `RRC_CONFIG_DIR` in the repo's env file, and `rrcd serve` exports it as
   `CLAUDE_CONFIG_DIR` before starting `claude remote-control`. No login
   recorded and none in the environment: start as today, with `~/.claude`.
3. Key state by login and repo: `repos/<login>/<inst>.env`,
   `sessions/<login>/<inst>.pid`, `logs/<login>/`, and the unit instance name
   with it. Existing files, which have no login, stay where they are and are
   read as "no login" until the server is started again with `--login`.
4. `rrcd list` and `rrc list` show each server's or session's login.
5. Pass the login's settings. Settings that differ per login are in
   `~/.claude/login-settings/<login>.json`, in the shared folder, and a login's
   launcher (`~/.local/bin/claude-<login>`) passes that file with `claude --settings`; there is no environment
   variable for it, so a server or session gets it only if it is passed.
   `claude remote-control` takes its own `--settings <file>` for the sessions
   it starts. With a login recorded and its file present, `rrcd serve` adds
   `--settings <that file>` to `claude remote-control`, and so does
   `rrc session`. From `claude remote-control --help` (Claude Code 2.1.345):
   - The file is read once, at start: after it changes, no session starts until
     the server restarts. `rrcd` notices a change to the file (its mtime,
     checked by `rrcd list` and the update watcher) and says to run
     `rrcd restart`, or restarts it itself the way it does after a Claude
     update.
   - With `--settings`, sessions started from a project no longer get
     auto-compact, or auto mode ahead of the machine's own settings, which
     Remote Control otherwise turns on for them. A login's file used here has
     to set those itself; `rrcd start` warns when the file sets neither.
   - The help says to keep the file where sessions can't write. The shared
     folder is writable by sessions, as its `settings.json` already is; that
     is accepted.

6. Refuse, with a clear message, to start in a repo where another login's
   session or server is live. With `projects/` shared between logins, every
   login reads the project's `bridge-pointer.json`, and Remote Control resumes
   the session recorded there; `clearPointer` (`rrc:111`) keeps a pointer that a
   live process holds, so a second login's start would try to resume the first
   login's session and fail. Name the login holding it, and how to stop it.

**Open.** Whether Remote Control refuses a folder that another account is
already serving ("already served" is seen today for one account, after a
restart), and whether the environment names clash in the app when two
accounts serve one repo.
