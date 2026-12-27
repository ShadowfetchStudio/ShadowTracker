# CX20 · Single-account balance visibility

Run `swift build` and `bash Shadowfetch-Review/Evidence/CreditLayout/run.sh` from the project root on macOS. The script expects a local debug core module and archive. Optional arguments select an alternate core directory and dashboard source. It creates a unique fixture directory in the workspace's scratch folder and prints its location. It uses an offscreen hosting window, synthetic Codex profiles, no provider probes and a fail-on-use credential deletion callback. It never orders the window onscreen.

The test compares the scroll document height with its viewport in points. Every collapsed fixture should fit without scrolling, stay within 406 points, and keep an ordinary fresh balance at 110 points. The fixture uses a 10-minute or one-hour-old $7.50 balance with either an expired deadline or two minutes left to wait. Public uses light appearance, private uses dark. The before and after logs use the same frozen debug core and omit temporary paths from the hash lines. A second run with the rebuilt debug archive reproduced 8/8 passes in `current.log`.

| Case in each mode | Document | Before viewport | After viewport |
|---|---:|---:|---:|
| Current | 104 | 110 | 110 |
| Waiting | 146 | 110 | 155 |
| Stale | 136 | 110 | 142 |
| Stale and waiting | 161 | 110 | 170 |

Before, 2/8 fixtures fit. After, 8/8 fit. The retained PNGs show both dashboard modes in the combined case with no scrolling. The original footer obscured the amount. Both corrected captures show the reading age, retry date and amount together.

This check covers the standard English macOS layout on this host. The card remains scrollable for longer text, multiple credit notes, larger type and tall quota lists. Actual menu-bar positioning, live service responses and VoiceOver speech were outside this check.
