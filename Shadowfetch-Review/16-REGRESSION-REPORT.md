# 16 · Verification results for 8cf78de

**VERIFICATION INCOMPLETE.** Local arm64 build, macOS 27.3.1, Swift 6.4. The [original suite](Evidence/gate/baseline.log) passed 13 XCTest cases with automatic discovery isolated. The pristine [release build](Evidence/gate/original-build.log) passed. [Changes](Evidence/changes.tsv) cover 35 Swift source files, 25 test files, two scripts and the README.

## Rebuilt candidate

| Configuration | Passed | Failed | XCTest s | Build and test wall s |
|---|---:|---:|---:|---:|
| [Debug](Evidence/r15/debug.log) | 230 | 0 | 8.351 | 10.23 |
| [Release](Evidence/r15/release.log) | 230 | 0 | 10.360 | 42.33 |
| [Thread Sanitizer](Evidence/r15/thread.log) | 230 | 0 | 13.295 | 52.08 |
| [Address Sanitizer](Evidence/r15/address.log) | 230 | 0 | 10.648 | 64.46 |

The same 230 XCTest methods ran in each configuration, for 920 executions and 169.10 seconds of sequential wall time. The [case index](14-TEST-MATRIX.md) matches all four logs. No failed tests, production build warnings or sanitizer findings appeared. Swift Testing’s separate footer lists zero in this XCTest project. [Clean release](Evidence/r15/clean-release.log) built in 33.22 seconds, 34.32 wall, during other work. The original scenario survey remains 6 executed, 14 simulated, 35 partial and 8 blocked. Those counts track the earlier survey separately from automated cases.

Against R14, three [targeted methods](Evidence/r15/replay-before.log) failed 38 assertions. Changed reset dates could revive or suppress a limit, an upgraded history could accept a conflicting tie after a lost snapshot, and a disputed plan could still show its name. A [temporary compile error](Evidence/r15/provisional.log) was corrected. [227 methods](Evidence/r15/replay-after.log) then passed. The [230-case integration](Evidence/r15/integration.log) added unpaired recovery, fractional reset and previously saved Muse error cases. The R13 [empty CLI marker](Evidence/r13/cli-interruption.log) remains unexplained despite 20 isolated passes and complete reruns.

[The V2 replay](Evidence/r15/v2.log) checks 16 expiry cases, 12 ordering cases, two interrupted plan saves and 24 offscreen assertions. The 52 combinations include 260 observations across reopens. Unlike the earlier fixture, genuine expiration now requires an unchanged file and a real clock crossing. Moving the deadline while the capture time stays fixed is a separate contradiction test. Physical power loss remains unverified.

The [first dashboard run](Evidence/r15/ax-first.log) passed 29 of 40. Its trend was timestamped after the two-window snapshot, so the dashboard showed Retry in place of the expected controls. The revised fixture uses the writer’s shared observation time for all 40 original checks. Four additional assertions cover the separately dated pair. This is a fixture change. An unconfirmed trend can still require a new poll. [Independent reproduction](Evidence/r15/independent-ax.log) used three writers and verified 44 controls. The expired synthetic peak exercises a legacy reader. It is not a new-writer sample.

| Other tests | Result | Limits |
|---|---:|---|
| [Hosted dashboard](Evidence/r15/ax.log) | 44/44 | Tree, actions and callbacks |
| [Settings and gauge](Evidence/r15/controls.log) | 56/56 | Two privacy presses returned false while the setting, value and tooltip changed |
| [Editor and window routing](Evidence/r15/windows.log) | 81/81 | Window doubles, plus all three intentional routing and cancellation mutations rejected |
| [Disclosure and pins](Evidence/r15/disclosure.log) | 24/24 | Open and collapsed states, repeated labels |
| [Discovery](Evidence/r15/discovery.log) | 15/15 | Explicit enrollment in disposable stores |
| [Provider waits](Evidence/r15/retry.log) | 71/71 | Before and after deadlines, stale credits around 35 minutes, both privacy modes |
| [Balance viewport](Evidence/r15/credit.log) | 8/8 | Collapsed single-account public and private cards, with age and deadline independently toggled |
| [Claude helper](Evidence/r15/helper.log) | 8/8 | Two folder choices and both appearances, resource present and absent |
| [Packaging races](Evidence/r15/packaging-race.log) | 16/16 | Real competing destinations with simulated signing |

The first eight rows total 307 hosted checks. The process-local opt-in in the test harnesses still emits deprecation warnings. [System assistive access](Evidence/r15/assistive.log) was false and permissions were left unchanged. Treat both false press returns as unresolved until a live user session verifies the behavior. The [remaining gates](19-REMAINING-IMPROVEMENTS.md) cover actual keyboard and VoiceOver journeys, live providers, Keychain, physical storage failure, distribution and hardware.

## Native views and package

I inspected the [first run](Evidence/r15/screens/welcome-light.png), [sample dashboard](Evidence/r15/screens/demo-dark.png), [many accounts](Evidence/r15/screens/many-light.png), [failure](Evidence/r15/screens/failure-dark.png), [privacy](Evidence/r15/screens/private-light.png), [setup](Evidence/r15/screens/add-light.png) and [settings](Evidence/r15/screens/accounts-dark.png) among [26 offscreen captures](Evidence/r15/screens/). Search, distinct account names and a named tightest limit are visible. The 398-point dashboard fits two full double-window cards before scrolling. Long titles can truncate. Account details remain visible in setup and Settings. The [five supplemental captures](Evidence/Retry/ax15/README.md) show how a stale balance differs from a recent one and where Python 3 is required. The earlier view had 67/71 wait checks and 55/56 Settings checks under the revised expectations. The [earlier single-card layout](Evidence/CreditLayout/before-both-private.png) clipped the amount in a 110-point viewport. The [revised view](Evidence/CreditLayout/after-both-private.png) provides 170 points for 161 points of content and retains the compact height for fresh readings. [Missing-resource guidance](Evidence/Helper/README.md) now points to the bundle and existing export folder. Neither speech nor physical focus was inferred from bitmaps.

The [ad hoc bundle](Evidence/r15/package.log) passed strict local signature verification, plist lint, resource comparison, refusal of a preexisting destination and [relative output](Evidence/r15/relative.log). Signing denial exited 9 with no output app. The executable grew from 2,709,968 to 3,966,144 bytes and the package occupied 5,672 KiB. Its executable SHA-256 was `aae43bb23cadf8d28cca5669d93dc9047ba79ca93c6636aaef758f3c5d208b38`. No review or learning file was packaged. The signature has no team identity.

[Three paused starts](Evidence/r15/launch.log) and [one fresh start](Evidence/r15/first-use.log) reached operating-system readiness in approximately 160, 152, 63 and 100 ms. All four exited gracefully with unchanged profiles and no usage files in verified disposable homes. The harness samples every 10 ms. It does not measure menu usability or network activity. Nothing was installed, published or submitted.

## Performance

The [11-batch short test](Evidence/r15/render.log) recorded a median 9.976 ms against 3.628 ms originally for 12 synthetic accounts. Threshold 3.991 ms. This is local work through persistence. It excludes remote service latency.

[Three unchanged repeats](Evidence/r15/render-1.log) gave 1.093, [1.230](Evidence/r15/render-2.log) and [1.133](Evidence/r15/render-3.log) ms, within the original threshold. The first miss stands. Multiple compiles and benchmark runs overlapped, so these observations do not isolate a cause.

[Matched warm measurements](Evidence/Performance/r15/README.md) at 12 and 48 accounts showed 13.712 → 2.396 ms and 141.931 → 5.012 ms for refresh against the original with 24 points. At 144 points the changes were 63.901 → 6.964 and 2254.784 → 39.271 ms under unusual host load. At 48 × 144 construction increased 27.389 → 51.860 ms, reopen 17.340 → 43.643 ms, RSS 14.656 → 22.562 MiB. CPU fell 30.58 → 2.97 seconds.

Against R7 the short medians were +2.52% and +7.54%. Against R14 they were +3.64% and +2.75%. The full 48-account fixture measured +17.16% and +4.24% against R14, pooled **+11.74%**. Combined CPU rose 11.73%. All 5,472 stores, 131,328 account instances and 65,664 candidate observation timestamps passed inspection. Timed processes used 210.88 wall seconds and 99.74 CPU seconds. [Independent analysis](Evidence/Performance/r15/recheck.py) uses only archived receipts.

---



## Archived verification at 86c73a2

**VERIFICATION INCOMPLETE.** Local arm64 build, macOS 27.3.1, Swift 6.4. The [original suite](Evidence/gate/baseline.log) passed 13 XCTest cases with automatic discovery isolated. The pristine [release build](Evidence/gate/original-build.log) passed. [Changes](Evidence/changes.tsv) cover 35 Swift source files, 25 test files, two scripts and the README.

## Rebuilt candidate

| Configuration | Passed | Failed | XCTest s | Build and test wall s |
|---|---:|---:|---:|---:|
| [Debug](Evidence/r14/debug.log) | 225 | 0 | 11.101 | 20.24 |
| [Release](Evidence/r14/release.log) | 225 | 0 | 9.664 | 60.43 |
| [Thread Sanitizer](Evidence/r14/thread.log) | 225 | 0 | 13.330 | 43.06 |
| [Address Sanitizer](Evidence/r14/address.log) | 225 | 0 | 9.540 | 34.10 |

The same 225 XCTest methods ran in each configuration, for 900 executions and 157.83 seconds of sequential wall time. The [case index](14-TEST-MATRIX.md) matches all four logs. No failed tests, production build warnings or sanitizer findings appeared. Swift Testing’s separate footer lists zero in this XCTest project. [Clean release](Evidence/r14/clean-release.log) built in 47.03 seconds, 48.23 wall, during other work. The original scenario survey remains 6 executed, 14 simulated, 35 partial and 8 blocked. Those counts track the earlier survey separately from automated cases.

Against R13 the [window checks](Evidence/r14/window-before.log), [interrupted Muse saves](Evidence/r14/muse-before.log) and [first binding](Evidence/r14/initial-bind-before.log) failed 42, 8 and 1 assertions respectively. The [first pass](Evidence/r14/first-integration.log) covered 224 tests. [Encoding tests](Evidence/r14/encoder-integration.log) brought the suite to 225. The R13 [shutdown marker failure](Evidence/r13/cli-interruption.log) is unresolved despite 20 isolated passes and the complete passing runs.

The [V2 replay](Evidence/r14/v2.log) passed 16 reset and 12 ordering cases, two interrupted Muse writes, 24 offscreen checks and 240 observations in 48 scenarios. Reviewers showed that the ‘became-expired’ control moved the reset date instead of letting time pass. Its expectation was incorrect. The failure was independently reproduced in both directions. Upgrades from a peak-only series and a stale Muse tier also needed follow-up. Physical storage and live provider testing remain unverified.

| Other tests | Result | Limits |
|---|---:|---|
| [Hosted dashboard](Evidence/r14/ax.log) | 40/40 | Tree, actions and callbacks |
| [Settings and gauge](Evidence/r14/controls.log) | 56/56 | Two privacy presses returned false while the setting, value and tooltip changed |
| [Editor and window routing](Evidence/r14/windows.log) | 81/81 | Window doubles, plus all three intentional routing and cancellation mutations rejected |
| [Disclosure and pins](Evidence/r14/disclosure.log) | 24/24 | Open and collapsed states, repeated labels |
| [Discovery](Evidence/r14/discovery.log) | 15/15 | Explicit enrollment in disposable stores |
| [Provider waits](Evidence/r14/retry.log) | 71/71 | Before and after deadlines, stale credits around 35 minutes, both privacy modes |
| [Balance viewport](Evidence/r14/credit.log) | 8/8 | Collapsed single-account public and private cards, with age and deadline independently toggled |
| [Claude helper](Evidence/r14/helper.log) | 8/8 | Two folder choices and both appearances, resource present and absent |
| [Packaging races](Evidence/r14/packaging-race.log) | 16/16 | Real competing destinations with simulated signing |

The first eight rows total 303 hosted checks. The process-local opt-in in the test harnesses still emits deprecation warnings. [System assistive access](Evidence/r14/assistive.log) was false and permissions were left unchanged. Treat both false press returns as unresolved until a live user session verifies the behavior. The [remaining gates](19-REMAINING-IMPROVEMENTS.md) cover actual keyboard and VoiceOver journeys, live providers, Keychain, physical storage failure, distribution and hardware.

## Native views and package

I inspected the [first run](Evidence/r14/screens/welcome-light.png), [sample dashboard](Evidence/r14/screens/demo-dark.png), [many accounts](Evidence/r14/screens/many-light.png), [failure](Evidence/r14/screens/failure-dark.png), [privacy](Evidence/r14/screens/private-light.png), [setup](Evidence/r14/screens/add-light.png) and [settings](Evidence/r14/screens/accounts-dark.png) among [26 offscreen captures](Evidence/r14/screens/). Search, distinct account names and a named tightest limit are visible. The 398-point dashboard fits two full double-window cards before scrolling. Long titles can truncate. Account details remain visible in setup and Settings. The [five supplemental captures](Evidence/Retry/ax15/README.md) show how a stale balance differs from a recent one and where Python 3 is required. The earlier view had 67/71 wait checks and 55/56 Settings checks under the revised expectations. The [earlier single-card layout](Evidence/CreditLayout/before-both-private.png) clipped the amount in a 110-point viewport. The [revised view](Evidence/CreditLayout/after-both-private.png) provides 170 points for 161 points of content and retains the compact height for fresh readings. [Missing-resource guidance](Evidence/Helper/README.md) now points to the bundle and existing export folder. Neither speech nor physical focus was inferred from bitmaps.

The [ad hoc bundle](Evidence/r14/package.log) passed strict local signature verification, plist lint, resource comparison, refusal of a preexisting destination and [relative output](Evidence/r14/relative.log). Signing denial exited 9 with no output app. The executable grew from 2,709,968 to 3,964,224 bytes and the package occupied 5,668 KiB. Its executable SHA-256 was `80fda2c1e0e4e0b9c95a247af40d092ef7ec25b54e01c86369241a45c075dd9b`. No review or learning file was packaged. The signature has no team identity.

[Three paused starts](Evidence/r14/launch.log) and [one fresh start](Evidence/r14/first-use.log) reached operating-system readiness in approximately 147, 58, 49 and 64 ms. All four exited gracefully with unchanged profiles and no usage files in verified disposable homes. The harness samples every 10 ms. It does not measure menu usability or network activity. Nothing was installed, published or submitted.

## Performance

The [11-batch short test](Evidence/r14/render.log) recorded a median 1.791 ms against 3.628 ms originally for 12 synthetic accounts. Threshold 3.991 ms. This is local work through persistence. It excludes remote service latency.

[Paired trials](Evidence/Performance/r14/README.md) at 12 and 48 accounts showed 14.615 → 2.476 ms and 195.275 → 7.899 ms for refresh against the original with 24 points. At 144 points the changes were 54.215 → 6.155 and 1281.164 → 28.903 ms. The largest construction and reopen times rose from 19.177 to 40.197 ms and 20.650 to 34.835 ms. Peak RSS rose from 15.070 to 18.930 MiB. Group CPU fell from 30.55 to 2.89 seconds.

Against R7 with 24 samples, the 12-account pooled median exceeded budget at **+10.35%**, with four of seven trials over. The 48-account result was +8.06%, with one miss. At full depth results were +6.71% and −3.01%. Against R13 they were +2.44% and −7.90% at 24, −3.50% and −4.85% at 144. All 5,184 stores and 124,416 account instances passed inspection. Timed processes used 178.03 wall seconds and 104.33 CPU seconds. Isolated encoding of 48 full histories fell 13.36% across 12 pairs. All 1,152 timed documents round-tripped. Timings cover warm debug simulations only.

---

## Archived verification at 0f08842

**VERIFICATION INCOMPLETE.** Local arm64 build, macOS 27.3.1, Swift 6.4. The [original suite](Evidence/gate/baseline.log) passed 13 XCTest cases with automatic discovery isolated. The pristine [release build](Evidence/gate/original-build.log) passed. [Changes](Evidence/changes.tsv) cover 35 Swift source files, 25 test files, two scripts and the README.

## Rebuilt candidate

| Configuration | Passed | Failed | XCTest s | Build and test wall s |
|---|---:|---:|---:|---:|
| [Debug](Evidence/r13/debug.log) | 221 | 0 | 7.910 | 11.40 |
| [Release](Evidence/r13/release.log) | 221 | 0 | 11.684 | 44.56 |
| [Thread Sanitizer](Evidence/r13/thread.log) | 221 | 0 | 11.367 | 40.74 |
| [Address Sanitizer](Evidence/r13/address.log) | 221 | 0 | 12.799 | 32.61 |

The same 221 XCTest methods ran in each configuration, for 884 executions and 129.31 seconds of sequential wall time. The [case index](14-TEST-MATRIX.md) matches all four logs. Those four completed runs had no failures, production compiler warnings or sanitizer findings. The earlier interruption is preserved below. Swift Testing’s separate footer lists zero in this XCTest project. [Clean release](Evidence/r13/clean-release.log) built in 100.60 seconds, 101.94 wall, during other work. The original scenario survey remains 6 executed, 14 simulated, 35 partial and 8 blocked. Those counts track the earlier survey separately from automated cases.

[Missing reset coverage](Evidence/r13/reset-before.log) failed six assertions. [A separate reproduction](Evidence/r13/messages-before.log) on the initial reset fix failed four interrupted-plan checks and the helper copy limit. [All 221 passed](Evidence/r13/messages-after.log) on the amended isolated copy. The first full candidate debug invocation then [failed a shutdown marker assertion](Evidence/r13/cli-interruption.log) in one of 221 methods. The marker was empty. The 5.779 seconds cover the full test. The cause remains unknown. [Twenty isolated repetitions](Evidence/r13/cli-repeats.log) and all four complete reruns passed unchanged. No timeout was relaxed. The clean build ran during overlapping reviews.

[Version 2.0](Evidence/V2/README.md) adds 16 scenarios and captures an intentional exit after one file write. [The extended run](Evidence/r13/v2.log) includes 16 reset and 12 ordering cases, two interrupted Muse saves, 24 hosted checks and 48 export combinations at five observation points each. An [independent repetition](Evidence/r13/independent-edges.log) also passed all 240 observations. These simulations did not cover coincident percentages in different windows after interruption, or an inactive subscription followed by an interrupted reactivation. The reviewers recorded both failures. Physical power loss and arbitrary process termination at other points remain unverified.

| Other tests | Result | Limits |
|---|---:|---|
| [Hosted dashboard](Evidence/r13/ax.log) | 40/40 | Tree, actions and callbacks |
| [Settings and gauge](Evidence/r13/controls.log) | 56/56 | Two privacy presses returned false while the setting, value and tooltip changed |
| [Editor and window routing](Evidence/r13/windows.log) | 81/81 | Window doubles, plus all three intentional routing and cancellation mutations rejected |
| [Disclosure and pins](Evidence/r13/disclosure.log) | 24/24 | Open and collapsed states, repeated labels |
| [Discovery](Evidence/r13/discovery.log) | 15/15 | Explicit enrollment in disposable stores |
| [Provider waits](Evidence/r13/retry.log) | 71/71 | Before and after deadlines, stale credits around 35 minutes, both privacy modes |
| [Balance viewport](Evidence/r13/credit.log) | 8/8 | Collapsed single-account public and private cards, with age and deadline independently toggled |
| [Claude helper](Evidence/r13/helper.log) | 8/8 | Two folder choices and both appearances, resource present and absent |
| [Packaging races](Evidence/r13/packaging-race.log) | 16/16 | Real competing destinations with simulated signing |

The first eight rows total 303 hosted checks. The process-local opt-in in the test harnesses still emits deprecation warnings. [System assistive access](Evidence/r13/assistive.log) was false and permissions were left unchanged. Treat both false press returns as unresolved until a live user session verifies the behavior. The [remaining gates](19-REMAINING-IMPROVEMENTS.md) cover actual keyboard and VoiceOver journeys, live providers, Keychain, physical storage failure, distribution and hardware.

## Native views and package

I inspected the [first run](Evidence/r13/screens/welcome-light.png), [sample dashboard](Evidence/r13/screens/demo-dark.png), [many accounts](Evidence/r13/screens/many-light.png), [failure](Evidence/r13/screens/failure-dark.png), [privacy](Evidence/r13/screens/private-light.png), [setup](Evidence/r13/screens/add-light.png) and [settings](Evidence/r13/screens/accounts-dark.png) among [26 offscreen captures](Evidence/r13/screens/). Search, distinct account names and a named tightest limit are visible. The 398-point dashboard fits two full double-window cards before scrolling. Long titles can truncate. Account details remain visible in setup and Settings. The [five supplemental captures](Evidence/Retry/ax15/README.md) show how a stale balance differs from a recent one and where Python 3 is required. The earlier view had 67/71 wait checks and 55/56 Settings checks under the revised expectations. The [earlier single-card layout](Evidence/CreditLayout/before-both-private.png) clipped the amount in a 110-point viewport. The [revised view](Evidence/CreditLayout/after-both-private.png) provides 170 points for 161 points of content and retains the compact height for fresh readings. [Missing-resource guidance](Evidence/Helper/README.md) now points to the bundle and existing export folder. Neither speech nor physical focus was inferred from bitmaps.

The [ad hoc bundle](Evidence/r13/package.log) passed strict local signature verification, plist lint, resource comparison, refusal of a preexisting destination and [relative output](Evidence/r13/relative.log). Signing denial exited 9 with no output app. The executable grew from 2,709,968 to 3,961,568 bytes and the package occupied 5,668 KiB. Its executable SHA-256 was `6f7ca3595b232b9c017cb57ab3d87c731db76044c30f1eaf3f8b8ea928061262`. No review or learning file was packaged. The signature has no team identity.

[Three paused starts](Evidence/r13/launch.log) and [one fresh start](Evidence/r13/first-use.log) reached operating-system readiness in approximately 181, 66, 60 and 77 ms. All four exited gracefully with unchanged profiles and no usage files in verified disposable homes. The harness samples every 10 ms. It does not measure menu usability or network activity. Nothing was installed, published or submitted.

## Performance

The [11-batch short test](Evidence/r13/render.log) recorded a median 1.385 ms against 3.628 ms originally for 12 synthetic accounts. Threshold 3.991 ms. This is local work through persistence. It excludes remote service latency.

[Matched debug measurements](Evidence/Performance/r13/README.md) against the original compared identical tagged stores. At 12 and 48 accounts with 24 points, median local refresh fell from 11.571 to 1.822 ms and 134.758 to 4.617 ms. At 144 points it fell from 43.248 to 5.090 ms and 674.755 to 16.239 ms. For the largest case construction increased from 12.795 to 19.026 ms and reopen from 12.335 to 17.831 ms. Peak RSS rose from 15.328 to 18.445 MiB. Total process CPU dropped from 27.31 to 2.47 s for that group.

At 24 points, seven alternating trials against R7 pooled to +6.97% and **+14.25%**. The latter exceeded 10% even after removing any single trial. CPU rose 15.12% in that group. Against R12 the medians changed −2.89% and +5.90%, with three individual misses at 48 accounts. At full depth the first 48-account comparisons missed both budgets. Repeats pooled to +8.13% against R7 and +1.35% against R12. All 5,760 stores and 138,240 account instances passed validation. All 69,120 current fractional timestamp pairs matched. The audited trials used 480 processes, 184.27 seconds elapsed and 112.07 CPU seconds. Twelve additional ordering checks passed outside the timings. This does not measure cold usability, live network calls or energy.

---

## Archived verification at c5bc2be

**VERIFICATION INCOMPLETE.** Local arm64 build, macOS 27.3.1, Swift 6.4. The [original suite](Evidence/gate/baseline.log) passed 13 XCTest cases with automatic discovery isolated. The pristine [release build](Evidence/gate/original-build.log) passed. [Changes](Evidence/changes.tsv) cover 35 Swift source files, 25 test files, two scripts and the README.

## Rebuilt candidate

| Configuration | Passed | Failed | XCTest s | Build and test wall s |
|---|---:|---:|---:|---:|
| [Debug](Evidence/r12/debug.log) | 218 | 0 | 6.196 | 9.73 |
| [Release](Evidence/r12/release.log) | 218 | 0 | 7.370 | 25.99 |
| [Thread Sanitizer](Evidence/r12/thread.log) | 218 | 0 | 8.695 | 20.34 |
| [Address Sanitizer](Evidence/r12/address.log) | 218 | 0 | 9.932 | 26.87 |

The same 218 XCTest methods ran in each configuration, for 872 executions and 82.93 seconds of sequential wall time. The [case index](14-TEST-MATRIX.md) matches all four logs. The four XCTest runs had no failures, production build warnings or sanitizer findings. A separate hosted check failed. Swift Testing’s separate footer lists zero in this XCTest project. [Clean release](Evidence/r12/clean-release.log) built in 22.73 seconds, 23.70 wall, during other work. The original scenario survey remains 6 executed, 14 simulated, 35 partial and 8 blocked. Those counts track the earlier survey separately from automated cases.

[Four failures on the previous build](Evidence/r12/series-baseline.log) generated 444 failed assertions including older and tied exports, interleaved points and staged Cockpit upgrades. The [first attempt](Evidence/r12/series-intermediate.log) failed eight assertions on identically valued, subsecond readings and two on a legacy owner. [All 218](Evidence/r12/series-second.log) and [71 focused cases](Evidence/r12/series-focused.log) passed in the second draft. An [additional independent test](Evidence/r12/independent.log) on that draft reproduced a weekly window disappearing on reopen after the faster window had already reset. The [fixture](Evidence/r12/IndependentSeriesCheck.swift) and hosted failure below are retained. No user accounts were used. Physical failure and abrupt termination remain unverified.

| Other tests | Result | Limits |
|---|---:|---|
| [Hosted dashboard](Evidence/r12/ax.log) | 39/40 | Expired reading and retry failed. Retest required. |
| [Settings and gauge](Evidence/r12/controls.log) | 56/56 | Two privacy presses returned false while the setting, value and tooltip changed |
| [Editor and window routing](Evidence/r12/windows.log) | 81/81 | Window doubles, plus all three intentional routing and cancellation mutations rejected |
| [Disclosure and pins](Evidence/r12/disclosure.log) | 24/24 | Open and collapsed states, repeated labels |
| [Discovery](Evidence/r12/discovery.log) | 15/15 | Explicit enrollment in disposable stores |
| [Provider waits](Evidence/r12/retry.log) | 71/71 | Before and after deadlines, stale credits around 35 minutes, both privacy modes |
| [Balance viewport](Evidence/r12/credit.log) | 8/8 | Collapsed single-account public and private cards, with age and deadline independently toggled |
| [Claude helper](Evidence/r12/helper.log) | 8/8 | Two folder choices and both appearances, resource present and absent |
| [Packaging races](Evidence/r12/packaging-race.log) | 16/16 | Real competing destinations with simulated signing |

The first eight rows total 302 passes and one failure. The process-local opt-in in the test harnesses still emits deprecation warnings. [System assistive access](Evidence/r12/assistive.log) was false and permissions were left unchanged. Treat both false press returns as unresolved until a live user session verifies the behavior. The [remaining gates](19-REMAINING-IMPROVEMENTS.md) cover actual keyboard and VoiceOver journeys, live providers, Keychain, physical storage failure, distribution and hardware.

## Native views and package

I inspected the [first run](Evidence/r12/screens/welcome-light.png), [sample dashboard](Evidence/r12/screens/demo-dark.png), [many accounts](Evidence/r12/screens/many-light.png), [failure](Evidence/r12/screens/failure-dark.png), [privacy](Evidence/r12/screens/private-light.png), [setup](Evidence/r12/screens/add-light.png) and [settings](Evidence/r12/screens/accounts-dark.png) among [26 offscreen captures](Evidence/r12/screens/). Search, distinct account names and a named tightest limit are visible. The 398-point dashboard fits two full double-window cards before scrolling. Long titles can truncate. Account details remain visible in setup and Settings. The [five supplemental captures](Evidence/Retry/ax15/README.md) show how a stale balance differs from a recent one and where Python 3 is required. The earlier view had 67/71 wait checks and 55/56 Settings checks under the revised expectations. The [earlier single-card layout](Evidence/CreditLayout/before-both-private.png) clipped the amount in a 110-point viewport. The [revised view](Evidence/CreditLayout/after-both-private.png) provides 170 points for 161 points of content and retains the compact height for fresh readings. [Missing-resource guidance](Evidence/Helper/README.md) now points to the bundle and existing export folder. Neither speech nor physical focus was inferred from bitmaps.

The [ad hoc bundle](Evidence/r12/package.log) passed strict local signature verification, plist lint, resource comparison, refusal of a preexisting destination and [relative output](Evidence/r12/relative.log). Signing denial exited 9 with no output app. The executable grew from 2,709,968 to 3,961,568 bytes and the package occupied 5,668 KiB. Its executable SHA-256 was `971217d83f1d77c70b820193a5aba0da239f02fdd4415e2d970f173247c7425a`. No review or learning file was packaged. The signature has no team identity.

[Three paused starts](Evidence/r12/launch.log) and [one fresh start](Evidence/r12/first-use.log) reached operating-system readiness in approximately 214, 102, 60 and 65 ms. All four exited gracefully with unchanged profiles and no usage files in verified disposable homes. The harness samples every 10 ms. It does not measure menu usability or network activity. Nothing was installed, published or submitted.

## Performance

The [11-batch short test](Evidence/r12/render.log) recorded a median 2.686 ms against 3.628 ms originally for 12 synthetic accounts. Threshold 3.991 ms. This is local work through persistence. It excludes remote service latency.

[Matched debug comparisons](Evidence/Performance/r12/README.md) against 3dea6f5 measured 8.346 → 1.334 ms and 91.283 → 3.817 ms for 12 and 48 accounts at 24 points. At 144 points the values were 61.126 → 7.850 ms and 1007.116 → 26.866 ms. These are different trial groups with substantial wall time variation. At the largest load reopen cost 15.149 → 20.685 ms and peak RSS increased 15.297 → 18.914 MiB. The first original 24-point trial failed timestamp equality on one original store and the repeat passed. Both are retained.

Seven short trials against R11 pooled to +1.97% and +0.78%, with one individual miss. Full histories changed +4.17% and −6.80%. Relative to R7, 24-point medians rose 13.84% and 13.18% and both exceeded the limit even after omitting any single trial. At 144 points the pooled increases were 10.16% and 6.59%. All 2,880 candidate stores passed, with 69,120 exact observation times, and 5,759 of 5,760 stores passed overall. Across 480 processes, elapsed time was 162.09 seconds and CPU time 107.19 seconds. Twelve further checks over 576 profiles verified timing order. The extra cost relative to R7 remains a performance objection. See the [sensitivity analysis](Evidence/Performance/r12/sensitivity.log).

---

## Archived verification at 1f4a040

**VERIFICATION INCOMPLETE.** Local arm64 build, macOS 27.3.1, Swift 6.4. The [original suite](Evidence/gate/baseline.log) passed 13 XCTest cases with automatic discovery isolated. The pristine [release build](Evidence/gate/original-build.log) passed. [Changes](Evidence/changes.tsv) cover 35 Swift source files, 25 test files, two scripts and the README.

## Rebuilt candidate

| Configuration | Passed | Failed | XCTest s | Build and test wall s |
|---|---:|---:|---:|---:|
| [Debug](Evidence/r11/debug.log) | 213 | 0 | 7.904 | 13.11 |
| [Release](Evidence/r11/release.log) | 213 | 0 | 7.910 | 31.17 |
| [Thread Sanitizer](Evidence/r11/thread.log) | 213 | 0 | 9.754 | 36.10 |
| [Address Sanitizer](Evidence/r11/address.log) | 213 | 0 | 11.900 | 35.03 |

The same 213 XCTest methods ran in each configuration, for 852 executions and 115.41 seconds of sequential wall time. The [case index](14-TEST-MATRIX.md) matches all four logs. No failed tests, production build warnings or sanitizer findings appeared. Swift Testing’s separate footer lists zero in this XCTest project. [Clean release](Evidence/r11/clean-release.log) built in 30.84 seconds, 31.69 wall, during other work. The original scenario survey remains 6 executed, 14 simulated, 35 partial and 8 blocked. Those counts track the earlier survey separately from automated cases.

[Equal timestamps](Evidence/r11/tie-baseline.log) failed 12 assertions on the prior build. A [first attempt](Evidence/r11/tie-before.log) had also simulated an unreadable cache. Using a readable file isolated the tie and preserved controls at adjacent seconds. [Profile ownership](Evidence/r11/owner-baseline.log) failed 32 assertions with the prior binding rules. [Same-interval repairs](Evidence/r11/series-before.log) failed 86 on 0579243. The [70-case tie](Evidence/r11/tie-after.log), [92-case owner](Evidence/r11/owner-fix.log) and [213-case combined](Evidence/r11/integration.log) checks passed. These cases use injected providers and disposable stores. Physical storage interruption, abrupt termination and two processes writing in the same commit window remain unverified.

| Other tests | Result | Limits |
|---|---:|---|
| [Hosted dashboard](Evidence/r11/ax.log) | 40/40 | Tree, actions and callbacks |
| [Settings and gauge](Evidence/r11/controls.log) | 56/56 | Two privacy presses returned false while the setting, value and tooltip changed |
| [Editor and window routing](Evidence/r11/windows.log) | 81/81 | Window doubles, plus all three intentional routing and cancellation mutations rejected |
| [Disclosure and pins](Evidence/r11/disclosure.log) | 24/24 | Open and collapsed states, repeated labels |
| [Discovery](Evidence/r11/discovery.log) | 15/15 | Explicit enrollment in disposable stores |
| [Provider waits](Evidence/r11/retry.log) | 71/71 | Before and after deadlines, stale credits around 35 minutes, both privacy modes |
| [Balance viewport](Evidence/r11/credit.log) | 8/8 | Collapsed single-account public and private cards, with age and deadline independently toggled |
| [Claude helper](Evidence/r11/helper.log) | 8/8 | Two folder choices and both appearances, resource present and absent |
| [Packaging races](Evidence/r11/packaging-race.log) | 16/16 | Real competing destinations with simulated signing |

The first eight rows total 303 hosted checks. The process-local opt-in in the test harnesses still emits deprecation warnings. [System assistive access](Evidence/r11/assistive.log) was false and permissions were left unchanged. Treat both false press returns as unresolved until a live user session verifies the behavior. The [remaining gates](19-REMAINING-IMPROVEMENTS.md) cover actual keyboard and VoiceOver journeys, live providers, Keychain, physical storage failure, distribution and hardware.

## Native views and package

I inspected the [first run](Evidence/r11/screens/welcome-light.png), [sample dashboard](Evidence/r11/screens/demo-dark.png), [many accounts](Evidence/r11/screens/many-light.png), [failure](Evidence/r11/screens/failure-dark.png), [privacy](Evidence/r11/screens/private-light.png), [setup](Evidence/r11/screens/add-light.png) and [settings](Evidence/r11/screens/accounts-dark.png) among [26 offscreen captures](Evidence/r11/screens/). Search, distinct account names and a named tightest limit are visible. The 398-point dashboard fits two full double-window cards before scrolling. Long titles can truncate. Account details remain visible in setup and Settings. The [five supplemental captures](Evidence/Retry/ax15/README.md) show how a stale balance differs from a recent one and where Python 3 is required. The earlier view had 67/71 wait checks and 55/56 Settings checks under the revised expectations. The [earlier single-card layout](Evidence/CreditLayout/before-both-private.png) clipped the amount in a 110-point viewport. The [revised view](Evidence/CreditLayout/after-both-private.png) provides 170 points for 161 points of content and retains the compact height for fresh readings. [Missing-resource guidance](Evidence/Helper/README.md) now points to the bundle and existing export folder. Neither speech nor physical focus was inferred from bitmaps.

The [ad hoc bundle](Evidence/r11/package.log) passed strict local signature verification, plist lint, resource comparison, refusal of a preexisting destination and [relative output](Evidence/r11/relative.log). Signing denial exited 9 with no output app. The executable grew from 2,709,968 to 3,938,464 bytes and the package occupied 5,644 KiB. Its executable SHA-256 was `b192256444d1be704463f8650185d8057f5ed1b2d8935e3bf05b2897003b64f5`. No review or learning file was packaged. The signature has no team identity.

[Three paused starts](Evidence/r11/launch.log) and [one fresh start](Evidence/r11/first-use.log) reached operating-system readiness in approximately 170, 71, 70 and 70 ms. All four exited gracefully with unchanged profiles and no usage files in verified disposable homes. The harness samples every 10 ms. It does not measure menu usability or network activity. Nothing was installed, published or submitted.

## Performance

The [11-batch short test](Evidence/r11/render.log) recorded a median 1.555 ms against 3.628 ms originally for 12 synthetic accounts. Threshold 3.991 ms. This is local work through persistence. It excludes remote service latency.

[Matched comparisons and trial details](Evidence/Performance/r11/README.md) used alternating warm debug processes. At 12 × 24, original → 1f4a040 median refresh was 9.641 → 1.594 ms. At 48 × 24 it was 142.503 → 5.542 ms. Reopening at 48 cost 3.130 → 4.935 ms and peak RSS rose 9.570 → 11.898 MiB. The 144-sample original had timestamp mismatches on both attempts. Both attempts are retained and excluded from the timing claims.

All seven short paired trials against 0579243 passed at both sizes. Pooled 12 and 48 deltas were +0.89% and −0.46%. At 144 samples they were −2.90% and +6.96%. Short trials against 4c8e2c8 pooled to +9.09% and +8.75%. Full depths pooled to −0.29% and +5.59%. Eight individual measurements against that older build missed the 10% limit. There were 5,184 fully validated store checks across 18 pairs of workloads. Counting the two interrupted groups, 5,757 of 5,760 stores passed and all 2,880 candidate stores passed. The complete 480 processes used 223.21 wall and 128.82 CPU seconds. Twelve additional timing-order controls across 576 profiles passed. Cold readiness, release latency, sustained energy and live services remain unmeasured.



---

## Archived verification at 0579243

**VERIFICATION INCOMPLETE.** Local arm64 build, macOS 27.3.1, Swift 6.4. The [original suite](Evidence/gate/baseline.log) passed 13 XCTest cases with automatic discovery isolated. The pristine [release build](Evidence/gate/original-build.log) passed. [Changes](Evidence/changes.tsv) cover 35 Swift source files, 24 test files, two scripts and the README.

## Rebuilt candidate

| Configuration | Passed | Failed | XCTest s | Build and test wall s |
|---|---:|---:|---:|---:|
| [Debug](Evidence/r10/debug.log) | 210 | 0 | 6.651 | 7.88 |
| [Release](Evidence/r10/release.log) | 210 | 0 | 7.631 | 33.62 |
| [Thread Sanitizer](Evidence/r10/thread.log) | 210 | 0 | 9.984 | 34.20 |
| [Address Sanitizer](Evidence/r10/address.log) | 210 | 0 | 7.342 | 22.22 |

The same 210 XCTest methods ran in each configuration, for 840 executions and 97.92 seconds of sequential wall time. The [case index](14-TEST-MATRIX.md) matches all four logs. No failed tests, production build warnings or sanitizer findings appeared. Swift Testing’s separate footer lists zero in this XCTest project. [Clean release](Evidence/r10/clean-release.log) built in 32.59 seconds, 33.60 wall, during other work. The original scenario survey remains 6 executed, 14 simulated, 35 partial and 8 blocked. Those counts track the earlier survey separately from automated cases.

The [earlier history restore](Evidence/r10/history-before.log) failed 20 assertions. [Identity and delayed repair](Evidence/r10/identity-before.log) failed 32, and the [concurrent and delayed observations](Evidence/r10/stale-before.log) failed 112. The [first integration run](Evidence/r10/trial.log) and [expired pin trial](Evidence/r10/trial2.log) exposed two assumptions that required separate treatment. X205 preserves the rule that unsuccessful checks cannot introduce an identifier. The newer-data check now applies to polls and leaves an explicit user edit in control. [All 210 cases](Evidence/r10/trial3.log) passed together before final qualification. Same-process engines, mocks and interrupted stores are covered. Simultaneous writes between check and commit by unrelated processes, real provider behavior and physical storage failure remain unverified.

| Other tests | Result | Limits |
|---|---:|---|
| [Hosted dashboard](Evidence/r10/ax.log) | 40/40 | Tree, actions and callbacks |
| [Settings and gauge](Evidence/r10/controls.log) | 56/56 | Two privacy presses returned false while the setting, value and tooltip changed |
| [Editor and window routing](Evidence/r10/windows.log) | 81/81 | Window doubles, plus all three intentional routing and cancellation mutations rejected |
| [Disclosure and pins](Evidence/r10/disclosure.log) | 24/24 | Open and collapsed states, repeated labels |
| [Discovery](Evidence/r10/discovery.log) | 15/15 | Explicit enrollment in disposable stores |
| [Provider waits](Evidence/r10/retry.log) | 71/71 | Before and after deadlines, stale credits around 35 minutes, both privacy modes |
| [Balance viewport](Evidence/r10/credit.log) | 8/8 | Collapsed single-account public and private cards, with age and deadline independently toggled |
| [Claude helper](Evidence/r10/helper.log) | 8/8 | Two folder choices and both appearances, resource present and absent |
| [Packaging races](Evidence/r10/packaging-race.log) | 16/16 | Real competing destinations with simulated signing |

The first eight rows total 303 hosted checks. The process-local opt-in in the test harnesses still emits deprecation warnings. [System assistive access](Evidence/r10/assistive.log) was false and permissions were left unchanged. Treat both false press returns as unresolved until a live user session verifies the behavior. The [remaining gates](19-REMAINING-IMPROVEMENTS.md) cover actual keyboard and VoiceOver journeys, live providers, Keychain, physical storage failure, distribution and hardware.

## Native views and package

I inspected the [first run](Evidence/r10/screens/welcome-light.png), [sample dashboard](Evidence/r10/screens/demo-dark.png), [many accounts](Evidence/r10/screens/many-light.png), [failure](Evidence/r10/screens/failure-dark.png), [privacy](Evidence/r10/screens/private-light.png), [setup](Evidence/r10/screens/add-light.png) and [settings](Evidence/r10/screens/accounts-dark.png) among [26 offscreen captures](Evidence/r10/screens/). Search, distinct account names and a named tightest limit are visible. The 398-point dashboard fits two full double-window cards before scrolling. Long titles can truncate. Account details remain visible in setup and Settings. The [five supplemental captures](Evidence/Retry/ax15/README.md) show how a stale balance differs from a recent one and where Python 3 is required. The earlier view had 67/71 wait checks and 55/56 Settings checks under the revised expectations. The [earlier single-card layout](Evidence/CreditLayout/before-both-private.png) clipped the amount in a 110-point viewport. The [revised view](Evidence/CreditLayout/after-both-private.png) provides 170 points for 161 points of content and retains the compact height for fresh readings. [Missing-resource guidance](Evidence/Helper/README.md) now points to the bundle and existing export folder. Neither speech nor physical focus was inferred from bitmaps.

The [ad hoc bundle](Evidence/r10/package.log) passed strict local signature verification, plist lint, resource comparison, refusal of a preexisting destination and [relative output](Evidence/r10/relative.log). Signing denial exited 9 with no output app. The executable grew from 2,709,968 to 3,937,152 bytes and the package occupied 5,644 KiB. Its executable SHA-256 was `b79446b6c4b1a328f9082c1080f7ffe33e78d7cfeaf3a3dc8e6c3cfebf1cff34`. No review or learning file was packaged. The signature has no team identity.

[Three paused starts](Evidence/r10/launch.log) and [one fresh start](Evidence/r10/first-use.log) reached operating-system readiness in approximately 158, 71, 59 and 120 ms. All four exited gracefully with unchanged profiles and no usage files in verified disposable homes. The harness samples every 10 ms. It does not measure menu usability or network activity. Nothing was installed, published or submitted.

## Performance

The [11-batch short test](Evidence/r10/render.log) recorded a median 1.418 ms against 3.628 ms originally for 12 synthetic accounts. Threshold 3.991 ms. This is local work through persistence. It excludes remote service latency.

| Profiles × samples | Median refresh ms original → 0579243 | Construct ms | Reopen ms | Median peak RSS MiB |
|---|---:|---:|---:|---:|
| 12 × 24 | 8.909 → 1.559 | 0.706 → 1.519 | 0.684 → 1.113 | 7.570 → 9.188 |
| 48 × 24 | 123.686 → 4.900 | 2.780 → 5.428 | 2.652 → 4.428 | 9.609 → 11.555 |
| 12 × 144 | 41.803 → 5.124 | 3.104 → 5.503 | 3.015 → 4.847 | 9.234 → 11.250 |
| 48 × 144 | 914.393 → 20.008 | 14.164 → 21.827 | 14.137 → 20.906 | 14.906 → 18.688 |

[Paired debug measurements](Evidence/Performance/r10/comparison.log) used identical inputs including source and identity markers. Original and earlier engines ignored unsupported fields. For the largest workload, total CPU for the six processes went from 29.09 to 2.65 seconds and refresh fell 97.81%. Reopen time increased by 6.769 ms and peak memory by 3.782 MiB. The original 50.59 seconds of elapsed time versus 29.09 CPU seconds signals substantial shared-host variation. Compare only within a trial group. These are local warm debug benchmarks, excluding live services, human interactions, release builds, battery life and long-running processes.

At 24 samples, seven R7 comparisons pooled to 1.722 → 1.840 ms (+6.88%) for 12 accounts and 4.660 → 5.046 (+8.28%) for 48. Four of seven individual 12-account trials and two of seven 48-account trials exceeded the 10% limit. The final three pooled above the limit at both sizes. Seven comparisons against R9 gave 1.808 → 1.864 ms (+3.12%) and 4.958 → 5.251 (+5.90%), with one individual 48-account miss. All four pooled comparisons passed. The 144-sample changes against R9 were −1.54% and −5.04%. Across 432 measured processes, 5,184 stores passed with 124,416 account instances in 134.39 wall seconds and 87.95 CPU seconds. Eight independent restoration controls using a 48-account store checked older and switched histories at both depths and preservation of 47 sibling accounts. The [receipt checker](Evidence/check_results.py) matched 41 source or harness inputs and a common debug archive across eight hosted runs. See [reproduction](21-SESSION-CONTINUITY.md). Historical observations follow by revision.

---

## Archived verification at 7e5526a

**VERIFICATION INCOMPLETE.** Local arm64 build, macOS 27.3.1, Swift 6.4. The [original suite](Evidence/gate/baseline.log) passed 13 XCTest cases with automatic discovery isolated. The pristine [release build](Evidence/gate/original-build.log) passed. [Changes](Evidence/changes.tsv) cover 35 Swift source files, 24 test files, two scripts and the README.

## Rebuilt candidate

| Configuration | Passed | Failed | XCTest s | Build and test wall s |
|---|---:|---:|---:|---:|
| [Debug](Evidence/r9/debug.log) | 204 | 0 | 8.539 | 11.93 |
| [Release](Evidence/r9/release.log) | 204 | 0 | 9.426 | 28.96 |
| [Thread Sanitizer](Evidence/r9/thread.log) | 204 | 0 | 6.933 | 19.42 |
| [Address Sanitizer](Evidence/r9/address.log) | 204 | 0 | 7.499 | 19.23 |

The same 204 XCTest methods ran in each configuration, for 816 executions and 79.54 seconds of sequential wall time. The [case index](14-TEST-MATRIX.md) matches all four logs. No failed tests, production build warnings or sanitizer findings appeared. Swift Testing’s separate footer lists zero in this XCTest project. [Clean release](Evidence/r9/clean-release.log) built in 21.86 seconds, 22.84 wall, during other work. The original scenario survey remains 6 executed, 14 simulated, 35 partial and 8 blocked. Those counts track the earlier survey separately from automated cases.

[Four stale writer regressions](Evidence/r9/baseline-final.log) failed 41 assertions on 306b2da. [Two new recovery cases](Evidence/r9/source-before.log) produced 162 failures before the cache correction. The [first integration trial](Evidence/r9/trial.log) found two tests still using unverified local sources. The [corrected trial](Evidence/r9/trial2.log) and final four builds all passed with source-bound positive fixtures and explicit negative controls. No test was removed. The new cases check poll completion, app stop during an unfinished batch, expiry, sibling updates, metadata-only edits and both old and current snapshot formats. They exercise same-process engines and sequential changes to disk. Simultaneous writes between a check and commit by separate processes, and power loss during a multi-file commit, remain unverified.

| Other tests | Result | Limits |
|---|---:|---|
| [Hosted dashboard](Evidence/r9/ax.log) | 40/40 | Tree, actions and callbacks |
| [Settings and gauge](Evidence/r9/controls.log) | 56/56 | Two privacy presses returned false while the setting, value and tooltip changed |
| [Editor and window routing](Evidence/r9/windows.log) | 81/81 | Window doubles, plus all three intentional routing and cancellation mutations rejected |
| [Disclosure and pins](Evidence/r9/disclosure.log) | 24/24 | Open and collapsed states, repeated labels |
| [Discovery](Evidence/r9/discovery.log) | 15/15 | Explicit enrollment in disposable stores |
| [Provider waits](Evidence/r9/retry.log) | 71/71 | Before and after deadlines, stale credits around 35 minutes, both privacy modes |
| [Balance viewport](Evidence/r9/credit.log) | 8/8 | Collapsed single-account public and private cards, with age and deadline independently toggled |
| [Claude helper](Evidence/r9/helper.log) | 8/8 | Two folder choices and both appearances, resource present and absent |
| [Packaging races](Evidence/r9/packaging-race.log) | 16/16 | Real competing destinations with simulated signing |

The first eight rows total 303 hosted checks. The process-local opt-in in the test harnesses still emits deprecation warnings. [System assistive access](Evidence/r9/assistive.log) was false and permissions were left unchanged. Treat both false press returns as unresolved until a live user session verifies the behavior. The [remaining gates](19-REMAINING-IMPROVEMENTS.md) cover actual keyboard and VoiceOver journeys, live providers, Keychain, physical storage failure, distribution and hardware.

## Native views and package

I inspected the [first run](Evidence/r9/screens/welcome-light.png), [sample dashboard](Evidence/r9/screens/demo-dark.png), [many accounts](Evidence/r9/screens/many-light.png), [failure](Evidence/r9/screens/failure-dark.png), [privacy](Evidence/r9/screens/private-light.png), [setup](Evidence/r9/screens/add-light.png) and [settings](Evidence/r9/screens/accounts-dark.png) among [26 offscreen captures](Evidence/r9/screens/). Search, distinct account names and a named tightest limit are visible. The 398-point dashboard fits two full double-window cards before scrolling. Long titles can truncate. Account details remain visible in setup and Settings. The [five supplemental captures](Evidence/Retry/ax15/README.md) show how a stale balance differs from a recent one and where Python 3 is required. The earlier view had 67/71 wait checks and 55/56 Settings checks under the revised expectations. The [earlier single-card layout](Evidence/CreditLayout/before-both-private.png) clipped the amount in a 110-point viewport. The [revised view](Evidence/CreditLayout/after-both-private.png) provides 170 points for 161 points of content and retains the compact height for fresh readings. [Missing-resource guidance](Evidence/Helper/README.md) now points to the bundle and existing export folder. Neither speech nor physical focus was inferred from bitmaps.

The [ad hoc bundle](Evidence/r9/package.log) passed strict local signature verification, plist lint, resource comparison, refusal of a preexisting destination and [relative output](Evidence/r9/relative.log). Signing denial exited 9 with no output app. The executable grew from 2,709,968 to 3,914,720 bytes and the package occupied 5,620 KiB. Its executable SHA-256 was `1867c2a32dbfa3672bf497ff4914e6e05982d14d1289c2b5195cadab30df6433`. No review or learning file was packaged. The signature has no team identity.

[Three paused starts](Evidence/r9/launch.log) and [one fresh start](Evidence/r9/first-use.log) reached operating-system readiness in approximately 131, 65, 44 and 58 ms. All four exited gracefully with unchanged profiles and no usage files in verified disposable homes. The harness samples every 10 ms. It does not measure menu usability or network activity. Nothing was installed, published or submitted.

## Performance

The [11-batch short test](Evidence/r9/render.log) recorded a median 0.799 ms against 3.628 ms originally for 12 synthetic accounts. Threshold 3.991 ms. This is local work through persistence. It excludes remote service latency.

| Profiles × samples | Median refresh ms original → 7e5526a | Construct ms | Reopen ms | Median peak RSS MiB |
|---|---:|---:|---:|---:|
| 12 × 24 | 9.627 → 1.557 | 0.676 → 1.467 | 0.708 → 1.102 | 7.578 → 9.039 |
| 48 × 24 | 118.894 → 3.959 | 2.268 → 4.269 | 2.301 → 3.598 | 8.891 → 10.898 |
| 12 × 144 | 40.444 → 4.352 | 2.871 → 4.218 | 2.424 → 3.713 | 9.234 → 10.445 |
| 48 × 144 | 536.754 → 14.751 | 11.124 → 16.410 | 10.816 → 15.825 | 14.156 → 15.703 |

The [alternating debug runs](Evidence/Performance/r9/comparison.log) used identical preloaded snapshots and series in each comparison. Each local account had a separate source. Newer builds paid an array conversion cost on first open. The largest refresh took 97.25% less time than the baseline. Aggregate CPU across the six processes at that load fell from 23.22 to 2.05 seconds. Reopening took 5.009 ms longer and median peak resident size grew 1.547 MiB. Treat the higher opening and memory costs as tradeoffs to profile. These are warm local measurements on a shared Mac. They exclude external requests, release-build memory, cold launch, user interaction, energy and endurance. The R8 fixtures used a common source per store. Compare revisions within the same measurement group.

[Seven R7 to R9 trials](Evidence/Performance/r9/comparison.log) at 24 samples gave increases of 5.81% for 12 accounts (1.318 → 1.394 ms) and 1.84% for 48 (3.899 → 3.971 ms). One of seven individual 12-account trials and two of seven 48-account trials exceeded the 10% limit. At 144 samples refresh fell 0.09% and 3.51%. Against R8 it fell 0.08% to 9.03% over the four workloads. The first 3,456 stores ran in 288 processes over 77.90 wall seconds and 61.19 CPU seconds.

Three further short-history comparisons per recent revision used the same binaries and inputs. All six passed the refresh limit at both sizes. The ten R7 comparisons pooled to **1.290 → 1.369 ms (+6.17%)** and **3.628 → 3.716 ms (+2.42%)** at 12 and 48 accounts. The aggregate met the median limit. The three individual misses remain recorded. Reopening rose 11.41% and 8.76%. Against R8, four short-history comparisons pooled to 1.285 → 1.262 ms (−1.78%) and 3.831 → 3.499 ms (−8.67%). Across all 18 trials, 5,184 of 5,184 stores passed validation, covering 124,416 account instances including 62,208 on 7e5526a. Total cost was 432 measured processes, 89.48 seconds wall and 69.69 seconds CPU. The timing limit applies to median refresh. Reopening costs still merit investigation.

[Separate restoration tests](Evidence/Performance/r9/restore.log) used copies with 48 accounts, 25 and 144 samples, older untagged caches, changed source destinations and concurrent siblings. All 12 scenarios passed, including checks of 576 resulting account rows. They are separate from the timing counts.

The [receipt checker](Evidence/check_results.py) reconciles the [case index](14-TEST-MATRIX.md), hosted checks, both launch digests and benchmark manifests. It matched 41 source and harness input hashes and found one common debug library across eight hosted runs. [Reproduction instructions](21-SESSION-CONTINUITY.md) describe the isolated fixtures. Historical observations follow by revision.

---

## Archived verification at 306b2da

**VERIFICATION INCOMPLETE.** Local arm64 build, macOS 27.3.1, Swift 6.4. The [original suite](Evidence/gate/baseline.log) passed 13 XCTest cases with automatic discovery isolated. The pristine [release build](Evidence/gate/original-build.log) passed. [Changes](Evidence/changes.tsv) cover 35 Swift source files, 24 test files, two scripts and the README.

## Rebuilt candidate

| Configuration | Passed | Failed | XCTest s | Build and test wall s |
|---|---:|---:|---:|---:|
| [Debug](Evidence/r8/debug.log) | 198 | 0 | 6.690 | 7.96 |
| [Release](Evidence/r8/release.log) | 198 | 0 | 5.970 | 32.96 |
| [Thread Sanitizer](Evidence/r8/thread.log) | 198 | 0 | 6.079 | 19.14 |
| [Address Sanitizer](Evidence/r8/address.log) | 198 | 0 | 6.871 | 23.23 |

The same 198 XCTest methods ran in each configuration, for 792 executions and 83.29 seconds of sequential wall time. The [case index](14-TEST-MATRIX.md) matches all four logs. No failed tests, production build warnings or sanitizer findings appeared. Swift Testing’s separate footer lists zero in this XCTest project. [Clean release](Evidence/r8/clean-release.log) built in 29.47 seconds, 30.38 wall, during other work. The original scenario survey remains 6 executed, 14 simulated, 35 partial and 8 blocked. Those counts track the earlier survey separately from automated cases.

The new [three source cases](Evidence/r8/source-before.log) initially failed 49 assertions. Five [reconnect checks](Evidence/r8/conflict-rerun.log) against 4c8e2c8 failed 43. The first change [failed an existing test](Evidence/r8/source-attempt.log) by pruning a paused account’s unpaired history. Preserving that series out of sight fixed the regression. [52 focused tests](Evidence/r8/focused.log) and all four full runs now pass. The new cases cover exact rollback, accepted and rejected reconnects, a newer sibling in memory or on disk, stale metadata, interrupted storage, selective backup restoration, shared emails and reused Cockpit keys. Locks cover one process. Sudden power loss and simultaneous independent app processes remain separate tests.

| Other tests | Result | Limits |
|---|---:|---|
| [Hosted dashboard](Evidence/r8/ax.log) | 40/40 | Tree, actions and callbacks |
| [Settings and gauge](Evidence/r8/controls.log) | 56/56 | Two privacy presses returned false while the setting, value and tooltip changed |
| [Editor and window routing](Evidence/r8/windows.log) | 81/81 | Window doubles, plus all three intentional routing and cancellation mutations rejected |
| [Disclosure and pins](Evidence/r8/disclosure.log) | 24/24 | Open and collapsed states, repeated labels |
| [Discovery](Evidence/r8/discovery.log) | 15/15 | Explicit enrollment in disposable stores |
| [Provider waits](Evidence/r8/retry.log) | 71/71 | Before and after deadlines, stale credits around 35 minutes, both privacy modes |
| [Balance viewport](Evidence/r8/credit.log) | 8/8 | Collapsed single-account public and private cards, with age and deadline independently toggled |
| [Claude helper](Evidence/r8/helper.log) | 8/8 | Two folder choices and both appearances, resource present and absent |
| [Packaging races](Evidence/r8/packaging-race.log) | 16/16 | Real competing destinations with simulated signing |

The first eight rows total 303 hosted checks. The process-local opt-in in the test harnesses still emits deprecation warnings. [System assistive access](Evidence/r8/assistive.log) was false and permissions were left unchanged. Treat both false press returns as unresolved until a live user session verifies the behavior. The [remaining gates](19-REMAINING-IMPROVEMENTS.md) cover actual keyboard and VoiceOver journeys, live providers, Keychain, physical storage failure, distribution and hardware.

## Native views and package

I inspected the [first run](Evidence/r8/screens/welcome-light.png), [sample dashboard](Evidence/r8/screens/demo-dark.png), [many accounts](Evidence/r8/screens/many-light.png), [failure](Evidence/r8/screens/failure-dark.png), [privacy](Evidence/r8/screens/private-light.png), [setup](Evidence/r8/screens/add-light.png) and [settings](Evidence/r8/screens/accounts-dark.png) among [26 offscreen captures](Evidence/r8/screens/). Search, distinct account names and a named tightest limit are visible. The 398-point dashboard fits two full double-window cards before scrolling. Long titles can truncate. Account details remain visible in setup and Settings. The [five supplemental captures](Evidence/Retry/ax15/README.md) show how a stale balance differs from a recent one and where Python 3 is required. The earlier view had 67/71 wait checks and 55/56 Settings checks under the revised expectations. The [earlier single-card layout](Evidence/CreditLayout/before-both-private.png) clipped the amount in a 110-point viewport. The [revised view](Evidence/CreditLayout/after-both-private.png) provides 170 points for 161 points of content and retains the compact height for fresh readings. [Missing-resource guidance](Evidence/Helper/README.md) now points to the bundle and existing export folder. Neither speech nor physical focus was inferred from bitmaps.

The [ad hoc bundle](Evidence/r8/package.log) passed strict local signature verification, plist lint, resource comparison, refusal of a preexisting destination and [relative output](Evidence/r8/relative.log). Signing denial exited 9 with no output app. The executable grew from 2,709,968 to 3,888,960 bytes and the package occupied 5,596 KiB. Its executable SHA-256 was `d2edcb823416bd0c1e3fa9c2e326d57cfa95d9359823eedafeee3e6032a05597`. No review or learning file was packaged. The signature has no team identity.

[Three paused starts](Evidence/r8/launch.log) and [one fresh start](Evidence/r8/first-use.log) reached operating-system readiness in approximately 152, 63, 51 and 38 ms. All four exited gracefully with unchanged profiles and no usage files in verified disposable homes. The harness samples every 10 ms. It does not measure menu usability or network activity. Nothing was installed, published or submitted.

## Performance

The [11-batch short test](Evidence/r8/render.log) recorded a median 0.934 ms against 3.628 ms originally for 12 synthetic accounts. Threshold 3.991 ms. This is local work through persistence. It excludes remote service latency.

| Profiles × samples | Median refresh ms original → 306b2da | Construct ms | Reopen ms | Median peak RSS MiB |
|---|---:|---:|---:|---:|
| 12 × 24 | 16.928 → 2.742 | 0.899 → 1.630 | 1.060 → 1.664 | 7.695 → 9.125 |
| 48 × 24 | 164.376 → 5.971 | 2.790 → 3.811 | 2.848 → 4.279 | 8.969 → 10.672 |
| 12 × 144 | 39.794 → 4.558 | 2.719 → 3.939 | 2.765 → 4.052 | 8.734 → 10.578 |
| 48 × 144 | 651.926 → 17.351 | 11.262 → 15.531 | 11.064 → 15.567 | 13.516 → 16.336 |

The [paired runs](Evidence/Performance/r8/README.md) compare warm debug binaries using fresh stores. At the largest load, the median refresh time fell by 97.3%. Reopening cost 4.503 ms more and the median peak resident size increased 2.82 MiB. CPU over six processes per side fell from 23.44 to 2.03 seconds. Wall time varied with load on this shared host. Compare only within an alternating run. Setup, real service calls, release-build memory, idle energy, cold launch, human task time and 48-hour endurance are outside this measurement.

The comparison with 4c8e2c8 found a performance regression. Over seven alternating trials at 24 samples, median refresh rose 4.455 → 4.983 ms at 48 accounts (+11.86%) and 1.779 → 1.931 ms at 12 (+8.53%). The 144-sample increases were 3.6% and 0.3% respectively. Including 1,728 additional short trials, all 2,880 stores passed checks across 69,120 account instances, with 34,560 source checks on the candidate. The measured processes used 55.80 CPU seconds and 84.02 wall seconds.

The [receipt checker](Evidence/check_results.py) reconciles the [case index](14-TEST-MATRIX.md), the hosted results, both launch digests and the benchmark file manifests. It matched 41 source and harness input hashes and found a common debug library hash across eight hosted runs. [Reproduction instructions](21-SESSION-CONTINUITY.md) describe the isolated fixtures. Older observations follow by revision.

---

## Archived verification at 4c8e2c8

**VERIFICATION INCOMPLETE.** Local arm64 build, macOS 27.3.1, Swift 6.4. The [original suite](Evidence/gate/baseline.log) passed 13 XCTest cases with automatic discovery isolated. The pristine [release build](Evidence/gate/original-build.log) passed. [Changes](Evidence/changes.tsv) cover 35 Swift source files, 24 test files, two scripts and the README.

## Rebuilt candidate

| Configuration | Passed | Failed | XCTest s | Build and test wall s |
|---|---:|---:|---:|---:|
| [Debug](Evidence/r7/debug.log) | 188 | 0 | 5.761 | 7.67 |
| [Release](Evidence/r7/release.log) | 188 | 0 | 7.081 | 29.42 |
| [Thread Sanitizer](Evidence/r7/thread.log) | 188 | 0 | 5.537 | 19.81 |
| [Address Sanitizer](Evidence/r7/address.log) | 188 | 0 | 5.593 | 13.57 |

The same 188 XCTest methods ran in each configuration, for 752 executions and 70.47 seconds of sequential wall time. The [case index](14-TEST-MATRIX.md) matches all four logs. No failed tests, production build warnings or sanitizer findings appeared. Swift Testing’s separate footer lists zero in this XCTest project. [Clean release](Evidence/r7/clean-release.log) built in 38.00 seconds, 38.93 wall, during other work. The original scenario survey remains 6 executed, 14 simulated, 35 partial and 8 blocked. Those counts track the earlier survey separately from automated cases.

Two [new recovery cases](Evidence/r7/source-before.log) caught 84 failed assertions under the previous ownership logic during development. [All 29 focused cases](Evidence/r7/source-after.log) then passed. The guard keeps a replacement folder’s stale cache hidden across an offline check, separates cleared and unavailable account lists from explicit removal, and defers retirement of pending ownership until the new cache and history reach storage. A stale editor must reopen before overwriting independent repairs. The mocks cannot establish actual provider identity or cross-process locking.

| Other tests | Result | Limits |
|---|---:|---|
| [Hosted dashboard](Evidence/r7/ax.log) | 40/40 | Tree, actions and callbacks |
| [Settings and gauge](Evidence/r7/controls.log) | 56/56 | Two privacy presses returned false while the setting, value and tooltip changed |
| [Editor and window routing](Evidence/r7/windows.log) | 81/81 | Window doubles, plus all three intentional routing and cancellation mutations rejected |
| [Disclosure and pins](Evidence/r7/disclosure.log) | 24/24 | Open and collapsed states, repeated labels |
| [Discovery](Evidence/r7/discovery.log) | 15/15 | Explicit enrollment in disposable stores |
| [Provider waits](Evidence/r7/retry.log) | 71/71 | Before and after deadlines, stale credits around 35 minutes, both privacy modes |
| [Packaging races](Evidence/r7/packaging-race.log) | 16/16 | Real competing destinations with simulated signing |

The first six rows total 287 hosted checks. The process-local opt-in in the test harnesses still emits deprecation warnings. [System assistive access](Evidence/r7/assistive.log) was false and permissions were left unchanged. Treat both false press returns as unresolved until a live user session verifies the behavior. The [remaining gates](19-REMAINING-IMPROVEMENTS.md) cover actual keyboard and VoiceOver journeys, live providers, Keychain, physical storage failure, distribution and hardware.

## Native views and package

I inspected the [first run](Evidence/r7/screens/welcome-light.png), [sample dashboard](Evidence/r7/screens/demo-dark.png), [many accounts](Evidence/r7/screens/many-light.png), [failure](Evidence/r7/screens/failure-dark.png), [privacy](Evidence/r7/screens/private-light.png), [setup](Evidence/r7/screens/add-light.png) and [settings](Evidence/r7/screens/accounts-dark.png) among [26 offscreen captures](Evidence/r7/screens/). Search, distinct account names and a named tightest limit are visible. The 398-point dashboard fits two full double-window cards before scrolling. Long titles can truncate. Account details remain visible in setup and Settings. The [five supplemental captures](Evidence/Retry/ax15/README.md) show how a stale balance differs from a recent one and where Python 3 is required. The earlier view had 67/71 wait checks and 55/56 Settings checks under the revised expectations. Neither speech nor physical focus was inferred from bitmaps.

The [ad hoc bundle](Evidence/r7/package.log) passed strict local signature verification, plist lint, resource comparison, refusal of a preexisting destination and [relative output](Evidence/r7/relative.log). Signing denial exited 9 with no output app. The executable grew from 2,709,968 to 3,860,608 bytes and the package occupied 5,568 KiB. Its executable SHA-256 was `4ab0d38b8cad359cdcc9b993442d048b64b1050829c5cc670e057e6cd9389ab6`. No review or learning file was packaged. The signature has no team identity.

[Three paused starts](Evidence/r7/launch.log) and [one fresh start](Evidence/r7/first-use.log) reached operating-system readiness in approximately 117, 59, 35 and 37 ms. All four exited gracefully with unchanged profiles and no usage files in verified disposable homes. The harness samples every 10 ms. It does not measure menu usability or network activity. Nothing was installed, published or submitted.

## Performance

The [11-batch short test](Evidence/r7/render.log) recorded a median 1.349 ms against 3.628 ms originally for 12 synthetic accounts. Threshold 3.991 ms. This is local work through persistence. It excludes remote service latency.

| Profiles × history samples | Median refresh ms original → 4c8e2c8 | Construct ms | Reopen ms | Median peak RSS MiB |
|---|---:|---:|---:|---:|
| 12 × 24 | 7.878 → 1.241 | 0.554 → 0.776 | 0.594 → 0.792 | 7.555 → 8.742 |
| 48 × 24 | 84.382 → 3.229 | 2.019 → 2.637 | 2.047 → 2.718 | 8.711 → 10.281 |
| 12 × 144 | 31.004 → 3.505 | 2.389 → 3.088 | 2.362 → 3.047 | 8.633 → 10.094 |
| 48 × 144 | 477.074 → 12.969 | 10.255 → 13.441 | 9.585 → 13.356 | 13.234 → 15.375 |

The [matched warm debug experiment](Evidence/Performance/r7/README.md) checked 1,152 stores and 27,648 synthetic account instances across 96 measured processes. The original version and the R6 control each account for half the comparison cycles, including their respective candidate runs. [Recalculation](Evidence/Performance/r7/comparison.log) shows every original comparison improved refresh. Every construction and reopening comparison against the original took longer. At the largest load the revised build needed 2.14 MiB more median peak memory and its six-process CPU total fell from 21.01 to 1.83 seconds. The four refresh changes against efd775d were +0.3%, −2.0%, +2.0% and −4.0% in table order. None exceeded the 10% refresh ceiling. R6’s earlier miss and three follow-up measurements are retained below. None of these trials measures cold launch, actual provider latency, energy, human task time or release-build memory.

[Reproduction and continuity](21-SESSION-CONTINUITY.md) describes the isolated fixtures. The earlier reports are preserved by revision.

---

## Archived verification at efd775d

**VERIFICATION INCOMPLETE.** The candidate is a local arm64 development build on macOS 27.3.1 with Apple Swift 6.4. The original 3dea6f5 export passed 13 cases with provider discovery disabled. A separate original release build used untouched source. Source changes are listed in [changes.tsv](Evidence/changes.tsv).

## Regression and package checks

| Candidate run | Passed | Failed | XCTest seconds | Wall seconds |
|---|---:|---:|---:|---:|
| [Debug](Evidence/r6/debug.log) | 182 | 0 | 7.645 | 9.97 |
| [Release](Evidence/r6/release.log) | 182 | 0 | 6.645 | 31.06 |
| [Thread Sanitizer](Evidence/r6/thread.log) | 182 | 0 | 6.765 | 26.06 |
| [Address Sanitizer](Evidence/r6/address.log) | 182 | 0 | 7.752 | 29.23 |

All four configurations executed the same 182 XCTest methods, 728 executions in 96.32 seconds of sequential build and test time. The separate Swift Testing runner discovered zero cases. No warning or error appeared in these four logs. [Clean release](Evidence/r6/clean-release.log) built in 38.05 seconds, 39.22 seconds wall. See [the original matrix and all case IDs](14-TEST-MATRIX.md). The earlier workflow survey recorded 6 executed, 14 simulated, 35 partial and 8 blocked scenarios. These categories remain historical. Additional fixture coverage does not certify a live journey.

Two new ownership tests produced [nine assertion failures](Evidence/r6/owner-before.log) against 9332820. The previous [interrupted build](Evidence/r6/interrupted.log) ended before tests and has no result. Both cases passed on efd775d, together with coverage of credit-only observations, unavailable storage across shutdown, malformed identity recovery metadata, preservation of a separately renamed profile, held siblings, removal and two reopens. See [correction log](15-CORRECTION-LOG.md) for earlier attempts. The provider transport and credential operations use controlled doubles.

| Additional evidence | Result and interpretation |
|---|---|
| [Dashboard](Evidence/r6/ax.log) | 40/40 hosted tree and callback checks |
| [Settings and gauge](Evidence/r6/controls.log) | 56/56. The two privacy presses returned false even though the state, accessible value and tooltip changed. This remains a live accessibility check. |
| [Editor and discovery routing](Evidence/r6/windows.log) | 81/81 with window doubles. Three deliberate mutations rejected. The actual profile save after reorder is covered separately in AccountSetupConnectionTests. |
| [Disclosure and pins](Evidence/r6/disclosure.log) | 24/24 |
| [Discovery and consent](Evidence/r6/discovery.log) | 15/15. Real file-denial fixtures run in DiscoveryRecoveryTests. |
| [Provider waits](Evidence/r6/retry.log) | 41/41. Checks before and after expiration, without using a live provider. |
| [Contention and denial](Evidence/r6/packaging-race.log) | 16/16. Signing and verification were simulated with real filesystem interleavings. |

The first six rows total 257 assertions. Five harnesses warn about the deprecated process-local accessibility opt-in. [System assistive access](Evidence/r6/assistive.log) remained false. No user permission was changed.

The [strict ad hoc signing check](Evidence/r6/package.log), helper comparison, plist lint, repeat-destination refusal and [relative location](Evidence/r6/relative.log) passed. The script exited 9 on simulated signing denial without leaving a bundle at the destination. Review and learning records are absent from the package. The executable grew from 2,709,968 to 3,839,424 bytes. The bundle occupied 5,548 KiB. Its executable SHA-256 was `7e82644ef989c639b1ca58c4cc89ee7e6e2ff1856939a5fc00559c7e4ae1f2e5`.

The local [three paused starts](Evidence/r6/launch.log) and [one clean first start](Evidence/r6/first-use.log) reached operating-system readiness at approximately 144, 69, 59 and 50 ms. Each used a verified disposable home, exited cleanly and preserved profiles without generating usage files. These checks have about 10 ms resolution and did not measure usable menu latency or network requests. No installation or public submission took place.

## Visual and assistive evidence

The [26 captured views](Evidence/r6/screens/) show 13 states in both appearances. [First use](Evidence/r6/screens/welcome-dark.png) offers manual, selective local or sample setup. The [sample dashboard](Evidence/r6/screens/demo-light.png) shows the same tightest limit as 14% remaining or [86% used](Evidence/r6/screens/used-dark.png). [Private mode](Evidence/r6/screens/private-light.png) omits labels and addresses. Settings and setup still identify profiles. Two full cards fit before scrolling and long names can truncate.

Six additional captures from the view-specific harnesses compare [Settings before](Evidence/Controls/settings-wait.png) and [after expiry](Evidence/Controls/settings-ready.png), an [empty public card](Evidence/Retry/public-wait.png) and its [ready state](Evidence/Retry/public-ready.png), and a [private retained reading](Evidence/Retry/private-wait.png) and [ready state](Evidence/Retry/private-ready.png). These view checks used the same revised source against an earlier core. The integrated run above repeated the behavior checks. There is no claim of live voice feedback, physical keyboard completion or human testing.

## Performance and limits

| Profiles × history depth | Refresh ms original → efd775d | Construct ms | Reopen ms | Peak RSS MiB |
|---|---:|---:|---:|---:|
| 12 × 24 | 13.862 → 2.200 | 1.172 → 1.272 | 1.136 → 1.387 | 7.77 → 8.84 |
| 48 × 24 | 156.385 → 5.727 | 3.501 → 4.482 | 3.819 → 4.806 | 9.15 → 10.69 |
| 12 × 144 | 50.068 → 5.909 | 3.795 → 4.913 | 3.915 → 4.742 | 9.30 → 10.69 |
| 48 × 144 | 1,422.704 → 40.555 | 18.171 → 33.187 | 16.764 → 26.357 | 15.06 → 17.52 |

The [matched debug protocol](Evidence/Performance/r6/README.md) compared 576 warm cycles against the original and 576 more against 9332820. It checked 27,648 synthetic account instances on disk. The newest build refreshed faster in all 24 original pairs but used more memory and took longer to construct and reopen. Under the heaviest original workload, summed CPU fell from 29.92 to 2.54 seconds across six processes per side. Concurrent builds and testing produced substantial wall-time variation. The benchmark excludes live-provider delay, release performance and cold launch.

In the comparison to 9332820, 12 accounts with full histories took 3.464 → 3.972 ms, a 14.7% increase of 0.508 ms. Five of six pairs were slower, outside the board's 10% target. The other three changes were +0.9%, +4.1% and +2.9%. The [separate short workload](Evidence/r6/short.log) showed 5.398 → 1.275 ms over 66 refreshes per build against the original. The independent [render run](Evidence/r6/render.log) gave 1.620 ms, versus 3.628 ms originally.

Three [same-binary repeats](Evidence/Performance/r6/recheck/README.md) of the missed 12-account case gave increases of 3.56%, 1.92% and 0.74%. The pooled medians across 384 cycles per build were 3.977 → 4.129 ms (+3.83%). The full-history 48-account comparison with the original at lower contention gave 602.088 → 15.638 ms. Peak RSS increased from 14.43 to 16.89 MiB, construction from 11.556 to 15.507 ms and reopening from 11.601 to 15.661 ms. R6 included 2,304 checked cycles across the main and repeat workloads.

The [release gates](19-REMAINING-IMPROVEMENTS.md) remain mandatory. Use the four commands and harness links under the earlier reproduction instructions with a distinct scratch location per sanitizer. New harnesses also cover earlier cases.

---

## Archived verification at 9332820

**VERIFICATION INCOMPLETE.** macOS 27.3.1, Apple silicon, Swift 6.4. The same local application source was used for all Round 5 checks. The [case index](14-TEST-MATRIX.md) maps X001 through X172. The original [13 tests](Evidence/gate/baseline.log) ran in an isolated export with local discovery disabled. The original [production build](Evidence/gate/original-build.log) used pristine source.

## What ran

| Configuration | Unique cases passed | Failures | XCTest seconds | Wall seconds |
|---|---:|---:|---:|---:|
| [Debug](Evidence/finish/debug.log) | 172 | 0 | 5.987 | 7.56 |
| [Release](Evidence/finish/release.log) | 172 | 0 | 6.894 | 31.92 |
| [Thread Sanitizer](Evidence/finish/thread.log) | 172 | 0 | 5.908 | 21.46 |
| [Address Sanitizer](Evidence/finish/address.log) | 172 | 0 | 6.021 | 14.79 |

There are 688 successful XCTest executions, 172 distinct methods and no warnings or errors in these four logs. Sequential wall time including incremental builds was 75.73 s. The zero-case Swift Testing footer is a separate runner. A [fresh release build](Evidence/finish/clean-release.log) took 22.84 s in SwiftPM and 23.73 s wall time. The case list, controls, counts and executable hash were reconciled across receipts. See [earlier failures and corrections](15-CORRECTION-LOG.md).

| Auxiliary check | Result | What it establishes |
|---|---:|---|
| [Dashboard](Evidence/finish/ax.log) | 40/40 | Native hosted accessibility tree, onboarding, preview, hidden values and warnings |
| [Settings and gauge](Evidence/finish/controls.log) | 50/50 | Labels, tooltips, confirmation and state transitions. Two privacy AXPress calls returned false despite state changes. |
| [Window routing](Evidence/finish/windows.log) | 66/66 | Controller behavior with window doubles. Reorder, privacy, duplicate paused titles and retained drafts. Three intentional mutations were also rejected. |
| [Disclosure](Evidence/finish/disclosure.log) | 24/24 | Useful expansion, generated account names, pin targets and Settings values |
| [Local selection](Evidence/finish/discovery.log) | 15/15 | Seven synthetic scan outcomes, 11 presses, preservation of selection and one explicit import |
| [Private and public waits](Evidence/finish/retry.log) | 37/37 | Two actions disabled before the deadline and callable after expiry. Exact transition latency remains unknown. [Earlier runs](Evidence/Retry/README.md) scored 21 then 27. |
| [Packaging under contention](Evidence/finish/packaging-race.log) | 16/16 | Absolute and relative paths, late output, signing and verification failures. Real filesystem operations with tool doubles. [Previous result](Evidence/PackagingRace/before.log) was 10/16. |

The first six rows total 232 hosted or simulated assertions. Five of the harnesses warned about a deprecated process-local accessibility opt-in. [System assistive access](Evidence/finish/assistive.log) was false. The original 63-scenario ledger had 6 executed, 14 simulated, 35 partial and 8 blocked. Improvements above qualify particular steps. A completed end-to-end desktop workflow still needs live evidence.

## Local package and user experience

The [ad hoc development package](Evidence/finish/package.log) passed plist lint, strict signature verification, helper byte comparison, content inventory and existing-output refusal. Injected signing failure exited 9 without publishing a bundle. The [relative path check](Evidence/finish/relative.log) passed. The arm64 executable grew from 2,709,968 to 3,782,544 bytes. The app occupied 5,492 KiB with neither review nor learning files. SHA-256 of the executable is `6a67aa8bd426243445f53f8d01b78a8514351323fb95d26223b9caf665318f89`.

[Three paused starts](Evidence/finish/launch.log) reached OS readiness at approximately 141, 60 and 73 ms. [Empty first use](Evidence/finish/first-use.log) took 39 ms. Each exited 0 on graceful termination and preserved account state without writing usage files. The harness preflight checked the disposable home. Timing resolution was about 10 ms. Neither network activity nor time to the first usable menu was measured.

The [26 offscreen captures](Evidence/finish/screens/) include 13 views in both appearances. [First use](Evidence/finish/screens/welcome-light.png) offers connection, local selection and sample data. [Multiple accounts](Evidence/finish/screens/many-dark.png) show the tightest window and a search field. Two full cards fit in the compact view, with the next partially visible. [An unavailable account](Evidence/finish/screens/failure-light.png) separates Retry from Edit Connection and dates the old reading. Long labels can truncate. [Private mode](Evidence/finish/screens/private-dark.png) hides names in the dashboard. Setup and Settings still display identifying data. See the [UX](06-UX-UI-REVIEW.md) and [accessibility](09-ACCESSIBILITY-REVIEW.md) reports for observations and limits.

## Measured costs and benefits

| Profiles × samples | Refresh ms before → after | Construct ms | Reopen ms | Peak RSS MiB |
|---|---:|---:|---:|---:|
| 12 × 24 | 14.222 → 2.032 | 0.752 → 0.966 | 0.783 → 1.038 | 7.70 → 8.77 |
| 48 × 24 | 244.967 → 6.712 | 2.544 → 3.517 | 2.582 → 3.455 | 9.12 → 10.23 |
| 12 × 144 | 38.676 → 4.270 | 2.899 → 3.819 | 2.820 → 3.732 | 9.30 → 10.33 |
| 48 × 144 | 574.721 → 14.366 | 11.035 → 14.451 | 10.693 → 14.567 | 14.39 → 16.09 |

The [paired study](Evidence/Performance/finish/README.md) checked 1,152 warm debug cycles across 96 processes, including 576 direct controls against Round 4. All 27,648 synthetic account instances passed readback. Aggregate CPU fell in each original comparison. All four matched refresh medians met the 10% limit. Construction, reopening and process memory rose at all four loads. Directly against Round 4, one refresh median rose 2.7% and three fell. Release tests and packaging overlapped parts of the study. Live provider latency, release CPU and energy, cold launch, UI frame times and older hardware remain unmeasured.

**Outlying result retained.** The [short render run](Evidence/finish/render.log) recorded 4.414 ms against the original 3.628 ms, outside the 10% allowance if compared in isolation. To test repeatability we ran the same 12-profile, 11-refresh prefix in [six alternating process pairs](Evidence/Performance/repeat.py). Across [66 refreshes per build](Evidence/Performance/repeat.log), original and candidate medians were 4.108 and 0.798 ms. The slowdown did not reproduce in matched trials. Its cause is undetermined. Do not use the short run to predict live responsiveness.

## Reproduction and release limits

From the project root, the four test commands are `swift test`, `swift test -c release`, `swift test --sanitize=thread` and `swift test --sanitize=address`. Use distinct scratch paths for sanitizer builds. Repeat with the [matrix](14-TEST-MATRIX.md#repeating-and-extending-the-evidence), [launch harness](Evidence/Launch/README.md), [discovery](Evidence/Discovery/README.md), [wait](Evidence/Retry/README.md) and [contention](Evidence/PackagingRace/README.md) instructions. [Required platform checks](19-REMAINING-IMPROVEMENTS.md) still block release. No installation or external submission occurred.

---

## Archived verification at 2ced119

**Verification incomplete.** The local application sources at 0216307 are identical to 2ced119, which changes one test. The subject is ShadowTracker on one Apple silicon Mac with macOS 27.3.1 and Swift 6.4. A clean 1.3.0 checkout at 3dea6f5 is the baseline. The evidence separates real processes, interactive host tests, recorded control invocations, mock providers and unexecuted field work.

## Builds and regression

| Local run | Distinct tests | Failed | XCTest seconds | Wall seconds |
|---|---:|---:|---:|---:|
| [Original export with discovery isolated](Evidence/gate/baseline.log) | 13 | 0 | 0.028 | 13.89 |
| [Debug](Evidence/close/debug.log) | 155 | 0 | 6.213 | 8.59 |
| [Release](Evidence/close/release.log) | 155 | 0 | 7.072 | 34.33 |
| [Thread Sanitizer](Evidence/close/thread.log) | 155 | 0 | 4.893 | 18.89 |
| [Address Sanitizer](Evidence/close/address.log) | 155 | 0 | 5.316 | 19.95 |

The same 155 test names passed in all four final logs, 620 executions over 81.76 seconds of sequential wall time. Each matches an X-number in the [test matrix](14-TEST-MATRIX.md). No compiler warning appeared in these four runs. The zero-case footer belongs to the separate Swift Testing runner. Incremental build times vary with cache state. See [corrections and earlier failures](15-CORRECTION-LOG.md), including one intermediate 155-test run with a failed descendant file check. The replacement handshake preserved the original parent deadline and assertions. Check the [three focused repeats](Evidence/qualify/descendant-retakes.log).

The original customer matrix contains 63 wider scenarios, with 6 executed, 14 simulated, 35 partial and 8 fully blocked in the original pass. Supplemental results below cover individual pieces. No blocked desktop case gets a pass from a component test. No complete live-provider or assistive journey was observed.

## Package and behavior

- The [arm64 development app](Evidence/close/package.log) passed plist validation, strict ad hoc signature verification, helper comparison and inventory. Neither the review folder nor learning notes appear in the package. The executable grew from 2,709,968 to 3,695,344 bytes and the local bundle occupied 5,408 KiB. Repeating the destination preserved the existing bundle and exited 1. Simulated signing denial exited 9 with no new bundle. A [relative output path](Evidence/close/relative.log) worked from the workspace root. SwiftPM lock contention affected elapsed packaging time.
- The packaged SHA-256 is b4240945fc8c33f04c9f6b08672e6c91cce82f7c4fb48358c5403d7404b49b37 for the executable. [Three paused launches](Evidence/close/launch.log) reached OS readiness after approximately 136, 60 and 48 ms. [One first use](Evidence/close/first-use.log) did so after 48 ms. All four closed gracefully with unchanged profiles and no new usage files in separate test homes. Timing has approximately 10 ms resolution. It excludes time to a usable menu or first successful provider check. The launch harness did not observe network traffic.
- [Dashboard](Evidence/close/ax.log) passed 40 checks, [Settings and gauge](Evidence/close/controls.log) 50, [window routing](Evidence/close/windows.log) 49 and [disclosure](Evidence/close/disclosure.log) 24. Three negative controls detected wrong editor routing and missing guards on cancellation and preview. An earlier [matched disclosure comparison](Evidence/Disclosure/README.md) observed 8 failures out of 24 before correction and 0 afterwards. The app’s privacy state and tooltip both changed as expected, but AXPress returned false on two toggles. Three host harnesses use a deprecated process-local accessibility opt-in. [Assistive access](Evidence/close/assistive.log) was false. Real VoiceOver, pointer and keyboard completion are still required.
- The current [26 hosted captures](Evidence/close/screens/) cover 13 states in light and dark. [First use](Evidence/close/screens/welcome-light.png) offers opt-in local selection, manual setup or samples. The same account reads 14% left in [Remaining](Evidence/close/screens/demo-light.png) and 86% used in [Used](Evidence/close/screens/used-dark.png). [Privacy](Evidence/close/screens/private-dark.png) hides identifying details. [Offline and missing connection](Evidence/close/screens/failure-light.png) offer distinct actions. Two complete multi-window cards fit the compact comparison view. The next card continues below the fold. Long labels can truncate. Native focus, animation, larger text and different screen sizes require a desktop pass.

## Performance and costs

| Accounts × samples | Refresh ms before → after | Construct ms | Reopen ms | Median peak RSS MiB |
|---|---:|---:|---:|---:|
| 12 × 24 | 12.663 → 2.250 | 1.054 → 1.344 | 1.031 → 1.245 | 7.70 → 8.78 |
| 48 × 24 | 132.950 → 5.710 | 3.214 → 4.748 | 3.265 → 4.618 | 9.16 → 10.55 |
| 12 × 144 | 49.239 → 5.020 | 3.396 → 4.228 | 3.644 → 4.231 | 9.33 → 10.55 |
| 48 × 144 | 716.104 → 18.093 | 13.897 → 18.444 | 13.016 → 19.988 | 15.05 → 17.01 |

The [matched protocol and data](Evidence/Performance/close/README.md) verified 576 workload cycles against the original and 576 additional cycles against 544ba1d. Warm debug fixtures exclude service latency. Median refresh cleared the 110% ceiling at all four loads. Aggregate CPU time fell on every baseline comparison. Construction, reopening and median peak memory increased on every load. An additional direct comparison at 48 × 144 against the previous candidate found a repeatable 15.1% construction and 8.7% reopening penalty. Measure that work before attempting optimization. The separate [11-refresh test](Evidence/close/render.log) had a median of 1.576 ms against 3.628 ms initially. Rendering, builds and other tests could overlap on this shared host. These measurements cannot answer questions about cold startup, UI frame times, idle consumption, battery, release memory or older devices.

## Reproduction

Use the [matrix instructions](14-TEST-MATRIX.md#repeating-and-extending-the-evidence) and disposable macOS account. Follow [Launch](Evidence/Launch/README.md), [Controls](Evidence/Controls/README.md), [Windows](Evidence/Windows/README.md) and [Disclosure](Evidence/Disclosure/README.md). Run the scripts only on synthetic inputs, with fresh output paths. [Open gates](19-REMAINING-IMPROVEMENTS.md) require separately authorized identities, packaging and devices.

---


## Archived verification at 544ba1d

**Verification incomplete.** The following are local tests on Apple silicon with Swift 6.4 and macOS 27.3.1. Provider, credential and destructive failure cases used synthetic inputs. The packaged app ran with a separate, verified home. Logs are path-redacted. No customer account or production service was used.

## Executed builds and tests

| Run | Result | XCTest seconds | Wall seconds |
|---|---|---:|---:|
| [Original debug export](Evidence/gate/baseline.log) | 13 passed | 0.028 | 13.89 |
| [Original release build](Evidence/gate/original-build.log) | Passed | — | 20.64 |
| [Round 2](Evidence/gate/debug.log) | 86 passed per configuration including both sanitizers | 0.963 debug | 3.64 debug |
| [Debug](Evidence/verdict/debug.log) | 134 passed, 0 failed | 6.000 | 10.03 |
| [Release](Evidence/verdict/release.log) | 134 passed, 0 failed | 6.878 | 23.76 |
| [Thread Sanitizer](Evidence/verdict/thread.log) | 134 passed, 0 failed | 5.631 | 21.18 |
| [Address Sanitizer](Evidence/verdict/address.log) | 134 passed, 0 failed | 5.517 | 14.38 |

The four runs at this revision are 536 executions of **134 distinct XCTest cases**. The Swift Testing footer lists zero because this target uses XCTest. The debug and release builds and both sanitizer suites reported no compiler warnings. The offscreen harnesses each emit a deprecation diagnostic for their process-local accessibility opt-in. They are outside the production targets.

- [Package](Evidence/verdict/package.log) passed Info.plist validation, strict signature verification, resource comparison and a file inventory. The existing destination was preserved with exit 1. A simulated signing failure exited 9 and left no output app. The [relative destination](Evidence/verdict/relative.log) test built and verified outside the repository from the workspace root. The executable grew from 2,709,968 to 3,574,160 bytes. The local bundle occupied 5,288 KiB. Its ad hoc runtime signature has no team identity. Packaging elapsed time included SwiftPM lock contention and cannot measure isolated build speed.
- [Packaged launch](Evidence/Launch/README.md) passed four times, three paused and one fresh. It proves start and graceful exit with unchanged profiles in those scenarios. System readiness, appearance and a successfully completed customer job are different measures.
- [Dashboard](Evidence/verdict/ax.log) passed 40 hosted accessibility and keyboard checks. [Settings and gauge](Evidence/verdict/controls.log) passed 50 assertions including duplicate identities, confirmation intent and gauge endpoints. The privacy checkbox twice returned false to AXPress while successfully changing the setting and tooltip. [Routing](Evidence/verdict/windows.log) passed 40 checks with doubles and rejected an intentionally misrouted editor. These harnesses have separate scopes. See [Controls](Evidence/Controls/README.md) and [Windows](Evidence/Windows/README.md).
- [Final rendered views](Evidence/final/) cover 13 views or states in both appearances. Examples include the [first run](Evidence/final/welcome-light.png), [failed refresh](Evidence/final/failure-dark.png), [remaining](Evidence/final/demo-light.png), [used](Evidence/final/used-dark.png), [privacy](Evidence/final/private-light.png) and [settings](Evidence/final/accounts-dark.png). These are SwiftUI and AppKit bitmap captures. Accessory placement, motion, actual menu contrast and focus across screens are outside the images.
- [Test matrix](14-TEST-MATRIX.md) identifies cases, outcomes and unexecuted workflows. [Correction log](15-CORRECTION-LOG.md) explains rework, including the initial redaction failure.

## Performance

The original 11-refresh, 12-account isolated median was 3.628 ms. The [final run](Evidence/verdict/render.log) had a median of 1.212 ms, within the 3.991 ms budget. Its slowest sample took 13.479 ms. This small test is distinct from the preseeded benchmarks below.

| Accounts × history samples | Median refresh ms before → after | Construct ms | Reopen ms | Median peak RSS MiB |
|---|---:|---:|---:|---:|
| 12 × 24 | 10.629 → 2.080 | 0.802 → 1.074 | 0.881 → 1.090 | 7.72 → 8.71 |
| 48 × 24 | 108.218 → 4.020 | 2.503 → 3.338 | 2.344 → 3.224 | 9.05 → 9.77 |
| 12 × 144 | 50.619 → 5.582 | 3.433 → 3.768 | 3.183 → 3.813 | 9.29 → 10.33 |
| 48 × 144 | 631.638 → 14.687 | 11.921 → 13.682 | 11.896 → 13.469 | 15.27 → 14.85 |

[All 576 paired workload cycles](Evidence/Performance/final/README.md) passed across baseline and candidate. Independent file checks covered 13,824 account instances. Processes alternated order on the same shared Mac. Warm debug fixtures exclude provider latency. Refresh and CPU totals fell. Construction and reopening slowed across all four workloads. Peak memory increased in three. These results rule out claims of universal improvement. Profile the added validation and merging before optimizing them. No energy, frame-pacing or field battery claim is supported.

## Reproduction

Use a disposable macOS account and separate output paths. Run `swift test`, `swift test -c release`, then `swift test --sanitize=thread` and `swift test --sanitize=address` with separate scratch paths. Run `Scripts/build-app.sh` with a fresh SHADOWTRACKER_DIST. The launch harness expects the default development output. The rendering, controls and window harnesses use the debug library. Keep real sign-ins, release signing and distribution independent from this procedure.
