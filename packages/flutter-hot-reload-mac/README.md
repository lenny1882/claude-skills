# flutter-hot-reload-mac

Edit Flutter code here, see it on the iOS simulator on the Mac. Each save is
rsynced to the Mac's checkout, hot reloaded into the running app, and comes
back as a screenshot in the conversation.


Part of [claude-skills](https://github.com/lenny1882/claude-skills), which holds several packages
that are each versioned, released and installed on their own.

## Status

Built on `maestro-drive`, as `rrcd` is built on
`rrc`: `skill/bin/lib.sh` sources `maestro-drive`'s `bin/lib.sh` and keeps only
what is this skill's own. The reasons and the plan are in `V2-PLAN.md`; 1.0's
drift from `maestro-drive` is BACKLOG item 14.

It also covers execute bits (BACKLOG item 5), saves
between watcher runs (6), assets and rebuild-only files (7), fewer polls in
`start.sh` (9), a dead run noticed between saves (10), errors read back (13),
and a physical iPhone (21). Each has run on real devices; see "Verified".

It needs a `maestro-drive` whose `bin/lib.sh` sets
`MAESTRO_DRIVE_LIB_VERSION=1`. That is `maestro-drive` 2.2.0 and later;
2.1.1 and earlier have no library version, and this refuses them. A physical
iPhone (`PLATFORM=ios-device`) needs `maestro-drive` 2.3.0 or later, which has
its phone commands; `start.sh` refuses a phone with an older one.

The scripts in `skill/bin/` carry an execute bit (BACKLOG item 5);
SKILL.md still calls them with `bash`.

## What is in it

| | |
|---|---|
| `skill/SKILL.md` | the settings, what to do when `start.sh` stops, the watch-loop protocol, and the five things that cost a day |
| `skill/bin/lib.sh` | loads `maestro-drive` and checks its library version; this skill's settings, per-device paths, the sync |
| `skill/bin/start.sh` | the guards, then push the branch, check it out, sync, launch, wait for the app |
| `skill/bin/watch.sh` | one save → sync → reload (restart for an asset) → screenshot → exit (`--loop` to stay up); a save made between two runs is handled by the next; exits 4 listing changes only a rebuild applies, 2 when the run has gone |
| `skill/bin/reload.sh` | `r` / `restart` / `q` by hand; shows flutter's answer and any error the key threw |
| `skill/bin/status.sh` | the Mac checkout's branch, and every run: device, checkout, last reloads |
| `skill/bin/logs.sh` | a phone only: the app's `flutter: ` lines from the phone's syslog, through `maestro-drive`'s `logs`, to a file, for a set time |
| `skill/bin/stop.sh` | stop this device's run, flutter included, and clear its files |
| `skill/remote/frun.py` | the pty supervisor that makes hot reload reachable at all |

There is no `shot.sh`: `maestro-drive`'s `bin/shot.sh` and `bin/driver.sh shot`
crop, rotate and scale.

## What it uses from maestro-drive

Sourced from `$FHRM_MAESTRO_DRIVE`, or `~/.claude/skills/maestro-drive`, never
`PATH`:

- **Functions** (`MD_USES_FUNCS` in `skill/bin/lib.sh`), covered by the
  library version: `_pick_host`, `_ssh`, `_push`, `_pull`, `_dev`,
  `_label_guard`, `_fs_shared`, `_where`.
- **Variables** (`MD_USES_VARS`), which the library version does not cover:
  `MAESTRO_DRIVE_CONF_FOUND`, `PROJECT_DIR`, `TRANSPORT`, `MAC_HOST`, `REPO`,
  `APP_ID`, `DEV`, `RDIR`, `RMODS`, `LDIR`, `SSH_OPTS`, `PLATFORM_SH`,
  `FRAMEWORK_SH`. `test/run-tests.sh` checks a `maestro-drive` checkout still
  sets each one.
- **Runner modules**, copied to the Mac by `start.sh` from
  `maestro-drive`'s `runners/flutter/` and `runners/<platform>/`:
  `framework.sh describe <repo> <app-id> --env`, `build.sh --detect --env` with
  `--flavor`/`--target` when `BUILD_FLAVOR`/`BUILD_TARGET` are set (`build.sh`
  is that module's own file, not the runner contract), and `platform.sh
  installed-info` and `screenshot`.

## Configuration

There is no config file of its own. The project's `.maestro-drive.conf` is read
by `maestro-drive`'s loader, so it needs what `maestro-drive` needs over ssh —
`MAC_HOST`, `MAC_FQDN`, `APP_ID`, `REPO` — and `PROFILE` and `TRANSPORT` are read
here too. This skill adds `WATCH_DIR` (default `lib`), `WATCH_ASSETS` (default `assets`)
and `WATCH_REBUILD` (default `pubspec.yaml ios android`). Flavour and entry file
are `maestro-drive`'s `BUILD_FLAVOR` and `BUILD_TARGET`; 1.0's `FLAVOR` and
`TARGET` are read with a warning, and `FLUTTER_BIN` is ignored.

## Install

Needs `curl`, `tar` and `jq`, and `maestro-drive` installed first: the
installer's probe fails without it, or with a library version this was not
written against. From the newest release:

    v=$(curl -fsSL https://raw.githubusercontent.com/lenny1882/claude-skills/versions/versions.txt | awk '$1=="flutter-hot-reload-mac" {print $2}')
    curl -fsSL "https://github.com/lenny1882/claude-skills/releases/download/flutter-hot-reload-mac-v$v/flutter-hot-reload-mac.tar.gz" | tar -xz
    cd flutter-hot-reload-mac && ./install.sh

These lines never change between versions: `versions.txt` names the newest
stable release, and only once its tarball is uploaded. To pin a version,
download `.../releases/download/flutter-hot-reload-mac-vX.Y.Z/flutter-hot-reload-mac.tar.gz` instead.

Or from a clone of the whole repo:

    git clone https://github.com/lenny1882/claude-skills && cd claude-skills/packages/flutter-hot-reload-mac
    ./install.sh              # install
    ./install.sh --link       # or symlink, so edits in the checkout are live
    ./install.sh --dry-run    # show the settings change, write nothing
    ./install.sh --yes        # no prompts

Re-running the installer is safe and is how you upgrade. It replaces whatever
is at `~/.claude/skills/flutter-hot-reload-mac` and keeps no copy of it.

Skills need no `settings.json` entry — Claude Code reads anything under
`skills/` at startup, so restart before using it.

## Trying it from here

```sh
cd path/to/your-flutter-app
bash ~/claude-skills/packages/flutter-hot-reload-mac/skill/bin/status.sh
bash ~/claude-skills/packages/flutter-hot-reload-mac/skill/bin/start.sh
```

The scripts find the project from `$PWD`, so they work from a source checkout
without being installed.

## Verified

The checks in `test/manual/` run against a real Mac and device:

- **Start**: `start.sh --build` pushes the branch, moves the Mac checkout onto it,
  syncs `lib/` and launches; `describe --env` gives the flavour and entry file
- **Reload**: `reload.sh` and `reload.sh restart` each show only their own line;
  `status.sh` names the device, the checkout and the branch, under the Mac's zsh
- **Watch**: one save through `watch.sh` syncs, reloads and fetches a screenshot,
  then exits 0
- **Stop**: `stop.sh` stops frun.py and flutter; a second stop says nothing is
  running

`start.sh` handles a restart on the branch the Mac already has
checked out, where a plain push fails (`receive.denyCurrentBranch` is unset there, so
git refuses), and checks a PID file exists before reading it, as zsh prints
an error for one not yet written. `test/run-tests.sh` covers both, against a stand-in
`maestro-drive` in local transport and a fake `flutter`, plus checks that the
real `maestro-drive` `main` sets the library version and every function and
variable listed above. The manual checks also cover:

- **The guards**: `start.sh --build` refuses, with the expected
  message and before any build, for another session's label on the device
  today, another live run on the same checkout (a pid file pointing at a live
  process), a live 1.0 run (a process named `/tmp/frun.py`), an uncommitted
  `README.md` in the Mac checkout, and a commit made on the Mac. Each set-up
  is undone afterwards.
- **Two devices at once**: the iPhone 16 Pro on the project's
  checkout and an iPhone 16 on a second checkout
  cloned to a second directory (a cold build), with `REPO`
  and `DEV` exported. `status.sh` shows both alive, each from its own
  checkout; each reloads through its own fifo; stopping the
  first leaves the second running. The check then stops both, deletes the
  clone and shuts the second simulator down.
- **The rest**: a new
  local commit fast-forwards the branch the Mac has checked out, and the app
  comes up; one save goes through `watch.sh` with its PID-file
  read and a screenshot; `watch.sh` exits 2 with the end of the log
  when the run is stopped under it; a `PROFILE` overlay's values reach this
  skill, and a missing profile stops it. The check puts the Mac's branch back
  where it was.

**Android on the local machine**: `TRANSPORT=bridge` from inside the
sandbox and `TRANSPORT=local` from a terminal: a `flutter
create` app on the `Pixel_6_Pro_API_34` emulator comes up without `--build`,
`describe` decides unflavoured and
`lib/main.dart`, then reload, restart, status,
one save through `watch.sh` with a screenshot, and stop. The first Gradle
build there needs the disk to itself: beside a cold-booting emulator on the
same spinning disk it runs many times slower than alone. The bridge needs
`maestro-drive` 2.2.1 or later; in 2.2.0 any session's end stops another
session's bridge.

**Reload answers**: `reload.sh` and `watch.sh` wait for flutter's answer;
`mac-remaining.sh` checks the
fast-forward, a reload and a hot restart each showing only
its own line, one watcher save with a screenshot, the watcher's exit 2, and
`PROFILE`.

**Errors and a dead run** (BACKLOG items 10 and 13), against the Mac and
the iPhone 16 Pro simulator:
`mac-errors.sh`: a save that throws in a build
shows its reload line, then flutter's `EXCEPTION CAUGHT BY WIDGETS
LIBRARY` header, the exception's text and its stack; a save that does not
compile answers with the error, the source line and the caret; the
next clean save shows no error; flutter killed with no save makes the
watcher exit 2 within seconds. The log cleaning this needs is BACKLOG
item 13.

**Items 5, 6, 7 and 9**, against
the Mac and the iPhone 16 Pro simulator, and on this machine against the
`Pixel_6_Pro_API_34` emulator over the bridge: `mac-remaining.sh` checks
that `start.sh` reports "up after", a save made between two watcher runs is handled
when the next starts, an asset is rsynced and hot restarted, and a `pubspec.yaml` save
exits 4 with the Mac's copy untouched; `android-bridge.sh` checks the same
on Android, with
a red asset replaced by a blue one, hot restarted, the screenshot showing
blue. `watch.sh` does not list a file put back
to `HEAD` with `git checkout` as a REBUILD.

**On a phone** (BACKLOG item 21), against
an iPhone plugged into the Mac, with `maestro-drive`'s phone commands:
`mac-phone.sh` checks `maestro-drive`'s signed debug build and install, the
app coming up, a reload, a hot restart, a watcher save reloaded
with the phone's screenshot, and `flutter:` lines from `logs.sh`.

The scripts behind every check above are in `test/manual/`.


## Update

    ./update.sh            check, ask, upgrade, reinstall
    ./update.sh --check    report what is available and stop

Reads this package's line in `versions.txt`, so pre-releases, and releases of
the other packages in the repo, are never offered. Works from a downloaded
tarball as well as a clone — no git needed.

## Uninstall

    ./uninstall.sh                 ask before editing settings.json
    ./uninstall.sh --keep-settings leave settings.json alone

## Tests

    ./test/run-tests.sh

Logs to `$TMPDIR/flutter-hot-reload-mac-tests.log`. Checks the real
`maestro-drive` at `$MD_SRC` (default: its checkout beside this repo) on
`$MD_REF` (default `main`), and skips that section when there is none.
Redirects `HOME` and `CLAUDE_DIR` into a temp directory, so your real config is
never touched. `./test/run-tests.sh` at the repo root runs every package's.

## Releasing

`/release flutter-hot-reload-mac` at the repo root — bump `packages/flutter-hot-reload-mac/VERSION` on `main`,
move `release/flutter-hot-reload-mac-vX.x` onto it, tag `flutter-hot-reload-mac-vX.Y.Z` there. The tag is what
publishes it. The release carries what `PAYLOAD` lists, and nothing else in
this directory.
