# Matched engine measurements at 0f08842

**R13 exceeds the 10% refresh limit against R7 at 48 accounts with 24 samples.** The median rose from 5.970 to 6.821 ms (+14.25%), with four of seven trials over budget. Removing any one trial leaves the increase above 10%. Process CPU rose from 5.16 to 5.94 seconds (+15.12%). The 12-account median rose 6.97%, with one trial over budget.

Against R12, the same 24-sample workload measured −2.89% at 12 accounts and +5.90% at 48. The first three 48-account trials missed the limit. Removing the fifth trial alone brings the 48-account median above the limit. Measured process CPU totaled 5.89 seconds on both builds at 48 accounts. These results do not establish the cause of the timing differences.

At 48 accounts and 144 samples, the first comparison measured +13.70% against R7 and +17.99% against R12. Repeats measured +2.41% and −2.62%. The R7 control median by itself varied from 61.030 to 18.187 ms between those runs. Large variation on this shared host limits interpretation of a single trial. Pooling both trials gives +8.13% against R7 and +1.35% against R12. The table includes both attempts.

## Refresh by workload

Each row pools stage times from every qualifying trial of the same workload. A miss is a trial whose median refresh exceeded 110% of its own control median. Slower pairs compare medians within each process pair. Changes use unrounded times. The original and candidate both passed timestamp checks at both depths. The [full comparison](comparison.log) includes stage times, memory, process costs and individual results.

| Control | Samples | Accounts | Trials | Control ms | 0f08842 ms | Change | Misses | Slower pairs |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 3dea6f5 | 24 | 12 | 1 | 11.571 | 1.822 | -84.26% | 0 | 0/6 |
| 3dea6f5 | 24 | 48 | 1 | 134.758 | 4.617 | -96.57% | 0 | 0/6 |
| 3dea6f5 | 144 | 12 | 1 | 43.248 | 5.090 | -88.23% | 0 | 0/6 |
| 3dea6f5 | 144 | 48 | 1 | 674.755 | 16.239 | -97.59% | 0 | 0/6 |
| 4c8e2c8 | 24 | 12 | 7 | 2.419 | 2.587 | +6.97% | 1 | 28/42 |
| 4c8e2c8 | 24 | 48 | 7 | 5.970 | 6.821 | +14.25% | 4 | 33/42 |
| 4c8e2c8 | 144 | 12 | 2 | 5.098 | 5.146 | +0.95% | 0 | 8/12 |
| 4c8e2c8 | 144 | 48 | 2 | 24.456 | 26.444 | +8.13% | 1 | 6/12 |
| c5bc2be | 24 | 12 | 7 | 2.528 | 2.455 | -2.89% | 0 | 18/42 |
| c5bc2be | 24 | 48 | 7 | 6.622 | 7.012 | +5.90% | 3 | 28/42 |
| c5bc2be | 144 | 12 | 2 | 6.934 | 6.858 | -1.09% | 0 | 6/12 |
| c5bc2be | 144 | 48 | 2 | 24.346 | 24.674 | +1.35% | 1 | 8/12 |

### Individual over-budget trials

| Trial | Control | Accounts | Control ms | 0f08842 ms | Change |
|---|---|---:|---:|---:|---:|
| [repeat/4c8e2c8/3](repeat/4c8e2c8/3/run.log) | 4c8e2c8 | 12 | 2.348 | 2.612 | +11.23% |
| [paired/24](paired/24/run.log) | 4c8e2c8 | 48 | 6.271 | 7.082 | +12.94% |
| [repeat/4c8e2c8/2](repeat/4c8e2c8/2/run.log) | 4c8e2c8 | 48 | 6.061 | 7.015 | +15.73% |
| [repeat/4c8e2c8/4](repeat/4c8e2c8/4/run.log) | 4c8e2c8 | 48 | 6.021 | 7.796 | +29.48% |
| [repeat/4c8e2c8/6](repeat/4c8e2c8/6/run.log) | 4c8e2c8 | 48 | 5.611 | 6.213 | +10.72% |
| [paired/144](paired/144/run.log) | 4c8e2c8 | 48 | 61.030 | 69.393 | +13.70% |
| [previous/24](previous/24/run.log) | c5bc2be | 48 | 7.512 | 9.176 | +22.15% |
| [repeat/c5bc2be/1](repeat/c5bc2be/1/run.log) | c5bc2be | 48 | 6.334 | 7.847 | +23.88% |
| [repeat/c5bc2be/2](repeat/c5bc2be/2/run.log) | c5bc2be | 48 | 7.004 | 8.350 | +19.22% |
| [previous/144](previous/144/run.log) | c5bc2be | 48 | 31.553 | 37.230 | +17.99% |

### Sensitivity of the 24-sample results

The [sensitivity check](sensitivity.log) recalculates each comparison seven times, omitting one trial each time. Qualification uses all seven. The final column counts resulting medians above 110% of their paired control.

| Control | Accounts | All trials | Range with one omitted | Above 10% |
|---|---:|---:|---:|---:|
| 4c8e2c8 | 12 | +6.97% | +6.59% to +8.39% | 0/7 |
| 4c8e2c8 | 48 | +14.25% | +10.90% to +15.85% | 7/7 |
| c5bc2be | 12 | -2.89% | -4.18% to -1.46% | 0/7 |
| c5bc2be | 48 | +5.90% | +4.81% to +11.06% | 1/7 |

### Other costs at 24 samples

| Control | Accounts | Construction ms | Reopen ms | Peak RSS MiB | CPU seconds |
|---|---:|---:|---:|---:|---:|
| 3dea6f5 | 12 | 0.775 → 1.778 | 0.804 → 1.315 | 7.570 → 9.164 | 0.88 → 0.38 |
| 3dea6f5 | 48 | 2.588 → 5.275 | 2.496 → 3.975 | 9.008 → 11.234 | 4.34 → 0.60 |
| 4c8e2c8 | 12 | 2.200 → 2.475 | 1.518 → 1.727 | 8.938 → 9.266 | 3.62 → 4.07 |
| 4c8e2c8 | 48 | 6.145 → 7.113 | 4.767 → 5.621 | 11.266 → 12.016 | 5.16 → 5.94 |
| c5bc2be | 12 | 2.350 → 2.334 | 1.642 → 1.626 | 9.297 → 9.258 | 3.87 → 3.86 |
| c5bc2be | 48 | 7.028 → 7.235 | 5.707 → 5.647 | 12.047 → 11.977 | 5.89 → 5.89 |

RSS is the median process peak. CPU is the sum across six processes per build for the original and 42 per build for each other control. The original used less memory and had lower construction and reopen times despite much slower refresh.

| Group | Processes | Stores | Account instances | Wall seconds | CPU seconds |
|---|---:|---:|---:|---:|---:|
| Initial | 144 | 1,728 | 41,472 | 116.42 | 63.64 |
| Repeats | 288 | 3,456 | 82,944 | 47.34 | 32.70 |
| Confirmation | 48 | 576 | 13,824 | 20.51 | 15.73 |
| All validated | 480 | 5,760 | 138,240 | 184.27 | 112.07 |
| Failed | 0 | 0 | 0 | 0.00 | 0.00 |
| All attempts | 480 | 5,760 | 138,240 | 184.27 | 112.07 |

Store and account counts include both builds in each pair and count the same synthetic identities across separate disposable stores. Initial, repeat and confirmation costs are included in the totals.

## Independent verification

[Disk validation](audit.log) reread 5,760 stores with 138,240 synthetic account instances, including 2,880 R13 stores. All passed. All 69,120 R13 account instances had matching snapshot and history fractions. The lowest measured expiry margin was 135 seconds. Both original comparisons passed on the first attempt. The one-second skew observed with the original build in the [previous round](../r12/original/24/run.log) did not recur. That earlier failure remains recorded.

[Observation checks](observation.log) separately exercised twelve scenarios on copies of retained R12 and R13 48-account stores at both depths. A 125 ms older or tied observation preserved 42% usage. A 125 ms newer observation changed usage and trend to 91%. Two reopens per case and independent disk checks verified chronology, ownership tags and unchanged sibling histories across 576 account instances. These scenarios use one quota window. They do not exercise multi-window expiry or live provider behavior.

## Workload and limits

The [driver](board.py) checked all six retained control executables and their previous timing receipts. The [build record](provenance.log) compares the live archive with the frozen copy and its compiled object, lists the source and tree identifiers and checks both changed source files and their distinct compiled messages. The [manifest](identity.log) records the tested executables. Each control and candidate pair ran the same Swift harness for its depth. The harness alternated order over six process pairs at each account count. Each build ran first in three pairs. Each process handled sixteen 12-account stores or eight 48-account stores. The paired wall and CPU totals cover the timed processes only, including process startup and in-process checks. They exclude compilation, fixture preparation, untimed tests and subsequent validation.

[Tagged inputs](inputs.log) matched all sixteen R12 files byte for byte, including the legacy array cache, 30% initial readings and source and account markers. Every account used a distinct synthetic local source. The 24 or 144 retained points occupied completed 20-minute intervals. The runner checked expiry margins before and after timing. The offline probe returned 42% and the harness reopened every result. Preseeding and disabled discovery on the original avoid local account discovery. Later readers convert the array to format 2, which contributes to construction time.

The comparison measures a warm debug engine on one shared Mac. It cannot determine release launch speed, energy, rendering, live provider latency, performance on older hardware or the cause of timing variation. The original and Round 7 controls discard identity and source markers. They are useful performance baselines, with fewer persistence checks than the newer builds. The Round 12 pair measures the change against the preceding implementation.

## Reproduction

Run `python3 -B report.py` from this folder to recompute [the comparison](comparison.log) from saved timings. Check integrity with `shasum -a 256 -c SHA256SUMS`. Each group has its own run.log, stages.csv and process.csv. The [audit](audit.py) also requires the original disposable stores and compares the receipt hashes before reading them.

For a new run, start from the workspace root on the frozen source with a matching debug archive. Retain a copy of the archive and `ShadowTrackerCore.swiftmodule` in `scratch/shadowtracker-performance-1615/0f08842-lib/` alongside the R12 scratch results. Run `python3 -B projects/shadowtracker/Shadowfetch-Review/Evidence/Performance/r13/board.py 0f08842` early in a 20-minute interval. Capture the scratch root printed on its first line. The driver creates fresh matching inputs when the R12 interval has expired. Pass that new root to `report.py` for a new comparison. Do not overwrite the archived data. Observation checks on the archived stores use the [R11 Swift runner](../r11/Observation.swift), the frozen R13 library and the original R11 fixture paths.

Run `confirm.py` with the scratch root followed by `c5bc2be 144` to replicate the [additional comparison](again-c5bc2be/144/run.log). Run `confirm.py` with the scratch root followed by `4c8e2c8 144` to replicate the [additional comparison](again-4c8e2c8/144/run.log).
