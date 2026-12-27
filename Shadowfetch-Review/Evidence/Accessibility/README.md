# Dashboard accessibility runtime check

On December 27, 2026, the offscreen dashboard passed 40 of 40 assertions twice on macOS 27.3.1. The second compile and run took 7.67 seconds including UI settling waits. See [the tree and results](run.log) for the first pass, input hashes and versions. The [repeat](repeat.log) used the same inputs.

Run `bash Shadowfetch-Review/Evidence/Accessibility/run.sh` from this project after rebuilding the debug core. The script requires the local static archive at `.build/debug/libShadowTrackerCore.a`. It writes its executable, isolated home and synthetic caches under a new workspace scratch directory. Run time, dates and countdowns vary.

The check hosts the production views in an unordered borderless AppKit window, with activation prohibited. It traverses native accessibility children, invokes accessibility presses, inserts search text through the AppKit field editor and sends key equivalents directly to that window. The engine receives synthetic cache data, an empty probe dictionary and a guard against credential deletion. No account discovery, provider process, real account store or desktop interaction runs. Navigation callbacks only record their names.

- Welcome and paused checks cover callback delivery, sample entry and exit, the account manager, and Command-N, Command-comma and Command-Q.
- Comparison checks cover the tightest quota, picker label and value, chart and quota descriptions, expansion, editing callback, pinning, search, no-result recovery, identity hiding, remaining and used percentages, and an expired quota with a retry label.
- Earlier runtime inspection showed AXUnknown for quota rows and a duplicated provider picker label. The current rows expose AXStaticText with percentages, pace and reset values. The picker exposes “Filter by provider” once. The trend now exposes first and latest readings.
- The check requests SwiftUI accessibility2 sizing. It does not establish larger rendered type, layout quality, contrast, reduced motion, VoiceOver speech, keyboard focus order, a real menu selection or a live refresh. The checks exercise a hosted dashboard independently of the packaged menu-bar app.

During development the offscreen tree was empty until the test process opted into AXEnhancedUserInterface. The harness uses the deprecated AppKit accessibility attribute setter for that opt-in and the compiler issues one warning. Early builds also hit concurrent edits and an out-of-date core archive. An exploratory harness crashed when Swift inferred a string for a numeric accessibility value. The recorded version reads heterogeneous values with a typed Any return. Rebuild the core first, inspect each role and value together, and keep this check separate from live VoiceOver testing.
