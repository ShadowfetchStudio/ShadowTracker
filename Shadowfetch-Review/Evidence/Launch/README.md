# Packaged app smoke test

The local arm64 executable with SHA-256 prefix 4919ad53 was launched directly from the verified development bundle. Before each scenario a separate process checked that the application’s default profile store, usage store and home all resolved within the disposable workspace. No launch service installation was requested.

Three [paused launches](../verdict/launch.log) using a synthetic account reached the operating system’s finished-launching state after 225.0, 50.0 and 47.6 ms. A fourth [empty launch](../verdict/first-use.log) began without an application support directory and reached that state in 49.2 ms. Each ran for two more seconds, accepted graceful termination, exited with status 0, left the account list unchanged and produced no snapshot or history file. This did not instrument network traffic.

From the repository root, build debug and package the app, then run `bash Shadowfetch-Review/Evidence/Launch/run.sh` and repeat with `--empty`. The harness observes just its own child. The status gauge can appear briefly and the empty run may open onboarding. All test data goes into new scratch folders. The empty-run flag was added after the first three launches.

The operating system’s notification has approximately 10 ms polling resolution. This small sample has no matched baseline, cold cache control, visible-menu timing or responsiveness measurement. The [assistive access check](../verdict/assistive.log) returned false. No permissions were changed or requested. Neither a desktop walkthrough nor VoiceOver speech is implied.

## Signed build storage check

From the project root, use a fresh direct child of workspace scratch as WORK. Extract the signed app and compile Preflight.swift as Preflight there, using the same debug core flags as run.sh. Create a 32 MiB HFS+ disk image named STFixture in WORK. Attach it with diskutil image attach using owners, nobrowse and an explicit mount point at WORK/volume. Check that diskutil identifies it as a disk image and that its device differs from WORK.

Run `python3 -Bu Shadowfetch-Review/Evidence/Launch/storage.py "$WORK"`. It verifies the mount, uses a new home on the image, invokes the packaged helper for two synthetic Claude folders on the parent drive and launches only the extracted binary. The harness deliberately terminates its own child processes. It fills the disposable image, never the parent drive. Detach the volume before clearing the disposable image. A failed or partial run is not a pass.

## Endurance receipt

Run `python3 -B Shadowfetch-Review/Evidence/Launch/check_endurance.py "$LOG"` on Endurance.swift output. Exit 2 indicates an unfinished sequence. Malformed input and premature completion fail. Exit 0 means a completion marker followed at least 48 hours of elapsed time. Inspect the longest gap before accepting continuity, as a sleeping host can advance elapsed time without polling.
