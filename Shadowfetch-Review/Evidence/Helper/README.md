# Claude helper guidance

Round 7 UX noted an optional improvement to setup. When the helper was missing, the sheet omitted Copy Command but still asked the user to copy it. The sheet now uses one resource lookup for its buttons and instructions. The fallback explains how to choose an existing export folder.

The [before run](before.log) at 4c8e2c8 passed the four helper-present cases and failed all four missing-helper cases. The [after run](after.log) passed all eight. Both runs used the same debug core, synthetic profiles and offscreen native view. The check inspected the in-process accessibility tree for both folder choices in light and dark appearances. Each resource condition ran in its own process. The dummy helper file contains a comment only. No command was executed, no provider was contacted and no clipboard action was invoked. The test uses a deprecated accessibility opt-in for the host process. VoiceOver speech remains untested.

| Resource | Default folder | Custom folder |
|---|---|---|
| Missing | [Dark](absent-Default-dark.png) | [Light](absent-Custom-light.png) |
| Present | [Dark](present-Default-dark.png) | [Light](present-Custom-light.png) |

Rebuild the debug core and run `python3 -B Shadowfetch-Review/Evidence/Helper/run.py` from the project root. An optional frozen input folder under `scratch/shadowtracker-accessibility-1615` accepts the previous sheet named Before.swift alongside the debug ShadowTrackerCore.swiftmodule and libShadowTrackerCore.a.
