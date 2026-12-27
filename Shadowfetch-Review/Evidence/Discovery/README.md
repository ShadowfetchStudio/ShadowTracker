# Discovery recovery and consent

The [native accessibility trace](run.log) covers 15 passing checks and 11 successful AXPress actions on macOS 27.3.1. Two runs produced identical output. The repeat took 4.51 seconds including compilation. All four input hashes matched afterward.

- A partial report kept Blue and Gold available and exposed guidance to check read access and choose Scan Again. Both started unchecked. Selecting and deselecting changed Add Selected from disabled to one, two and back to one.
- While a retry was held, both Scan Again and Add Selected were disabled. A complete report cleared the warning and restored Blue’s selection across new IDs and reversed order. A later report without Blue left Gold unchecked.
- A partial report with no candidates offered corrective instructions and manual entry. A complete empty report and a simulated folder denial produced distinct messages. Retry cleared the error.
- The profile store stayed empty across all seven scan outcomes until explicit import. Only Blue persisted, with one import callback.

Run `bash Shadowfetch-Review/Evidence/Discovery/run.sh` from the project root after building the debug core with testing enabled. The [harness](Discovery.swift) hosts the unmodified LocalAccountsView offscreen and supplies a synthetic closure at initialization. It uses no provider probes, real discovery, credential access, application launch or desktop input. It reads native list-row nodes and invokes their accessibility actions. The trace omits private paths, generated IDs and compiler diagnostics. AppKit warns about the process-local accessibility opt-in.

This verifies the view’s response to injected data. Real discovery, OS permission handling, speech and keyboard navigation remain outside this check.
