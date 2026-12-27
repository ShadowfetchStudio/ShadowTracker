# Offline editor and preview routing

The [recorded run](run.log) at `544ba1d` passed 40 assertions. A separate negative control deliberately redirected B to A’s open editor in a generated scratch copy. The runner required that copy to fail specifically at the requested profile ID check. Both runs together took 1.30 seconds including compilation.

Two Codex accounts shared the label Studio. The controller requested distinct windows for A, B and Add. Reopening A or Add selected its original window and preserved the simulated draft. Sign-in callbacks attached to the correct parents. Cancelling A, closing a fresh A, then cancelling Add all left B intact. The save callback dismissed B alone. The stored account list stayed unchanged.

The production Combine observer closed discovery and pending sign-in on preview entry. Preview blocked new editor, authorization and discovery requests. The extracted Scan Again condition disabled the action, and directly invoking the extracted scan task in preview left the stub count at one. Discovery reopened after preview ended.

The [2ced119 run](../close/windows.log) adds nine assertions. A held synthetic scan completed after cancellation with both a success and an error. A held result also arrived after entering preview. All 49 checks passed. Three deliberate scratch mutations misrouted an editor, removed the cancellation guard or removed the preview guard. The checks rejected all three mutations.

In the [9332820 run](../finish/windows.log), all 66 checks passed and the same three mutations were detected. Two prior drafts retained their destinations when profiles moved and privacy changed. Paused private windows used distinct row numbers.

The [extended fixture on 9332820](before-preview.log) reproduced both ST-61 collisions before the first new failed assertion. Two dirty Codex editors received identical names after a privacy change in Preview. An active account literally named “Work · Paused · Row 3” also matched the paused Work editor in row 3. The [isolated correction](after-preview.log) passed 81/81 checks and detected all three intentional mutations. The test waited for queued observer updates without reopening the windows. The two editors kept their distinct account numbers and draft text through Preview and retained their correct IDs through reordering. Removing both accounts hid their names without merging the drafts.

Both runs used the same harness and synthetic inputs. The correction was built on the 9332820 export with just the editor-title change and public access to the existing dashboard title formatter. The archive hashes in these logs belong to those isolated builds. The simulated save callback confirms routing only. Verifying a real editor save after reordering requires the editor and persistence path.

## Reproduction and limits

From the project root with the debug core built, run `python3 -B Shadowfetch-Review/Evidence/Windows/run.py`. The [runner](run.py) hashes the inputs and generates a disposable Swift file from the [test template](Routing.swift.in), the current controller’s window registries, observer, routing and close handlers, and the discovery view’s scan task and disabled expression. It replaces the window type with a recording double. View doubles hold the callbacks. Presentation records its requested target and close sends a synthetic notification. The core engine uses temporary profiles, empty probes and a credential-deletion trap.

This verifies routing decisions and object reuse. It leaves real window ordering, SwiftUI field retention, focus, sheet lifecycle, a real filesystem scan already in flight, and actual sign-in unverified. The test creates no status item, AppKit window, provider request or real discovery scan.
