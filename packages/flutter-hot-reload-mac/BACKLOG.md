# Backlog — flutter-hot-reload-mac


## Packaging

1. **No installer.** Needs `install.sh` (with `--link` for development),
   `uninstall.sh` and `manifest.sh`, to match the other packages here.
   `claude-package-kit/skill/bin/new-package.sh --name flutter-hot-reload-mac
   --kind skill --no-release` scaffolds the lot; the payload then moves into
   the generated `skill/`.
   Status: **DONE.** `install.sh` (with `--link`),
   `uninstall.sh`, `manifest.sh` and `update.sh` are in the package; it is
   installed from its release tarball at
   `<tools-dir>/flutter-hot-reload-mac`.

2. **Tests.** The parts testable without a Mac are
   conf discovery in `lib.sh`, `_pick_host`'s
   cache, the `find -newer` detection in `watch.sh`, and `frun.py`'s command
   assembly with a stubbed `subprocess`.
   `test/run-tests.sh`
   covers conf discovery, `_pick_host`'s single-host, cached and
   first-answer cases, `frun.py`'s command assembly with a fake flutter, and
   `reload.sh`, against an ssh stub.
   Every script runs end to end
   against a stand-in `maestro-drive` in local transport and a fake flutter,
   `watch.sh`'s detection included (one save → sync → reload → screenshot).

3. **Git.**
   The package lives in `claude-skills`, at
   `packages/flutter-hot-reload-mac`.

4. **A hand copy at `~/.claude/skills/flutter-hot-reload-mac`.**
   The installer replaces a hand copy at
   `~/.claude/skills/flutter-hot-reload-mac` (a test covers "installing over a
   hand copy replaces it"), and `update.sh` keeps the installed copy in step
   with releases.

5. **No execute bits** on `skill/bin/*.sh` — they cannot be set from Claude's
   Bash, so callers use `bash <script>`. An installer would fix this properly.
   `install.sh` sets execute bits only on `FILES`, which this package leaves
   empty, so the mode comes from git.

## Behaviour

6. **The watcher misses saves in the relaunch gap.** `watch.sh` exits after
   each save so the harness wakes Claude to post the screenshot; a save landing
   between the exit and the relaunch is not seen. A queue file the next run
   drains would close it.

7. **Only `lib/**/*.dart` is watched.** Assets, translation JSON, `pubspec.yaml`
   and iOS native code are neither synced nor reloaded — the last two need a
   full rebuild, not a reload, and nothing says so when they change.

8. **One simulator.** `DEV` picks a single device; the iPad booted alongside it
   is ignored. Reloading both would mean two `flutter run`s, so two fifos and
   two logs.
   Status: **DONE.** Every remote path is per device,
   `$RDIR/frun-<udid>.{in,log,pid}`, and `DEV=<udid>` picks one; a run per
   device, and two can run at once. Each device's run needs its own `REPO`.

9. **`start.sh` waits up to ten minutes** in ten-second SSH polls. A cold build
   is minutes, so this is right, but each poll is a fresh connection.
   Status: **OPEN.**

10. **Nothing notices when `flutter run` dies.** The log gets
    `[frun] flutter run exited`; the watcher keeps syncing into a dead app and
    the screenshots simply stop changing.
    `watch.sh` checks the run's
    PID before each reload and exits 2 with the last of the log when it has
    gone; `SKILL.md` says not to relaunch the watcher then.

## Wanted

11. **A `.maestro-mac.conf` block** for `FLUTTER_BIN`, `FLAVOR`, `TARGET` and
    `WATCH_DIR`, written by an `init.sh` like the maestro skill's, so the
    defaults are not silently assumed.
    Status: **PARTLY DONE.** `FLUTTER_BIN`, `FLAVOR`, `TARGET` and `WATCH_DIR`
    are read from the per-project conf, now `.maestro-drive.conf`
    (`bin/lib.sh:38`), and their defaults are listed in `SKILL.md`. No `init.sh`
    writes them.
    This skill sets none of them: the SDK, flavour and
    entry file are worked out by `maestro-drive`, whose `bin/init.sh` writes
    the conf; `WATCH_DIR` is the one setting left, defaulting to `lib`.

12. **Cropping to a region** for UI work on one widget — the whole 1206×2622
    frame is mostly chrome when the change is a banner.
    Status: **DONE**, by `maestro-drive`: its
    `bin/shot.sh --crop X,Y,W,H` and `bin/driver.sh shot` (crop to a named
    element). This skill's `shot.sh` went. `watch.sh`'s per-save screenshot is
    still the whole frame.

13. **Reading `flutter run`'s exceptions back** into the conversation rather
    than just the reload line, so a save that throws is visible immediately.
    Status: **PARTLY DONE.** After each reload `watch.sh` prints the last two
    log lines matching `Reloaded`, `reload failed/rejected`, `Error` or
    `Exception`; the exception text itself is not read back.

15. **`--flavor` goes before `-d`, so device selection works.**
    `frun.py` splices it in at `cmd[2:2]`: at `cmd[3:3]` it would land between
    `-d` and the UDID, and flutter would parse `--flavor` as the device name.

16. **Picking this skill when the request is to drive the app.**
    A request to drive the app can start hot reload instead.

    Both descriptions already say it. This skill's says it is not for driving;
    `maestro-remote-mac`'s says it does not build or launch from source. The
    cause: a request that names 'start
    driving', an app variant and a build reads as 'launch the app', and this is
    the skill that launches; running the app and driving it are not told
    apart. The trigger is a request that mentions a
    build or an environment, which is most of them.

    A description alone does not prevent this, so a hook is better than more
    prose: a rule read at the wrong moment is not a rule.

    *Approximate resolution.* A `PreToolUse` hook on this skill's entry points
    that asks whether the app is already installed on the target simulator — if
    it is, name `maestro-remote-mac` and stop. The check is cheap:
    `maestro-remote-mac`'s `bin/preflight.sh` answers it in one round trip. It
    fires at the moment of the mistake rather than at session start, which is
    the whole point. `maestro-remote-mac/src/hooks/gate-journey-first.sh` is the
    worked precedent, and that package's `ship.sh` shows how a hook ships with a
    skill.

    `maestro-remote-mac` BACKLOG item 82 is the same problem: the
    cost shows up there; the fix belongs here.
    Status: **PARTLY DONE.** Not a hook: `start.sh` stops
    with exit 3 when `APP_ID` is already installed on the device, saying
    driving is `maestro-drive`'s and rebuilding is `--build`, and `SKILL.md`
    says which to choose. It fires at the first command, not before the skill
    is picked.

17. **An empty `FLAVOR` turns the flavour off.**
    `SKILL.md` says `FLAVOR` is "empty for an unflavoured build", so
    `bin/lib.sh` defaults it with `: "${FLAVOR=dev}"` (no colon): `:=` would
    replace an empty value as well as an unset one, so an empty `FLAVOR`
    would still build with
    `--flavor dev`.

18. **`start.sh` kills every `flutter run` on the Mac, not just its own.**
    `start.sh:39` runs `pkill -f frun.py; pkill -f 'flutter_tools.snapshot run'`.
    The Mac is shared by several sessions and projects, and that pattern matches
    all of them. Two sessions launching onto one simulator each kill the
    other's app ("Termination requested by simulator host" in
    SpringBoard's log).
    The fixed paths make it worse: `bin/lib.sh:69-73` sets `/tmp/frun.py`,
    `/tmp/frun.in`, `/tmp/frun.log`, `/tmp/frun.err` and `/tmp/frun-shot.png`,
    one each per Mac (`remote/frun.py:38-39` hard-codes the fifo and log too),
    so another session's `start.sh` takes over the first's fifo and log.
    *Fix:* record the PID `frun.py` starts in a per-device state file and kill
    only that; key the fifo/log/script paths by UDID (which item 8 needs anyway).

    A pattern `pkill` in `start.sh` or `stop.sh` would match every run, and
    fixed `/tmp/frun.*` paths would be shared by every run on the Mac, so
    each run has its own state.
    There is no `pkill`: `frun.py` writes
    `$RDIR/frun-<udid>.pid` ("<frun pid> <flutter pid> <repo>"), and `stop.sh`
    and a restart kill that run only — frun.py's SIGTERM handler stops
    flutter's process group. Paths are per device. `start.sh` also refuses a
    device another session labelled today (`maestro-drive`'s `_label_guard`),
    and refuses while a 1.0 run (`/tmp/frun.py`) is live.

19. **No physical-device path.** The skill covers simulators only. A
    `flutter run --debug` on a
    USB iPhone 11 Pro (iOS 26.5.2) from a Mac (Xcode 27.2,
    macOS 27.2, Flutter 3.41.9 via fvm), to read `debugPrint` output, failed
    three ways:
    - **No Rosetta.** Flutter's bundled `artifacts/libusbmuxd/iproxy` is
      x86_64. The app built, installed and launched, then the run died with
      "Flutter failed to run .../iproxy ... built with the incorrect
      architecture". Installing Rosetta (needs sudo) fixes it.
    - **LLDB never connects.** With LLDB on: "LLDB is taking longer than
      expected to start debugging the app", then silence, although lldb
      is attached and the app running; device support for iPhone12,3 26.5.2
      is in `~/Library/Developer/Xcode/iOS DeviceSupport`.
    - **mDNS discovery fails without LLDB.** With `flutter config
      --no-enable-lldb-debugging`: "Flutter could not access the local
      network", "SocketException: Send failed (OS Error: No route to host,
      errno = 65), address = 0.0.0.0, port = 5353", then "The Dart VM Service
      was not discovered after 60 seconds", even with Local Network
      and Automation→Xcode granted to Terminal and both apps restarted.

    Release-mode `flutter run` and `devicectl device process launch --console`
    show no Dart `print`/`debugPrint` output, so neither replaces a debug run.
    `log stream` has no device option and `devicectl` has no syslog subcommand.
    `flutter logs -d <udid>` (idevicesyslog, runnable once Rosetta is in)
    streams the app's output; it is the one route that works.
    *Fix:* a physical-device mode, here or in a sibling skill: check for
    Rosetta (`arch -x86_64 /usr/bin/true`) before launching; detect the LLDB
    stall and the port-5353 `errno = 65` failure and name them; fall back to
    `flutter logs -d <udid>` for output.
    Status: **OPEN.**

20. **The bridge and local transports.** `README.md` says
    `TRANSPORT` is read; the ssh transport covers start,
    reload, watch and stop. With `TRANSPORT=bridge`,
    `PLATFORM=android`, a throwaway `flutter create` app in the scratchpad
    and the `Pixel_6_Pro_API_34` emulator on this machine, the steps are:
    app creation, emulator boot (`emulator-5554`), the `frun.py` launch and
    `flutter run -d emulator-5554 -t lib/main.dart`. The first
    Gradle `assembleDebug` can stall with nothing in the daemon's log, which stops
    once it hands its output to flutter, which shows only a spinner, and
    the daemon has no proxy settings.

    `start.sh` does not trust `installed-info`'s exit status, because the
    Android module exits 0 when the
    app is not installed. The bridge runs each request under `timeout`,
    which kills its process group, so `frun.py` is started under `setsid`
    where there is one; with `nohup` alone it would die a call or two later.

    The iOS test app cannot be the Android test bed. Its
    Android build has no product flavours (`applicationId
    com.example.app`), while `maestro-drive`'s `describe`
    decides `dev` from the iOS project, so 2.0 would pass `--flavor dev` to
    an Android build that has none. That is `maestro-drive`'s flavour rule
    (iOS evidence only), not this skill's.

    `flutter run -v` in `frun.py`'s command (or Gradle's
    `--info` through `ANDROID_*` settings) makes the build say what it waits
    on; the check script is `test/manual/android-bridge.sh`.
    Status: **OPEN.**

## Scope

14. **Rebuild as 2.0 on top of `maestro-drive`, as `rrcd` is on `rrc`.**
    The drift between this skill's copies of `maestro-drive`'s
    plumbing (then `maestro-remote-mac`) and `maestro-drive` itself.
    The review, the plan and the version check are in `V2-PLAN.md`.

    1.0.0 shares only `.maestro-drive.conf` with `maestro-drive`, and has
    fallen behind it everywhere they overlap (reviewed against `maestro-drive`
    at `4475adb`): flavour, entry file and SDK are hard-coded
    (`bin/lib.sh:55-58`) where `maestro-drive`'s `runners/flutter` derives
    them from `APP_ID` and refuses when it cannot; the conf carries two key
    sets for one setting (`FLAVOR`/`TARGET` here, `BUILD_FLAVOR`/
    `BUILD_TARGET` there); `GEM_HOME` is always set, where `maestro-drive`
    sets it only when `pod` is missing; only the SSH transport is known, so
    `TRANSPORT=local` fails with "MAC_HOST is not set"; `_pick_host`/`_ssh`
    lack the slow-wake retry, the mid-command re-pick and the `$TMO` bound,
    and `watch.sh`'s raw `ssh`/`scp`/`rsync` bypass `_ssh` entirely; the
    conf lookup lacks the session cache and `PROFILE` layering; `_dev` picks
    the first booted simulator without saying so.

    *Plan.* 2.0 sources `maestro-drive`'s `bin/lib.sh` and keeps only what
    is its own: `frun.py`'s pty and fifo, `watch.sh`, `reload.sh`,
    `status.sh`, `stop.sh`. `shot.sh` goes (`maestro-drive`'s crops and
    rotates). `start.sh` gets SDK, flavour and entry file from
    `framework.sh describe`/`variant-for-appid`, and uses per-device
    remote paths with a PID file. Install refuses without `maestro-drive`
    at the library version it needs. Closes items 8, 11, 12 and 18; hands
    19 to `maestro-drive`'s `ios-device` runner; carries 2, 5, 6, 7, 9, 10,
    13 and 16.

    *Needs from `maestro-drive` first:* a library version constant (none
    exists; `rrc-lib.sh`'s `RRC_LIB_VERSION` is the model); a
    machine-readable `describe`; `runners/flutter/vmservice.sh` reading the
    per-device log instead of `/tmp/frun.log`; its item 112's label check
    as a callable function. Closes `maestro-drive` item 93 from this side.

    *Branch handling:* `start.sh` keeps the push and
    `git checkout` on the shared `$REPO`, but refuses when another live run
    uses that `$REPO` (this skill's PID files, or a `maestro-drive` label
    from another session) or when anything is uncommitted outside
    `WATCH_DIR` and the two lock files. Two branches at once means a second
    `REPO` through a conf profile, as `maestro-drive` documents.
    2.0 builds on `maestro-drive`'s four
    changes (`2b6d703` on its `main`); the tests use a stand-in
    `maestro-drive`, and the contract checks against its `main`.
    2.0 needs
    a `maestro-drive` release first.
    The Mac refuses pushes to its checked-out branch, so `start.sh`
    pushes to `refs/remotes/fhrm/<branch>` and fast-forwards
    there, refusing when a commit has been made there.
    Every guard refuses as it should (another session's
    label, another live run on the same checkout, a live 1.0 run, uncommitted
    work, a commit made there), and two devices can run at once on two
    checkouts, each reloading and stopping on its own.
    The bridge transport is item 20.
