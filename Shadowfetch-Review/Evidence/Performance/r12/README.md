# Matched engine measurements at c5bc2be

**The 10% refresh budget still fails against 4c8e2c8.** At 24 samples, 12 accounts took 1.942 → 2.211 ms (+13.84%), while 48 took 4.629 → 5.239 ms (+13.18%). The last trial was unusually slow. [Recomputing the medians with each trial removed in turn](sensitivity.log) yields +12.04% to +14.81% at 12 accounts and +10.84% to +15.95% at 48. The conclusion survives all seven omissions. Qualification uses all seven trials.

The latest change against 1f4a040 measured +1.97% at 12 accounts and +0.78% at 48. One of seven trials at 12 accounts exceeded the limit by recording +10.47%. All seven 48-account trials stayed within the limit. These small pooled differences do not establish an improvement. Both full-history medians against 1f4a040 stayed within the limit.

## Refresh by workload

Each row pools individual stage times across qualifying trials. A miss is one trial whose median refresh exceeded 110% of its own control median. Slower pairs compare medians within each process pair. All changes use unrounded measurements.

| Control | Samples | Accounts | Trials | Control ms | c5bc2be ms | Change | Misses | Slower pairs |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 3dea6f5 | 24 | 12 | 1 | 8.346 | 1.334 | -84.01% | 0 | 0/6 |
| 3dea6f5 | 24 | 48 | 1 | 91.283 | 3.817 | -95.82% | 0 | 0/6 |
| 3dea6f5 | 144 | 12 | 1 | 61.126 | 7.850 | -87.16% | 0 | 0/6 |
| 3dea6f5 | 144 | 48 | 1 | 1007.116 | 26.866 | -97.33% | 0 | 0/6 |
| 4c8e2c8 | 24 | 12 | 7 | 1.942 | 2.211 | +13.84% | 6 | 34/42 |
| 4c8e2c8 | 24 | 48 | 7 | 4.629 | 5.239 | +13.18% | 3 | 35/42 |
| 4c8e2c8 | 144 | 12 | 2 | 4.728 | 5.208 | +10.16% | 1 | 10/12 |
| 4c8e2c8 | 144 | 48 | 2 | 15.146 | 16.144 | +6.59% | 1 | 12/12 |
| 1f4a040 | 24 | 12 | 7 | 2.001 | 2.040 | +1.97% | 1 | 23/42 |
| 1f4a040 | 24 | 48 | 7 | 5.434 | 5.477 | +0.78% | 0 | 22/42 |
| 1f4a040 | 144 | 12 | 1 | 5.722 | 5.961 | +4.17% | 0 | 4/6 |
| 1f4a040 | 144 | 48 | 1 | 18.992 | 17.701 | -6.80% | 0 | 0/6 |

The first full-history comparison against 4c8e2c8 was +16.71% and +12.56%. A [repeat](again-4c8e2c8/144/run.log) measured +7.82% and +4.32%. Pooling both leaves the 12-account case just over budget at +10.16%. Both full-history trials were slower in all twelve 48-account pairs, though the pooled 48-account increase was within budget.

### Individual over-budget trials

| Trial | Control | Accounts | Control ms | c5bc2be ms | Change |
|---|---|---:|---:|---:|---:|
| [paired/24](paired/24/run.log) | 4c8e2c8 | 12 | 1.899 | 2.107 | +10.94% |
| [repeat/4c8e2c8/1](repeat/4c8e2c8/1/run.log) | 4c8e2c8 | 12 | 2.257 | 2.559 | +13.36% |
| [repeat/4c8e2c8/2](repeat/4c8e2c8/2/run.log) | 4c8e2c8 | 12 | 2.222 | 2.486 | +11.85% |
| [repeat/4c8e2c8/3](repeat/4c8e2c8/3/run.log) | 4c8e2c8 | 12 | 1.955 | 2.316 | +18.49% |
| [repeat/4c8e2c8/4](repeat/4c8e2c8/4/run.log) | 4c8e2c8 | 12 | 1.696 | 1.882 | +10.93% |
| [repeat/4c8e2c8/6](repeat/4c8e2c8/6/run.log) | 4c8e2c8 | 12 | 1.665 | 2.150 | +29.14% |
| [repeat/4c8e2c8/1](repeat/4c8e2c8/1/run.log) | 4c8e2c8 | 48 | 5.446 | 6.130 | +12.56% |
| [repeat/4c8e2c8/2](repeat/4c8e2c8/2/run.log) | 4c8e2c8 | 48 | 5.247 | 6.171 | +17.62% |
| [repeat/4c8e2c8/6](repeat/4c8e2c8/6/run.log) | 4c8e2c8 | 48 | 3.525 | 5.195 | +47.37% |
| [paired/144](paired/144/run.log) | 4c8e2c8 | 12 | 5.328 | 6.219 | +16.71% |
| [paired/144](paired/144/run.log) | 4c8e2c8 | 48 | 16.581 | 18.663 | +12.56% |
| [repeat/1f4a040/3](repeat/1f4a040/3/run.log) | 1f4a040 | 12 | 2.108 | 2.329 | +10.47% |

### Other costs at 24 samples

| Control | Accounts | Construction ms | Reopen ms | Peak RSS MiB | CPU seconds |
|---|---:|---:|---:|---:|---:|
| 3dea6f5 | 12 | 0.562 → 1.357 | 0.604 → 0.956 | 7.492 → 9.078 | 0.72 → 0.33 |
| 3dea6f5 | 48 | 1.982 → 3.911 | 2.034 → 3.407 | 9.047 → 11.273 | 3.86 → 0.50 |
| 4c8e2c8 | 12 | 1.753 → 2.082 | 1.209 → 1.424 | 8.922 → 9.281 | 2.89 → 3.36 |
| 4c8e2c8 | 48 | 4.891 → 5.595 | 3.844 → 4.486 | 11.070 → 11.672 | 4.20 → 4.85 |
| 1f4a040 | 12 | 1.884 → 1.925 | 1.356 → 1.397 | 9.219 → 9.281 | 3.22 → 3.29 |
| 1f4a040 | 48 | 5.384 → 5.602 | 4.573 → 4.661 | 11.766 → 11.773 | 4.88 → 4.92 |

RSS is the median process peak. CPU is the sum across six processes per build for the original and 42 per build for each other control. At 12 and 48 accounts respectively, CPU rose 16.26% and 15.48% against 4c8e2c8, and 2.17% and 0.82% against 1f4a040. The original used less memory, with lower construction and reopen times, despite its much slower refresh. The [detailed comparison](comparison.log) includes every qualifying group.

| Group | Processes | Stores | Account instances | Wall seconds | CPU seconds |
|---|---:|---:|---:|---:|---:|
| Initial | 120 | 1,440 | 34,560 | 98.46 | 60.29 |
| Repeats | 288 | 3,456 | 82,944 | 35.19 | 26.80 |
| Confirmation | 48 | 576 | 13,824 | 13.76 | 11.29 |
| All validated | 456 | 5,472 | 131,328 | 147.41 | 98.38 |
| Failed | 24 | 288 | 6,912 | 14.68 | 8.81 |
| All attempts | 480 | 5,760 | 138,240 | 162.09 | 107.19 |

The first three rows cover qualifying trials only. The total adds the cost of the failed comparison. Store and account counts include both builds in each pair and count the same synthetic identities across separate disposable stores.

## Failed comparison and independent validation

[The first 24-sample original comparison](original/24/run.log) failed timestamp equality on the original side, pair 6, 48 accounts, store 4. All 48 snapshots were stamped 18:08:40 UTC. The newest history points were stamped 18:08:41 UTC. At 3dea6f5, UsageMonitorEngine.swift lines 127–136 take a new time after gathering results. At c5bc2be line 698 uses the captured time. The [failed timings](original/24/unqualified.log) remain separate. At 48 accounts they were 169.454 → 7.208 ms for refresh. The [repeat](again-3dea6f5/24/run.log) passed the same checks. Only that repeat contributes to the original 24-sample comparison above.

[Disk validation](audit.log) reread all 5,760 stores, including both sides of the failed trial. All 2,880 candidate stores passed. The one failed store belonged to the original build. All 69,120 candidate account instances had matching snapshot and history fractions. [Observation checks](observation.log) separately exercised twelve scenarios on copies of retained R11 and R12 48-account stores at both depths. Older and tied observations preserved 42% usage. A 125 ms newer observation changed usage and trend to 91%. Two reopens per case and independent disk checks verified chronology, ownership tags and unchanged sibling histories across 576 account instances.

## Workload and limits

The [driver](board.py) checked all six retained control executables and their previous timing receipts. The [build record](provenance.log) compares the live archive with the frozen copy and its compiled object, lists the source and tree identifiers and checks the three new engine methods. The [manifest](identity.log) records the tested executables. Each control and candidate pair ran the same Swift harness for its depth. The harness alternated order over six process pairs at each account count. Each build ran first in three pairs. Each process handled sixteen 12-account stores or eight 48-account stores. The paired wall and CPU totals cover the timed processes only, including process startup and in-process checks. They exclude compilation, fixture preparation, untimed tests and subsequent validation.

[Tagged inputs](inputs.log) matched all sixteen R11 files byte for byte, including the legacy array cache, 30% initial readings and source and account markers. Every account used a distinct synthetic local source. The 24 or 144 retained points occupied completed 20-minute intervals. The runner checked expiry margins before and after timing. The offline probe returned 42% and the harness reopened every result. Preseeding and disabled discovery on the original avoid local account discovery. Later readers convert the array to format 2, which contributes to construction time.

The comparison measures a warm debug engine on one shared Mac. It cannot determine release launch speed, energy, rendering, live provider latency, performance on older hardware or the cause of timing variation. The original and Round 7 controls discard identity and source markers. They are useful performance baselines, with fewer persistence checks than the newer builds. The Round 11 pair measures the change against the preceding implementation.

## Reproduction

Run `python3 -B report.py` from this folder to recompute [the comparison](comparison.log) from saved timings. Check integrity with `shasum -a 256 -c SHA256SUMS`. Each group has its own run.log, stages.csv and process.csv. The [audit](audit.py) also requires the original disposable stores and compares the receipt hashes before reading them.

For a new run, start from the workspace root on the frozen source with a matching debug archive. Retain a copy of the archive and `ShadowTrackerCore.swiftmodule` in `scratch/shadowtracker-performance-1615/c5bc2be-lib/` alongside the R11 scratch results. Run `python3 -B projects/shadowtracker/Shadowfetch-Review/Evidence/Performance/r12/board.py c5bc2be` early in a 20-minute interval. Capture the scratch root printed on its first line. The driver creates fresh matching inputs when the R11 interval has expired. Pass that new root to `report.py` for a new comparison. Do not overwrite the archived data. Observation checks on the archived stores use the [R11 Swift runner](../r11/Observation.swift), the frozen R12 library and the original R11 fixture paths.

To reproduce both additional trials, run `confirm.py` from the same workspace root with the scratch root as first argument, then `4c8e2c8 144` and separately `3dea6f5 24`. The original trial came first in the initial schedule. Its repeat was last. The [sensitivity check](sensitivity.py) reads the saved timings in this folder.
