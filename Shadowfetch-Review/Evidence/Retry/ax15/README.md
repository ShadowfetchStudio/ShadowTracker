# AX-15 · Freshness during a provider wait

The [earlier card](before-retry.log) at efd775d passed 67 of 71 assertions. The [corrected view](after-retry.log) passed 71 of 71. Both used the same debug core and synthetic amounts. The harness extends AX-14 with thirty checks of ten collapsed Codex balances. It uses a fixed observation clock to isolate the stale threshold while the retry deadline elapses.

| Age at display | Public and private observations |
| --- | --- |
| 600, 2,099 and 2,100 seconds | Both runs kept the amount and the deadline without a stale warning. |
| 2,101 and 3,600 seconds | The earlier view lost the age until expiry. The revised card includes it during and after the wait. |
| After expiry | All cases kept their balance, dropped the wait message and showed the applicable freshness warning. |

The [public ten-minute](codex-10m-public.png) and [one-hour](codex-60m-public.png) captures show the difference in light appearance. The [private ten-minute](codex-10m-private.png) and [one-hour](codex-60m-private.png) captures show it in dark appearance. The privacy checks also verify that the fixture identifiers and private note stay hidden.

The [before Settings test](before-controls.log) passed 55 of 56 under the revised wording requirement. The [updated Settings test](after-controls.log) passed 56 of 56. The static label now directs the user to retry in the dashboard. The preexisting two privacy AXPress warnings persist. The [Claude editor](claude.png) shows Python 3 beside Copy Command. An inert placeholder allowed bundle lookup without copying or executing a command.

The [capture source](inspect.swift) hosts five invisible views using synthetic data and the same debug archive. It takes a separate illustrative set of images. No customer credentials, provider traffic, clipboard changes, VoiceOver session or login actions were involved.

From the project root, repeat the checks with the following commands after building the debug core.

```sh
python3 -B Shadowfetch-Review/Evidence/Retry/run.py
python3 -B Shadowfetch-Review/Evidence/Controls/run.py
```

Use a new scratch directory for the isolated capture. A directory and empty-store guard were added to the capture script after the initial run.

```sh
(
  set -eu
  work="$(mktemp -d "$PWD/../../scratch/ax15.XXXXXXXX")"
  swiftc -parse-as-library -I .build/debug -L .build/debug -lShadowTrackerCore \
    Sources/ShadowTracker/Views/{AddEditAccountSheet,AccountCardView,PaceBarView,SparklineView}.swift \
    Sources/ShadowTracker/Utilities/ProviderTheme.swift Shadowfetch-Review/Evidence/Retry/ax15/inspect.swift -o "$work/Inspect"
  cd "$work"
  printf '# Inert placeholder for bundle resolution only\n' > claude-statusline.py
  HOME="$PWD" CFFIXED_USER_HOME="$PWD" TMPDIR="$PWD" ./Inspect
)
```
