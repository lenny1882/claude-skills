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
   The scripts in `test/manual/` run the same against the Mac and on Android
   (item 14, item 20).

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
   `chmod` works in the
   checkout; only the installed copy under `~/.claude/skills` is read-only
   from the sandbox. `start`, `watch`, `reload`, `status` and `stop` are mode
   100755 in git. `git archive` keeps the mode in the release tarball and
   `install.sh`'s `cp -r` keeps it on install; a test checks the installed scripts are
   executable and git has the bit. `SKILL.md` calls them with `bash`.

## Behaviour

6. **The watcher misses saves in the relaunch gap.** `watch.sh` exits after
   each save so the harness wakes Claude to post the screenshot; a save landing
   between the exit and the relaunch is not seen. A queue file the next run
   drains would close it.
   No queue file is needed.
   The marker persists between runs, so a save made while no watcher runs
   is newer than it, and the next run handles it at once. `watch.sh` only
   creates the marker when it is missing, and `start.sh` resets it after its
   sync. A run takes the new marker after the 0.4 s settle and before its final
   look, so a save after that look goes to the next run. A test checks that
   a save made between two runs is synced and reloaded when the next run
   starts, and that the run after that does not replay it.
   `mac-remaining.sh` (on the Mac) and `android-bridge.sh` (on the Android
   emulator, over the bridge) check the same on a real device.
   The watcher handles an edit as it starts, so `mac-errors.sh` edits a
   file and starts the watcher without touching the file again: the touch
   would be left for the next step's run.

7. **Only `lib/**/*.dart` is watched.** Assets, translation JSON, `pubspec.yaml`
   and iOS native code are neither synced nor reloaded — the last two need a
   full rebuild, not a reload, and nothing says so when they change.
   Three settings in
   `bin/lib.sh`, each a space-separated list of project paths:
   - `WATCH_DIR` (`lib`): every file is now watched, not just `*.dart`.
     Synced, then hot reload.
   - `WATCH_ASSETS` (`assets`): synced, then hot restart, because a reload
     keeps the old image in Flutter's image cache.
   - `WATCH_REBUILD` (`pubspec.yaml ios android`): not synced. Each changed
     file is printed as a `REBUILD:` line, and the one-shot mode exits 4 with
     "Commit it, then bin/start.sh --build".
   Not counted as saves: dotfiles, editor backups (`*~`, `*.swp`, `*.tmp`),
   `Pods`, `.symlinks`, `ephemeral`, `build`, `.gradle`, `.dart_tool`, `.cxx`,
   and the files `flutter pub get` regenerates. `start.sh` syncs
   `WATCH_ASSETS` with `WATCH_DIR` and leaves both out of its uncommitted-work
   check, because otherwise assets
   the watcher has synced would be refused as someone's work. Deletions are only
   synced when another file in that directory is saved.
   Tests against the stand-in: an asset save
   is synced and restarted; a `pubspec.yaml` save is not synced and exits 4; a
   code save together with an `ios/Runner` save reloads and lists the native
   file; `ios/Pods` and editor backups trigger nothing.
   `android-bridge.sh` checks on the Android emulator that
   an image swapped under `assets/fhrm.png` is hot restarted and shows in the
   next screenshot; `mac-remaining.sh` checks on the Mac that a new file
   under `assets/` reaches the Mac's checkout by rsync and the app hot
   restarts, and that a `pubspec.yaml` save exits 4
   with the Mac's copy unchanged. A file
   put back with `git checkout --` gets a new time, so `watch.sh` drops
   tracked files identical to `HEAD` from the REBUILD list, and goes on
   watching when nothing else is left.

8. **One simulator.** `DEV` picks a single device; the iPad booted alongside it
   is ignored. Reloading both would mean two `flutter run`s, so two fifos and
   two logs.
   Status: **DONE.** Every remote path is per device,
   `$RDIR/frun-<udid>.{in,log,pid}`, and `DEV=<udid>` picks one; a run per
   device, and two can run at once. Each device's run needs its own `REPO`.

9. **`start.sh` waits up to ten minutes** in ten-second SSH polls. A cold build
   is minutes, so this is right, but each poll is a fresh connection.
   Status: **OPEN.**
   The log is read on the
   Mac, every `START_POLL` seconds (2), inside one connection that lasts up to
   `START_CHUNK` seconds (120), with `TMO` raised to match for that call. So a
   ten-minute build uses five connections instead of sixty, and the app being
   up is seen within 2 s instead of 10. `START_WAIT` (600) is the whole wait,
   replacing `START_TRIES` × `START_POLL`. A connection that returns nothing is
   retried rather than read as a failure. Tests check that a short build is
   waited for in at most 2 connections and that `START_WAIT` bounds the wait.
   On the Android emulator the whole wait is one bridge call.

10. **Nothing notices when `flutter run` dies.** The log gets
    `[frun] flutter run exited`; the watcher keeps syncing into a dead app and
    the screenshots simply stop changing.
    `watch.sh` checks the run's
    PID before each reload and exits 2 with the last of the log when it has
    gone; `SKILL.md` says not to relaunch the watcher then.
    Between saves `watch.sh` checks the run
    every `WATCH_ALIVE` seconds (30 by default, 0 for never) in one round trip
    and exits 2 with the end of the log when it has gone. A failed ssh is not
    read as a dead run.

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
    Status: **PARTLY DONE.** After each reload `watch.sh` prints the log
    lines matching `Reloaded`, `reload failed/rejected`, `Error` or
    `Exception` that this reload added; the exception text itself is not
    read back.
    `reload.sh` and `watch.sh` share one
    remote script (`_key_script` in `bin/lib.sh`). It notes the log's length
    before the key, waits for flutter's answer and `RELOAD_SETTLE` (1 s) more,
    then prints everything from the first error line the key added (`EXCEPTION
    CAUGHT BY`, `Another exception was thrown`, `Unhandled Exception`,
    `: Error: `), without colour codes, up to `RELOAD_ERR_LINES` (40). A
    reload that does not compile has no
    "Reloaded" line, so the wait also ends on "Try
    again after fixing"; and `watch.sh`'s wait ends only on an error line,
    not on any "Exception" in the app's own output.
    `test/manual/mac-errors.sh` checks on the Mac that
    a save that throws in a build shows its reload line, then the
    `EXCEPTION CAUGHT BY WIDGETS LIBRARY` block with the exception's text and
    stack; a save that does not compile answers with the error, the
    source line and the caret; and the next clean save shows no error.
    Flutter writes each error line
    after a carriage return on its spinner's line, so deleting carriage
    returns would hide the compile error and the exception header behind
    "Performing hot reload...", so a carriage return inside a line is a line
    break. Colour codes are removed only together with their escape, so
    `[frun]` stays whole, in one `awk`
    that macOS's awk and gawk run alike; the "no answer" and "run has
    gone" log tails are cleaned too. A throw above `MaterialApp` is
    no test of this: the app's own error widget fails for want of a
    `Directionality`, and flutter logs a flood of lines and is slow to
    answer the reload.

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
    Still open. The ways forward:
    - *A blocking hook.* A `PreToolUse` hook on the Skill call for this skill
      reads the user's last message and stops the call, naming `maestro-drive`,
      when it asks to drive (tap, drive, test the UI, reproduce, step through)
      and says nothing about building or watching changes. No Mac round trip.
      Risk: a wrong block on a message that asks for both.
    - *A one-off block.* As `maestro-drive`'s `hooks/gate-journey-first.sh`
      does: block the first call in a session with exit 2, saying driving is
      `maestro-drive`'s, and let a repeat through. A wrong block costs one
      retry, so it needs no reading of the message.
    - *A reminder hook.* Let the call through and add a note to the context.
      Never blocks wrongly; it is more prose of the kind that does not
      prevent the mistake.
    - *Leave it.* Close the item on `start.sh`'s exit 3.
    `maestro-drive`'s description does not name this skill: it says
    "builds and installs it only when asked". `maestro-drive` item 82
    hands the fix here and changes nothing there.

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
    **HANDED TO `maestro-drive`.** 2.0 sits on `maestro-drive`
    and reuses its runners, and a physical iPhone is its `runners/ios-device`
    module (`V2-PLAN.md`, item 14). The Rosetta check, the LLDB-stall and
    port-5353 detection, and the `flutter logs` fallback belong there. Nothing
    is left to do here.
    Using what `maestro-drive` built for it is item 21.

20. **The bridge and local transports, end to end.** The check
    `test/manual/android-bridge.sh` runs 10 steps with `TRANSPORT=bridge`
    (from inside the sandbox) and again with `TRANSPORT=local` (in a
    terminal, sandbox off): a throwaway `flutter create` app, the
    `Pixel_6_Pro_API_34` emulator on this machine, then start without
    `--build`, `describe` deciding unflavoured and `lib/main.dart`, reload,
    restart, status, one save through `watch.sh` with a PNG screenshot, and
    stop with nothing left running.

    What the Android route depends on:

    - *Gradle stalls on a busy disk.* With the AVD, the Android SDK
      and the Gradle home (`GRADLE_USER_HOME`) all on
      one spinning disk, a cold-booting emulator saturates it with random
      I/O from qemu, and a cold Gradle build beside it can take many
      minutes or not finish. So the check builds first
      and boots after, and `start.sh`'s build is incremental.
      Nothing in this skill can avoid it; a user on such a disk hits the
      same wait on any first Android build beside a booting emulator.
    - *The bridge needs `maestro-drive` 2.2.1 or later.* 2.2.0 keeps
      the running helper in `/tmp/claude-<uid>/.maestro-bridge`, shared by
      every session, so any session's SessionEnd hook stops this one's
      helper, and every
      later call hangs. 2.2.1 keeps one record per
      Claude session, and the helper records its owner. The check fails
      at once, rather than hanging, if the bridge goes.
    - *A leftover install stops `start.sh`.* The emulator keeps its data
      across boots, so `start.sh` stops at "already installed";
      the check uninstalls the probe after boot and in cleanup.
    - *`reload.sh restart` waits for flutter's answer.* A fixed 4 s sleep
      is shorter than a hot restart on the emulator, and would show the previous
      reload's line. `reload.sh` and `watch.sh` count flutter's result
      lines before sending the key and wait (up to `RELOAD_TMO`, 60 s) for
      a new one, printing only that. `test/run-tests.sh` covers it with a
      fake restart that takes 5 s.

    The iOS test app cannot be the Android test bed. Its
    Android build has no product flavours (`applicationId
    com.example.app`), while `maestro-drive`'s `describe`
    decides `dev` from the iOS project, so 2.0 would pass `--flavor dev` to
    an Android build that has none. That is `maestro-drive`'s flavour rule
    (iOS evidence only), not this skill's.
    Status: **DONE.**

21. **Phone launch through `maestro-drive`'s phone
    checks.** `maestro-drive` has three Mac-side
    commands to `runners/flutter/framework.sh` as its item 176 (`ce8045f` on
    its `main`):
    - `device-check <flutter-bin>`: exit 1 naming Rosetta when Flutter's
      `iproxy` is x86_64 only and `arch -x86_64` fails.
    - `run-diagnose <flutter-run-log>`: names ROSETTA, LLDB STALL, MDNS
      BLOCKED or NO VM SERVICE; exit 1 when the log shows none.
    - `logs <udid> <flutter-bin>`: `device-check`, then `flutter logs -d`.

    Intended use: `start.sh` calls `device-check` before a phone
    launch, `run-diagnose` on `frun-<udid>.log` when the VM Service is not
    found or the LLDB line appears, and `logs` for the app's output.

    Not covered by that: a phone build
    has to be signed, and `codesign` over ssh fails with
    `errSecInternalComponent` (`maestro-drive`'s `physical-device.md`).
    `maestro-drive`'s own phone build gets round it by running in the Mac's
    GUI Terminal through `osascript` (`runners/flutter/build.sh:292`).
    `frun.py` is started over ssh, so `flutter run` on a phone would fail at
    signing before any of the three failures above.

    *Approach: build with `maestro-drive`, run over ssh.*
    `start.sh` builds the signed debug app with `maestro-drive`'s
    `runners/flutter/build.sh --device <udid> --debug --build-only`, which
    builds in the Mac's GUI Terminal, and reads its `MMARTIFACT` line.
    `frun.py` then runs `flutter run --use-application-binary <app>` over ssh,
    so the run itself never signs. Starting `frun.py` in the GUI
    Terminal through `osascript` instead would open a Terminal window per run.
    Needs from `maestro-drive`: `--device` takes `--debug`. It builds
    `flutter build ios --profile` today (`build.sh:265`), and a profile build
    cannot hot reload.
    `maestro-drive` provides it (`0c1f6b3`, `ba38e68`):
    `framework.sh build <repo> --platform ios-device --device
    <udid> --mode debug` builds `flutter build ios --debug` in the GUI
    session and prints `artifact <path>`. This route works on
    an iPhone 11 (iOS 26.5.2): the debug build with the UAT profile embedded,
    a `devicectl` install, and `flutter run -d <udid> --debug -t
    lib/main_uat.dart --use-application-binary build/ios/iphoneos/Runner.app`
    over ssh with LLDB on reaches its VM Service and `r` reloads, with
    no LLDB stall and no mDNS failure. Its other route (a `devicectl`
    launch, `framework.sh vm-url`, then `flutter attach --debug-url`) works on
    iOS 18.7.9 only: on iOS 26 a debug build will not start without a
    debugger ("Cannot create a FlutterEngine instance in debug mode without
    Flutter tooling or Xcode"), and `vm-url` exits 3 saying so.
    The Mac's `/tmp/maestro-mac` can be emptied during a run
    (`maestro-drive` item 144). That is
    `RDIR`, where this skill keeps `frun-<udid>.{in,log,pid}`; a wipe during a
    run makes `reload.sh` find no run and `watch.sh` report it gone, and
    `start.sh` recovers, since it pushes `frun.py` and the runner modules
    every time.

    The rest of the plan:
    1. `PLATFORM=ios-device` in the conf picks the phone; that runner's
       `installed-info` and `screenshot` keep the exit-3 stop and the
       watcher's screenshot working.
    2. `framework.sh device-check <flutter>` before the build; exit 1 stops
       with its text.
    3. The build and launch above.
    4. For a phone, the wait stops on "incorrect architecture", "LLDB is
       taking longer" or "VM Service was not discovered", runs
       `run-diagnose` on `frun-<udid>.log`, prints it and exits 1.
    5. `bin/logs.sh` runs `framework.sh logs`, logging to a file, for the
       app's output.
    6. An installed `maestro-drive` without these commands stops `start.sh`,
       saying to update it.
    7. `test/run-tests.sh`: stand-in `ios-device` runner and fake
       `device-check`/`run-diagnose`; a refused check stops before any
       launch; an LLDB line gives the diagnosis and exit 1; the contract check
       finds the three commands on `maestro-drive`'s `main`.
    8. `test/manual/mac-phone.sh` on the Mac with a USB iPhone:
       `device-check`, build, launch, reload, a watcher save with a phone
       screenshot, `logs.sh`, stop.
    9. `SKILL.md` phone section, README, `test/manual/README.md`.

    Blocked on: a `maestro-drive` release carrying `ce8045f`; Rosetta on
    the test Mac, which macOS updates can remove (`arch -x86_64`: "Bad
    CPU type"), which needs sudo there; and a USB iPhone on that Mac for the
    test run.
    Steps 1 to 9 are in place:
    - `start.sh` with `PLATFORM=ios-device`: checks the installed
      `maestro-drive` has the phone commands (stops saying to update it if
      not), runs `device-check` before anything changes, then after the sync
      has `maestro-drive` build the signed debug app (`framework.sh build ...
      --mode debug`, reading its `artifact` line; `DEVICE_BUILD_TIMEOUT`,
      1200 s) and installs it. `frun.py` takes `FRUN_APP_BINARY` and adds
      `--debug --use-application-binary <app>`. It prints `>>> <udid> must be
      UNLOCKED now` as the launch starts.
    - The wait, on a phone, also ends on "incorrect architecture" and "Dart VM
      Service was not discovered"; "LLDB is taking longer" gets `LLDB_GRACE`
      (180 s) and is then a stall. A run that does not come up prints
      `run-diagnose`.
    - `bin/logs.sh [seconds]`: `framework.sh logs` for `LOGS_FOR` (600) s,
      bounded on the Mac too, into `logs-<udid>.log`, with idevicesyslog's
      escaped colour codes and emoji bytes taken out. Its `pkill` pattern is
      `[i]devicesyslog`: the plain one matches the shell running it, which
      would kill the test suite.
    - `test/run-tests.sh`: 125 checks, with a stand-in `ios-device` runner and
      stand-in `device-check`, `run-diagnose`, `build` and `logs`; the contract
      check finds the four commands and `build.sh --debug` on `maestro-drive`'s
      `main`.
    `test/manual/mac-phone.sh` checks, on a phone (an iPhone 11 on iOS 26.5.2
    with a flavoured app): Rosetta; the signed
    debug build in the GUI session and the install; the launch after the build;
    a reload and a hot restart; one watcher save,
    reloaded, with a screenshot from the phone; `logs.sh` reading the app's
    `flutter:` lines and leaving nothing reading; stop. `start.sh` refuses a
    phone that carries another session's label until that session
    releases it.
    `start.sh`'s output is streamed, so the UNLOCK line reaches the log while
    the launch waits. `logs.sh` cleans the app's
    `flutter:` lines to plain text (`flutter: [ Easy Localization] [DEBUG]
    Start`).
    It needs a `maestro-drive` release carrying its item 176
    (`ce8045f`, `0c1f6b3`, `ba38e68`): `start.sh` refuses a phone without it.
    `maestro-drive` 2.3.0 (tag `v2.3.0` at `dfbdca3`)
    carries it, with its library version still 1.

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
    The bridge and local transports
    are item 20.
