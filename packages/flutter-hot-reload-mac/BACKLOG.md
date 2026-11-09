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
   Status: **OPEN.**

9. **`start.sh` waits up to ten minutes** in ten-second SSH polls. A cold build
   is minutes, so this is right, but each poll is a fresh connection.
   Status: **OPEN.**

10. **Nothing notices when `flutter run` dies.** The log gets
    `[frun] flutter run exited`; the watcher keeps syncing into a dead app and
    the screenshots simply stop changing.
    Status: **OPEN.** `start.sh` checks the log for `exited` only while waiting
    for the launch; `watch.sh` never checks.

## Wanted

11. **A `.maestro-mac.conf` block** for `FLUTTER_BIN`, `FLAVOR`, `TARGET` and
    `WATCH_DIR`, written by an `init.sh` like the maestro skill's, so the
    defaults are not silently assumed.
    Status: **PARTLY DONE.** `FLUTTER_BIN`, `FLAVOR`, `TARGET` and `WATCH_DIR`
    are read from the per-project conf, now `.maestro-drive.conf`
    (`bin/lib.sh:38`), and their defaults are listed in `SKILL.md`. No `init.sh`
    writes them.

12. **Cropping to a region** for UI work on one widget — the whole 1206×2622
    frame is mostly chrome when the change is a banner.
    Status: **OPEN.**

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
    Status: **OPEN.**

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

## Scope

14. **Plumbing this skill shares with `maestro-remote-mac`.**
    `skill/bin/lib.sh`'s `_find_conf` is a
    byte-for-byte copy of `maestro-remote-mac/src/bin/config.sh`'s (13 lines,
    only the package name in the error message differs). Past that they've
    diverged: this skill's `_pick_host`/`_ssh` are an earlier draft of logic
    `maestro-remote-mac/src/bin/lib.sh` has since grown past — no retry on a
    slow wake, no re-picking after a stale connection dies mid-command, no
    `_macip`, no `REMOTE_ENV` for a non-interactive shell's missing PATH — so
    this skill isn't sharing that plumbing, it's frozen behind it. Work out
    whether the conf lookup should be the one place that's actually shared, and
    whether the SSH/host-picking layer should be dropped in favour of calling
    into `maestro-remote-mac` rather than maintaining a second, drifting copy.
    Status: **OPEN.**
