# Packaged app smoke test

The local arm64 executable with SHA-256 prefix 4919ad53 was launched directly from the verified development bundle. Before each scenario a separate process checked that the application’s default profile store, usage store and home all resolved within the disposable workspace. No launch service installation was requested.

Three [paused launches](../verdict/launch.log) using a synthetic account reached the operating system’s finished-launching state after 225.0, 50.0 and 47.6 ms. A fourth [empty launch](../verdict/first-use.log) began without an application support directory and reached that state in 49.2 ms. Each ran for two more seconds, accepted graceful termination, exited with status 0, left the account list unchanged and produced no snapshot or history file. This did not instrument network traffic.

From the repository root, build debug and package the app, then run `bash Shadowfetch-Review/Evidence/Launch/run.sh` and repeat with `--empty`. The harness observes just its own child. The status gauge can appear briefly and the empty run may open onboarding. All test data goes into new scratch folders. The empty-run flag was added after the first three launches.

The operating system’s notification has approximately 10 ms polling resolution. This small sample has no matched baseline, cold cache control, visible-menu timing or responsiveness measurement. The [assistive access check](../verdict/assistive.log) returned false. No permissions were changed or requested. Neither a desktop walkthrough nor VoiceOver speech is implied.
