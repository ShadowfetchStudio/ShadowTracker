# Packaged app smoke test

## Build selection and prerequisites

Run from the repository root on macOS with Python 3 and the Swift development tools. The harnesses expect an existing writable workspace directory at `../../scratch`. Run `swift build` and confirm that `.build/debug` contains both `ShadowTrackerCore.swiftmodule` and `libShadowTrackerCore.a` before compiling Preflight and Smoke. Set `SHADOWTRACKER_DIST` to the directory containing ShadowTracker.app for run.sh. Its default is dist.

The launch, upgrade, storage and conflict checks require a strict signature verification and the exact bundle identifier `com.shadowfetch.shadowtracker`, version 1.4.0 and build 7. To replay the previous candidate, prefix the individual command with `SHADOWTRACKER_EXPECTED_BUILD=6`. This override never changes the published control, which must be 1.3.0 build 4. The checks establish build selection. Distribution still requires separate Developer ID, ticket and Gatekeeper checks.

Run `python3 -B Shadowfetch-Review/Evidence/Launch/test_verify_bundle.py` for isolated metadata tests. No executable or signing identity is needed for these fixtures.

For upgrade and rollback, run `bash Shadowfetch-Review/Evidence/Launch/upgrade.sh "$OLD_APP" "$NEW_APP"` with absolute paths to the extracted published and candidate bundles. A disposable paused profile runs under the published version, then the candidate, then the published version after restoring the backup. This checks profile preservation and the absence of usage records. Live credentials and active accounts need separate tests.

## Historical development launches

The local arm64 executable with SHA-256 prefix 4919ad53 was launched directly from the verified development bundle. Before each scenario a separate process checked that the application’s default profile store, usage store and home all resolved within the disposable workspace. No launch service installation was requested.

Three [paused launches](../verdict/launch.log) using a synthetic account reached the operating system’s finished-launching state after 225.0, 50.0 and 47.6 ms. A fourth [empty launch](../verdict/first-use.log) began without an application support directory and reached that state in 49.2 ms. Each ran for two more seconds, accepted graceful termination, exited with status 0, left the account list unchanged and produced no snapshot or history file. This did not instrument network traffic.

From the repository root, build debug and package the app, then run `bash Shadowfetch-Review/Evidence/Launch/run.sh` and repeat with `--empty`. The harness observes just its own child. The status gauge can appear briefly and the empty run may open onboarding. All test data goes into new scratch folders. The empty-run flag was added after the first three launches.

The operating system’s notification has approximately 10 ms polling resolution. This small sample has no matched baseline, cold cache control, visible-menu timing or responsiveness measurement. The [assistive access check](../verdict/assistive.log) returned false. No permissions were changed or requested. Neither a desktop walkthrough nor VoiceOver speech is implied.

## Signed build storage check

From the project root, use a fresh direct child of workspace scratch as WORK. Extract the signed app and compile Preflight.swift as Preflight there, using the same debug core flags as run.sh. Create a 32 MiB HFS+ disk image named STFixture in WORK. Attach it with diskutil image attach using owners, nobrowse and an explicit mount point at WORK/volume. Check that diskutil identifies it as a disk image and that its device differs from WORK.

Run `python3 -Bu Shadowfetch-Review/Evidence/Launch/storage.py "$WORK"`. It verifies the mount, uses a new home on the image, invokes the packaged helper for two synthetic Claude folders on the parent drive and launches only the extracted binary. The harness deliberately terminates its own child processes. It fills the disposable image, never the parent drive. Detach the volume before clearing the disposable image. A failed or partial run is not a pass.

## Endurance receipt

Run `python3 -B Shadowfetch-Review/Evidence/Launch/check_endurance.py "$LOG"` on Endurance.swift output. Exit 2 indicates an unfinished sequence. Malformed input and premature completion fail. Exit 0 means a completion marker followed at least 48 hours of elapsed time. Inspect the longest gap before accepting continuity, as a sleeping host can advance elapsed time without polling.

## Conflicting local sources and interrupted endurance

For conflicts.py use a fresh direct child of workspace scratch with Preflight and the extracted candidate app as above. No disk image is required. Run from the project root with the scratch child as the only argument. The harness starts two copies in a shared disposable home. It stops the newer copy before the first copy polls again. A changed quota at exactly the committed capture time must leave the first account intact while a later reading advances the second account. The same result must survive two reopens before a newer export replaces it.

For an endurance run place the compiled Endurance executable in a new, empty working folder. Launch supervise.py there in a separate session with standard input closed and output redirected. The wrapper exclusively creates observations.log and errors.log, records the child PID and writes exit only after the child stops. An absent exit record by itself does not prove a running process. Check the process, log freshness, completion marker and elapsed-time gaps. A host shutdown can interrupt both processes. Preserve each run separately.
