# Supplemental offscreen controls check

**50 assertions passed, with two outstanding AXPress warnings.** The [run log](run.log) identifies the inputs by SHA-256. The check covered rendered gauge masks, native accessibility metadata and synthetic state changes on macOS 27.3.1. The Display checkbox returned false to the accessibility caller when switching privacy both on and off. In both cases the model, tooltip and accessible value changed correctly. Verify feedback, speech and repeated activation with a real assistive client before clearing that issue.

## What ran

- **ST-27/28/43.** Across light and dark appearances, Remaining and Used, icon-only and icon-with-value, 24 cases checked the 18-point template, title, tooltip, accessibility label and value. At four pixels per point, six shape checks distinguished missing (22 × 6 center dash), zero (12 × 12 dot, no active arc) and full (dot plus 1,066 outer pixels above alpha 180/255). These are component measurements. Native menu-bar composition, contrast and speech remain open.
- **ST-31/38/44.** The [first inspection](initial-rows.log) found unknown row text roles and identical menu help. With the revised Settings source, both duplicate Studio rows now expose static text values. Each menu’s attributed AXTitle and AXHelp include the provider, account, source and row number. AXLabel alone still says “More”. Cmd-N dispatched to Add. Edit, Pause and Resume targeted the second row. Privacy changed the gauge tooltip and accessible value while Settings retained the account name.
- **Removal intent.** The extracted confirmation identified row 2. Return and Cancel left both synthetic accounts intact. The destructive action removed only the second account and its snapshot. Repeating the old action left a replacement intact. Menu selection, an actual modal alert, Escape and focus return require separate checks.

## Isolation and reproduction

From the project root, build the debug core first and run `python3 -B Shadowfetch-Review/Evidence/Controls/run.py`. The script compiles [Controls.swift](Controls.swift) with a **generated test-only Swift file** in a new workspace scratch directory. It copies the production rendering methods verbatim into a wrapper with a detached NSButton, cancels the expiry timer and creates no status item. It uses the current Settings source with a disabled ServiceManagement stand-in that traps registration and external actions. For removal it also hosts the exact alert message and action bodies inline in an offscreen stack. No system registration, app launch, desktop input, provider probes, credential operations or real account files are needed.

The harness uses the same process-local accessibility opt-in as the dashboard check. Its legacy AppKit setter produces a compiler warning. Initial assertions missed static text exposed through AXValue and menu names exposed through AXTitle. Reading the attributed title as a plain String crashed an exploratory harness. The current check reads both forms and records all fields. It separates observable state from the two false AXPress returns. The SHA-256 for the debug archive pins the tested engine independently of any subsequent source edits.

## AX-14 · Settings during a deferred check

The [9332820 Settings run](ax14-before.log) passed 52 of 56. An idle row without an observation said “Checking…”. Two synthetic throttled edits left that message and the other row’s “Tracking” status in place through the provider wait. The [revised run](ax14-after.log) passed all 56 checks on the same debug core archive. The harness now includes the shared deadline view and six checks for this scenario.

An idle account now says “No reading yet”. Both rows announce the exact retry deadline while the engine remains idle. After expiry, the account with the saved 18% reading resumes “Tracking” and the other says “Retry now”. The two Display checkbox warnings described above remain. No real provider traffic, login operation or user data was involved.

Additional light appearance captures of the [wait](settings-wait.png) and [expiry](settings-ready.png) show the whole 630 × 480 point account panel with short synthetic names. A disposable variant of the offscreen harness captured these images. These observations add no extra independent checks. Other locales, assistive speech and keyboard use remain unverified.

The [next control run](../Retry/ax15/README.md) checks that the static retry label names the dashboard.
