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

