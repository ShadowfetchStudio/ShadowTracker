# Rate-limit controls on the dashboard

The same offscreen accessibility test exercised a public card without a reading and a private card with a retained quota. Each received a synthetic rate limit with a deadline three to four seconds in the future. Only the production account card changed across these runs. The log headers record the input hashes.

| Version | Result | Observation |
| --- | --- | --- |
| [2ced119](before.log) | 21/37 | The private card gave no deadline. Both Retry and expanded Refresh accepted early presses in both modes. |
| [Intermediate explicit timeline](timeline.log) | 27/37 | Both cards showed the deadline and blocked early presses. Both still showed the old warning and disabled buttons at the postdeadline check. |
| [Cancellable task](after.log) | 37/37 | Both controls stayed disabled at the check about 300 ms before expiry. About 600 ms after expiry, both were enabled, the warning read “You can retry now.” and each subsequent press ran the callback once. |

The host kept the dashboard clock input fixed and let wall time pass without recreating the view. The test checks the expiry transition at sample times. It does not measure the precise instant of activation. The private accessibility tree retained the last reading and omitted synthetic account and error details through expansion and expiry. Each refresh callback only increments a counter. No app launch, visible window, real account, Keychain, provider or network access was needed. VoiceOver speech, physical keyboard use, visible layout and provider request suppression are outside this check.

Run `python3 -B Shadowfetch-Review/Evidence/Retry/run.py` from the repository after a debug core build. An optional flat frozen input directory under workspace `scratch/shadowtracker-accessibility-1615` can supply the four production Swift files listed in the logs, `libShadowTrackerCore.a` and `ShadowTrackerCore.swiftmodule`. The baseline card came from `git show 2ced119:Sources/ShadowTracker/Views/AccountCardView.swift`. The in-process accessibility opt-in emits a deprecation warning. Logs retain standard output with trailing spaces trimmed.

## AX-14 · Timestamps during a provider wait

The expanded test checks the time label before and after expiry for both card types. The [9332820 controls](ax14-before.log) passed 39 of 41. The public fixture with only an error and synthetic note incorrectly announced a reading time on both inspections. The [corrected card](ax14-after.log) passed 41 of 41 with the same debug core archive. Only a retained usage observation supplied a reading time. The private card kept that time while hiding identifying values.

Offscreen light appearance, fixed card bounds of 374 × 440 points. These are separate illustrative captures using the same synthetic conditions and a window background. They were taken with a disposable capture variant of the host. They do not contribute extra checks to the total.

| Card | During the wait | After expiry |
| --- | --- | --- |
| No observation | [Disabled buttons and no timestamp](public-wait.png) | [Retry available](public-ready.png) |
| Retained quota, private | [Date and value preserved](private-wait.png) | [Same reading after expiry](private-ready.png) |

The [Settings checks](../Controls/README.md) cover a draft-only deadline in the engine. The original three-way comparison above used the earlier 37-assertion harness. Current runs add four assertions.

The [AX-15 supplement](ax15/README.md) adds 30 balance checks. The current harness checks 71 outcomes.
