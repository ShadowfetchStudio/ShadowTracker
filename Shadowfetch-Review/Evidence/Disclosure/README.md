# Dashboard disclosure and identity checks

Using identical test code, the [544ba1d baseline](before.log) passed 16 of 24 checks and the [updated build](after.log) passed all 24. Both logs include the Swift source, harness and debug archive hashes. The baseline archive matches the [round-three dashboard run](../verdict/ax.log).

| Finding | Before | After |
| --- | --- | --- |
| ST-53 | With trends off and privacy on, the built-in Muse preview changed from Collapsed to Expanded and revealed nothing. | The heading exposes AXStaticText and no expansion action. Turning privacy off still allows expansion to show the contributor note. |
| ST-43 | The non-preview dashboard exposed identical endpoint descriptions across continuous, one-break and two-break histories. | The graph’s AX value retains 18% and 38% and adds “No gaps”, “1 gap in readings” or “2 gaps in readings”. The latter two also appear as separate text. Each gap is a break between segments, regardless of how many samples are missing. |
| ST-44 | The first and third Pin commands both named Codex · Work. Pinned Settings displayed only Work for rows one and two. | Pin and Settings agree on Codex · Work, Claude · Work and Codex · Work (2). All three actions selected their intended UUID on both builds. |

Run `python3 -B Shadowfetch-Review/Evidence/Disclosure/run.py` from the repository after rebuilding the debug core. The runner also accepts a frozen input directory under workspace scratch/shadowtracker-accessibility-1615 containing the six Swift sources named in the log, libShadowTrackerCore.a and ShadowTrackerCore.swiftmodule.

The harness uses unordered hosting windows with activation prohibited. It inspects native accessibility nodes and invokes their actions. A wrapper supplies expansion state and pin callbacks to individual production cards. The trend cases use the full production popover. Settings uses a disabled ServiceManagement stand-in. Synthetic caches and profiles stay in isolated scratch directories, with all provider probes disabled. The process-local accessibility opt-in produces one deprecation warning. Real VoiceOver speech, visible layout, keyboard navigation and the installed app remain untested.
