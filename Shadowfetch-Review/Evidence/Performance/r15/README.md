# Matched engine measurements at 8cf78de

**R15 exceeds the 10% refresh limit against R14 at 48 accounts and 144 samples.** The [first trial](previous/144/run.log) measured +17.16% and the [repeat](again-86c73a2/144/run.log) measured +4.24%. Across both, the median rose from 14.673 to 16.396 ms (+11.74%), with a higher process median in 10 of 12 pairs. Combined process CPU rose 4.69 → 5.24 seconds. Median peak RSS rose 18.391 → 22.445 MiB. Construction and reopen costs also rose. The measurements do not isolate a cause.

At 24 samples, all four pooled refresh comparisons against R7 and R14 stayed within the limit. Against R7, 12 accounts rose 2.52% and 48 rose 7.54%. One trial at 12 and three at 48 exceeded the limit. Against R14, the corresponding changes were +3.64% and +2.75%, with one miss at 48. Removing one trial at a time left every pooled result within budget. Other costs remain higher than R7. At 12 and 48 accounts respectively, CPU rose 13.41% and 18.91%, while reopening rose 20.60% and 26.55%.

The original build was substantially slower to refresh. Its 48-account full-history processes accumulated 106.33 seconds of wall time and 30.58 seconds of CPU on the shared host. That absolute wall time is load-sensitive. Each row below compares only the builds run in its own matched pairs.

## Refresh by workload

Each row pools stage times from every qualifying trial of the same workload. A miss is a trial whose median refresh exceeded 110% of its own control median. Slower pairs compare medians within each process pair. Changes use unrounded times. The original and candidate both passed timestamp checks at both depths. The [full comparison](comparison.log) includes stage times, memory, process costs and individual results.

| Control | Samples | Accounts | Trials | Control ms | 8cf78de ms | Change | Misses | Slower pairs |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 3dea6f5 | 24 | 12 | 1 | 13.712 | 2.396 | -82.52% | 0 | 0/6 |
| 3dea6f5 | 24 | 48 | 1 | 141.931 | 5.012 | -96.47% | 0 | 0/6 |
| 3dea6f5 | 144 | 12 | 1 | 63.901 | 6.964 | -89.10% | 0 | 0/6 |
| 3dea6f5 | 144 | 48 | 1 | 2254.784 | 39.271 | -98.26% | 0 | 0/6 |
| 4c8e2c8 | 24 | 12 | 7 | 1.576 | 1.616 | +2.52% | 1 | 27/42 |
| 4c8e2c8 | 24 | 48 | 7 | 4.299 | 4.622 | +7.54% | 3 | 33/42 |
| 4c8e2c8 | 144 | 12 | 1 | 5.374 | 5.389 | +0.28% | 0 | 2/6 |
| 4c8e2c8 | 144 | 48 | 1 | 15.549 | 16.270 | +4.64% | 0 | 4/6 |
| 86c73a2 | 24 | 12 | 7 | 1.643 | 1.703 | +3.64% | 0 | 22/42 |
| 86c73a2 | 24 | 48 | 7 | 4.456 | 4.578 | +2.75% | 1 | 24/42 |
| 86c73a2 | 144 | 12 | 2 | 4.509 | 4.580 | +1.58% | 0 | 5/12 |
| 86c73a2 | 144 | 48 | 2 | 14.673 | 16.396 | +11.74% | 1 | 10/12 |

### Individual over-budget trials

| Trial | Control | Accounts | Control ms | 8cf78de ms | Change |
|---|---|---:|---:|---:|---:|
| [repeat/4c8e2c8/2](repeat/4c8e2c8/2/run.log) | 4c8e2c8 | 12 | 1.727 | 1.947 | +12.75% |
| [paired/24](paired/24/run.log) | 4c8e2c8 | 48 | 5.970 | 6.862 | +14.94% |
| [repeat/4c8e2c8/1](repeat/4c8e2c8/1/run.log) | 4c8e2c8 | 48 | 3.982 | 4.495 | +12.88% |
| [repeat/4c8e2c8/6](repeat/4c8e2c8/6/run.log) | 4c8e2c8 | 48 | 3.926 | 4.462 | +13.67% |
| [repeat/86c73a2/3](repeat/86c73a2/3/run.log) | 86c73a2 | 48 | 4.458 | 5.315 | +19.22% |
| [previous/144](previous/144/run.log) | 86c73a2 | 48 | 17.201 | 20.153 | +17.16% |

### Sensitivity of the 24-sample results

The [sensitivity check](sensitivity.log) recalculates each comparison seven times, omitting one trial each time. Qualification uses all seven. The final column counts resulting medians above 110% of their paired control.

| Control | Accounts | All trials | Range with one omitted | Above 10% |
|---|---:|---:|---:|---:|
| 4c8e2c8 | 12 | +2.52% | +1.16% to +4.76% | 0/7 |
| 4c8e2c8 | 48 | +7.54% | +6.84% to +8.78% | 0/7 |
| 86c73a2 | 12 | +3.64% | +0.55% to +4.24% | 0/7 |
| 86c73a2 | 48 | +2.75% | +1.24% to +4.45% | 0/7 |

### Other costs at 24 samples

| Control | Accounts | Construction ms | Reopen ms | Peak RSS MiB | CPU seconds |
|---|---:|---:|---:|---:|---:|
| 3dea6f5 | 12 | 0.877 → 2.185 | 0.920 → 1.371 | 7.688 → 9.281 | 1.14 → 0.54 |
| 3dea6f5 | 48 | 2.823 → 5.824 | 2.974 → 5.031 | 9.453 → 11.906 | 5.39 → 0.73 |
| 4c8e2c8 | 12 | 1.500 → 1.698 | 1.033 → 1.245 | 8.820 → 9.141 | 2.46 → 2.79 |
| 4c8e2c8 | 48 | 4.545 → 5.440 | 3.684 → 4.662 | 10.641 → 11.477 | 4.02 → 4.78 |
| 86c73a2 | 12 | 1.673 → 1.728 | 1.218 → 1.269 | 9.195 → 9.195 | 2.86 → 2.95 |
| 86c73a2 | 48 | 5.092 → 5.384 | 4.189 → 4.439 | 11.312 → 11.344 | 4.42 → 4.59 |

At 24 samples, CPU is summed across six processes per build for the original and 42 per build for each other control.

### Other costs at 144 samples

| Control | Accounts | Construction ms | Reopen ms | Peak RSS MiB | CPU seconds |
|---|---:|---:|---:|---:|---:|
| 3dea6f5 | 12 | 3.862 → 7.801 | 4.023 → 6.395 | 9.273 → 12.484 | 4.90 → 1.68 |
| 3dea6f5 | 48 | 27.389 → 51.860 | 17.340 → 43.643 | 14.656 → 22.562 | 30.58 → 2.97 |
| 4c8e2c8 | 12 | 5.527 → 6.353 | 4.814 → 5.797 | 10.695 → 12.391 | 1.35 → 1.53 |
| 4c8e2c8 | 48 | 16.493 → 21.098 | 15.350 → 19.492 | 16.867 → 21.305 | 2.14 → 2.54 |
| 86c73a2 | 12 | 5.471 → 5.759 | 4.814 → 5.070 | 11.141 → 12.000 | 2.66 → 2.79 |
| 86c73a2 | 48 | 18.871 → 21.080 | 17.507 → 19.503 | 18.391 → 22.445 | 4.69 → 5.24 |

At 144 samples, CPU is summed across six processes per build for the original and R7, and twelve per build for R14. RSS in both tables is the median process peak. The original used less memory and had lower construction and reopen times despite much slower refresh.

| Group | Processes | Stores | Account instances | Wall seconds | CPU seconds |
|---|---:|---:|---:|---:|---:|
| Initial | 144 | 1,728 | 41,472 | 173.22 | 68.81 |
| Repeats | 288 | 3,456 | 82,944 | 29.75 | 23.66 |
| Confirmation | 24 | 288 | 6,912 | 7.91 | 7.27 |
| All validated | 456 | 5,472 | 131,328 | 210.88 | 99.74 |
| Failed | 0 | 0 | 0 | 0.00 | 0.00 |
| All attempts | 456 | 5,472 | 131,328 | 210.88 | 99.74 |

Store and account counts include both builds in each pair and count the same synthetic identities across separate disposable stores. Initial, repeat and confirmation costs are included in the totals.

## Independent verification

[Disk validation](audit.log) reread 5,472 stores with 131,328 synthetic account instances, including 2,736 R15 stores. Every store passed. All 65,664 R15 account instances had matching snapshot and history fractions. The saved R14 and R15 single-window histories retained the expected pace value without unnecessary usage or reset maps. The lowest measured expiry margin was 304 seconds. Both original comparisons passed on the first attempt. The one-second skew observed with the original build in the [R12 comparison](../r12/original/24/run.log) did not recur. That earlier failure remains recorded.

[Observation checks](observation.log) separately exercised twelve scenarios on copies of retained R14 and R15 48-account stores at both depths. A 125 ms older or tied observation preserved 42% usage. A 125 ms newer observation changed usage and trend to 91%. Two reopens per case and independent disk checks verified chronology, ownership tags and unchanged sibling histories across 576 account instances. These scenarios use one quota window. They do not exercise multi-window expiry or live provider behavior.

## Workload and limits

The [driver](board.py) checked all six retained control executables and their previous timing receipts. The [build record](provenance.log) compares the live archive with the frozen copy and its compiled object, lists the source and tree identifiers and checks all three changed core files and the new windowResets field in the compiled object. The [manifest](identity.log) records the tested executables. Each control and candidate pair ran the same Swift harness for its depth. The harness alternated order over six process pairs at each account count. Each build ran first in three pairs. Each process handled sixteen 12-account stores or eight 48-account stores. The paired wall and CPU totals cover the timed processes only, including process startup and in-process checks. They exclude compilation, fixture preparation, untimed tests and subsequent validation.

[Tagged inputs](inputs.log) were byte-identical across all builds at each shape in this round, including the legacy array cache, 30% initial readings and source and account markers. Every account used a distinct synthetic local source. The 24 or 144 retained points occupied completed 20-minute intervals. The runner checked expiry margins before and after timing. The offline probe returned 42% and the harness reopened every result. Preseeding and disabled discovery on the original avoid local account discovery. Later readers convert the array to format 2, which contributes to construction time.

The source fixture was created in the 18:20 UTC bucket. All sixteen seed files matched R14 byte for byte. This includes every reset date, sample time, source path, quota, account and identity marker. The timing pairs used fresh copies of those files.

The comparison measures a warm debug engine on one shared Mac. It cannot determine release launch speed, energy, rendering, live provider latency, performance on older hardware or the cause of timing variation. The original and Round 7 controls discard identity and source markers. They are useful performance baselines, with fewer persistence checks than the newer builds. The Round 14 pair measures the change against the preceding implementation.

## Re-analysis after cleanup

Run `python3 -I -B recheck.py` in this folder. The [standalone analysis](recheck.py) reads only identity.log and each group’s run.log, stages.csv and process.csv. It recomputes order balance, timing consistency, per-workload medians, misses, CPU, RSS and sensitivity to single omissions. It requires only the Python standard library. [The detached-copy test](portable.log) ran it without the original disposable stores, binaries, other scripts or existing comparison output. Its [results](recheck.log) match the tables.

In the full repository, `python3 -B report.py` and `python3 -B sensitivity.py` reproduce the [detailed comparison](comparison.log) and [sensitivity analysis](sensitivity.log). Check file integrity with `shasum -a 256 -c SHA256SUMS`. These commands can run after test cache cleanup.

## Repeating the experiment

A fresh timing run needs debug builds of 3dea6f5, 4c8e2c8, 86c73a2 and 8cf78de and compatible Swift modules. The original runner expected the retained R14 scratch tree and an unused R9 binary copied by a shared setup helper. The [original driver](board.py), [post-run disk audit](audit.py), [archive check](provenance.py) and [chronology replay](observation.py) record that environment. They require the corresponding binaries and stores, which are outside this evidence set.

For a new experiment after cleanup, recreate the binaries from the four frozen revisions using the [24-sample](../Bench.swift) and [144-sample](../final/full/Bench.swift) harnesses. Replace the retained-binary setup with those new artifacts and record new checksums separately. Recreate tagged stores from [the seeding procedure](../r9/run.py) and [the identity marker helper](../r10/identity.py) early in a new 20-minute interval. Preserve six alternating pairs per shape and use fresh copies of the same input files for all sides of each pair. The saved hashes identify the original run. New timestamps, source directories and builds can change those hashes. Keep resulting measurements separate.

The original confirmation command used `confirm.py` with the retained scratch root and `86c73a2 144` for the [additional comparison](again-86c73a2/144/run.log).
