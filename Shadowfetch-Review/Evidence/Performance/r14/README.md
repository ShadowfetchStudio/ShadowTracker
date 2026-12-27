# Matched engine measurements at 86c73a2

**The 10% refresh limit still fails against R7 at 12 accounts and 24 samples.** Median refresh rose from 2.402 to 2.651 ms (+10.35%). Four of seven individual trials missed the limit. Omitting one trial at a time gives +9.26% to +12.22%. The result is close to the threshold and sensitive to trial selection. The full seven-trial result counts. At 48 accounts the increase was +8.06% with one miss. Across these same short-history trials, process CPU rose 14.33% and 16.96% at 12 and 48 accounts respectively.

Against R13 at 24 samples, the 12-account median increased 2.44% and the 48-account median fell 7.90%. CPU changed by −0.25% and +0.17%. At 144 samples the R14 refresh medians fell 3.50% and 4.85%. All three full-history comparisons stayed within budget on the first attempt. The measurements support a reduction in encoding time on large histories. They do not establish a general reduction in CPU cost or refresh latency.

## Refresh by workload

Each row pools stage times from every qualifying trial of the same workload. A miss is a trial whose median refresh exceeded 110% of its own control median. Slower pairs compare medians within each process pair. Changes use unrounded times. The original and candidate both passed timestamp checks at both depths. The [full comparison](comparison.log) includes stage times, memory, process costs and individual results.

| Control | Samples | Accounts | Trials | Control ms | 86c73a2 ms | Change | Misses | Slower pairs |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 3dea6f5 | 24 | 12 | 1 | 14.615 | 2.476 | -83.06% | 0 | 0/6 |
| 3dea6f5 | 24 | 48 | 1 | 195.275 | 7.899 | -95.96% | 0 | 0/6 |
| 3dea6f5 | 144 | 12 | 1 | 54.215 | 6.155 | -88.65% | 0 | 0/6 |
| 3dea6f5 | 144 | 48 | 1 | 1281.164 | 28.903 | -97.74% | 0 | 0/6 |
| 4c8e2c8 | 24 | 12 | 7 | 2.402 | 2.651 | +10.35% | 4 | 25/42 |
| 4c8e2c8 | 24 | 48 | 7 | 6.414 | 6.931 | +8.06% | 1 | 28/42 |
| 4c8e2c8 | 144 | 12 | 1 | 5.980 | 6.381 | +6.71% | 0 | 3/6 |
| 4c8e2c8 | 144 | 48 | 1 | 19.178 | 18.600 | -3.01% | 0 | 1/6 |
| 0f08842 | 24 | 12 | 7 | 2.607 | 2.671 | +2.44% | 1 | 26/42 |
| 0f08842 | 24 | 48 | 7 | 7.360 | 6.779 | -7.90% | 0 | 13/42 |
| 0f08842 | 144 | 12 | 1 | 5.992 | 5.782 | -3.50% | 0 | 2/6 |
| 0f08842 | 144 | 48 | 1 | 17.779 | 16.916 | -4.85% | 0 | 2/6 |

### Individual over-budget trials

| Trial | Control | Accounts | Control ms | 86c73a2 ms | Change |
|---|---|---:|---:|---:|---:|
| [paired/24](paired/24/run.log) | 4c8e2c8 | 12 | 2.302 | 2.811 | +22.09% |
| [repeat/4c8e2c8/1](repeat/4c8e2c8/1/run.log) | 4c8e2c8 | 12 | 2.440 | 2.775 | +13.73% |
| [repeat/4c8e2c8/3](repeat/4c8e2c8/3/run.log) | 4c8e2c8 | 12 | 2.418 | 3.022 | +24.95% |
| [repeat/4c8e2c8/5](repeat/4c8e2c8/5/run.log) | 4c8e2c8 | 12 | 2.562 | 2.986 | +16.55% |
| [repeat/4c8e2c8/2](repeat/4c8e2c8/2/run.log) | 4c8e2c8 | 48 | 6.884 | 8.383 | +21.78% |
| [repeat/0f08842/3](repeat/0f08842/3/run.log) | 0f08842 | 12 | 2.531 | 3.287 | +29.85% |

### Sensitivity of the 24-sample results

The [sensitivity check](sensitivity.log) recalculates each comparison seven times, omitting one trial each time. Qualification uses all seven. The final column counts resulting medians above 110% of their paired control.

| Control | Accounts | All trials | Range with one omitted | Above 10% |
|---|---:|---:|---:|---:|
| 4c8e2c8 | 12 | +10.35% | +9.26% to +12.22% | 3/7 |
| 4c8e2c8 | 48 | +8.06% | +6.79% to +9.47% | 0/7 |
| 0f08842 | 12 | +2.44% | -0.00% to +5.30% | 0/7 |
| 0f08842 | 48 | -7.90% | -9.63% to -5.51% | 0/7 |

### Other costs at 24 samples

| Control | Accounts | Construction ms | Reopen ms | Peak RSS MiB | CPU seconds |
|---|---:|---:|---:|---:|---:|
| 3dea6f5 | 12 | 1.014 → 2.417 | 0.976 → 1.933 | 7.641 → 9.258 | 1.19 → 0.58 |
| 3dea6f5 | 48 | 3.658 → 7.622 | 3.324 → 5.760 | 9.508 → 12.039 | 6.29 → 0.84 |
| 4c8e2c8 | 12 | 2.153 → 2.547 | 1.432 → 1.818 | 8.922 → 9.250 | 3.56 → 4.07 |
| 4c8e2c8 | 48 | 6.379 → 7.456 | 5.036 → 6.163 | 11.289 → 12.039 | 5.19 → 6.07 |
| 0f08842 | 12 | 2.488 → 2.601 | 1.785 → 1.856 | 9.250 → 9.289 | 4.07 → 4.06 |
| 0f08842 | 48 | 7.457 → 7.382 | 5.915 → 5.919 | 11.953 → 12.047 | 5.94 → 5.95 |

RSS is the median process peak. CPU is the sum across six processes per build for the original and 42 per build for each other control. The original used less memory and had lower construction and reopen times despite much slower refresh.

| Group | Processes | Stores | Account instances | Wall seconds | CPU seconds |
|---|---:|---:|---:|---:|---:|
| Initial | 144 | 1,728 | 41,472 | 129.06 | 70.90 |
| Repeats | 288 | 3,456 | 82,944 | 48.97 | 33.43 |
| Confirmation | 0 | 0 | 0 | 0.00 | 0.00 |
| All validated | 432 | 5,184 | 124,416 | 178.03 | 104.33 |
| Failed | 0 | 0 | 0 | 0.00 | 0.00 |
| All attempts | 432 | 5,184 | 124,416 | 178.03 | 104.33 |

Store and account counts include both builds in each pair and count the same synthetic identities across separate disposable stores. Initial, repeat and confirmation costs are included in the totals.

## Isolated history encoding

The [Swift runner](Encoding.swift) times JSONEncoder.encode on the same tagged histories using the production ISO-8601 date strategy. The [driver](encoding.py) links this source separately to the frozen R13 and R14 debug archives. Each shape ran six alternating process pairs twice. Each process warmed up three times and measured twelve encodes. The stated encoder medians cover 144 calls per build per shape. The timer excludes decoding, output verification and disk I/O.

| Accounts | Samples | Encoded bytes | R13 ms | R14 ms | Change | Faster pairs |
|---|---:|---:|---:|---:|---:|---:|
| 12 | 24 | 25642 | 0.743 | 0.713 | -3.98% | 7/12 |
| 48 | 24 | 102533 | 2.416 | 2.428 | +0.50% | 7/12 |
| 12 | 144 | 143714 | 3.666 | 3.414 | -6.89% | 7/12 |
| 48 | 144 | 574867 | 14.418 | 12.492 | -13.36% | 12/12 |

At 48 accounts with 144 samples, encoding fell 13.64% in the first comparison and 13.34% in the repeat. R14 was faster in all twelve pairs. At 24 samples the results changed direction. At 12 accounts, the first trial was 17.68% slower and the repeat was 18.25% faster. At 48 accounts the two trials measured +4.62% and −7.01%. The [two-run analysis](encoding-summary.log) includes every result. The short-history data do not demonstrate a consistent encoder speedup.

All 1,152 timed documents decoded to their input values. A separate JSON reader compared every field in the final document from each of the 96 processes. The untimed optional-field test retained fractional time, recovery owner, source and identity. R14 preserved its new window usage map. R13 read that output and discarded only the unknown map when re-encoding. [First trial](encoding.csv), [repeat](encoding-repeat.csv), [first checks](encoding.log) and [repeat checks](encoding-repeat.log) are separate from the paired engine totals above. The two [encoding runs](encoding-cost.log) together consumed 27.01 seconds of wall time and 22.11 seconds of CPU, including compilation and validation. The microbenchmark isolates sample encoding, while the end-to-end engine timings also include the new logic for reconciling usage readings.

## Independent verification

[Disk validation](audit.log) reread 5,184 stores with 124,416 synthetic account instances, including 2,592 R14 stores. Every store passed. All 62,208 R14 account instances had matching snapshot and history fractions. The saved R13 and R14 single-window histories retained the expected pace value without an unnecessary window map. The lowest measured expiry margin was 955 seconds. Both original comparisons passed on the first attempt. The one-second skew observed with the original build in the [R12 comparison](../r12/original/24/run.log) did not recur. That earlier failure remains recorded.

[Observation checks](observation.log) separately exercised twelve scenarios on copies of retained R13 and R14 48-account stores at both depths. A 125 ms older or tied observation preserved 42% usage. A 125 ms newer observation changed usage and trend to 91%. Two reopens per case and independent disk checks verified chronology, ownership tags and unchanged sibling histories across 576 account instances. These scenarios use one quota window. They do not exercise multi-window expiry or live provider behavior.

## Workload and limits

The [driver](board.py) checked all six retained control executables and their previous timing receipts. The [build record](provenance.log) compares the live archive with the frozen copy and its compiled object, lists the source and tree identifiers and checks all three changed core files and the new windowUsage field in the compiled object. The [manifest](identity.log) records the tested executables. Each control and candidate pair ran the same Swift harness for its depth. The harness alternated order over six process pairs at each account count. Each build ran first in three pairs. Each process handled sixteen 12-account stores or eight 48-account stores. The paired wall and CPU totals cover the timed processes only, including process startup and in-process checks. They exclude compilation, fixture preparation, untimed tests and subsequent validation.

[Tagged inputs](inputs.log) were byte-identical across all builds at each shape in this round, including the legacy array cache, 30% initial readings and source and account markers. Every account used a distinct synthetic local source. The 24 or 144 retained points occupied completed 20-minute intervals. The runner checked expiry margins before and after timing. The offline probe returned 42% and the harness reopened every result. Preseeding and disabled discovery on the original avoid local account discovery. Later readers convert the array to format 2, which contributes to construction time.

The previous experiment’s full history expired before R14 became available. The 18:20 UTC interval used a new synthetic source root and dates exactly 1,200 seconds later. An initial [cross-round comparison](preflight.log) found different snapshot array order. Comparing by verified account ID confirmed identical settings, quota, series, identity and all non-time, non-source fields. Every measurement compares a fresh run of both executables on the same R14 bytes.

The comparison measures a warm debug engine on one shared Mac. It cannot determine release launch speed, energy, rendering, live provider latency, performance on older hardware or the cause of timing variation. The original and Round 7 controls discard identity and source markers. They are useful performance baselines, with fewer persistence checks than the newer builds. The Round 13 pair measures the change against the preceding implementation.

## Reproduction

Run `python3 -B encoding_summary.py` from this folder to summarize both isolated encoding trials. Run `python3 -B report.py` from this folder to recompute [the comparison](comparison.log) from saved timings. Check integrity with `shasum -a 256 -c SHA256SUMS`. Each group has its own run.log, stages.csv and process.csv. The [audit](audit.py) also requires the original disposable stores and compares the receipt hashes before reading them.

For a new run, start from the workspace root on the frozen source with a matching debug archive. Retain a copy of the archive and `ShadowTrackerCore.swiftmodule` in `scratch/shadowtracker-performance-1615/86c73a2-lib/` alongside the R13 scratch results. Run `python3 -B projects/shadowtracker/Shadowfetch-Review/Evidence/Performance/r14/board.py 86c73a2` early in a 20-minute interval. Capture the scratch root printed on its first line. The driver creates fresh matching inputs when the R13 interval has expired. Pass that new root to `report.py` for a new comparison. Do not overwrite the archived data. Observation checks on the archived stores use the [R11 Swift runner](../r11/Observation.swift), the frozen R14 library and the matching R14 fixture paths.

To repeat the encoder workload from the workspace root, provide `encoding.py` the new run’s scratch directory and a new CSV path in `scratch/shadowtracker-performance-1615/`. The runner needs both frozen archives and Swift modules. Each run creates a fresh isolated home and checks each run’s input hash before encoding. Use the archived scratch directory to reproduce exactly the inputs measured here.
