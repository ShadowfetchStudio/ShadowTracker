# Matched engine measurements at 0579243

**Pooled refresh medians stayed within the 10% slowdown limit. Seven individual workload medians exceeded it.** At 48 accounts with 24 samples each, refresh increased 8.28% against 4c8e2c8 and 5.90% against 7e5526a. Both comparisons showed higher CPU cost and slower reopening. Variation across trials remains material. These warm debug measurements leave production performance unverified.

## Median refresh times

Each row compares the two builds on the same synthetic input. The limit applies to refresh. The count of misses is the number of trial medians above 110% of the control. Each trial alternated the order of six process pairs per account count, with 96 stores per build at 12 accounts and 48 stores per build at 48 accounts. Pooled medians use all stores.

| Control | Samples | Accounts | Trials | Control ms | 0579243 ms | Change | Misses | Slower pairs |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 3dea6f5 | 24 | 12 | 1 | 8.909 | 1.559 | −82.50% | 0 | 0/6 |
| 3dea6f5 | 24 | 48 | 1 | 123.686 | 4.900 | −96.04% | 0 | 0/6 |
| 3dea6f5 | 144 | 12 | 1 | 41.803 | 5.124 | −87.74% | 0 | 0/6 |
| 3dea6f5 | 144 | 48 | 1 | 914.393 | 20.008 | −97.81% | 0 | 0/6 |
| 4c8e2c8 | 24 | 12 | 7 | 1.722 | 1.840 | +6.88% | 4 | 31/42 |
| 4c8e2c8 | 24 | 48 | 7 | 4.660 | 5.046 | +8.28% | 2 | 29/42 |
| 4c8e2c8 | 144 | 12 | 1 | 4.787 | 5.041 | +5.32% | 0 | 4/6 |
| 4c8e2c8 | 144 | 48 | 1 | 16.749 | 17.868 | +6.68% | 0 | 4/6 |
| 7e5526a | 24 | 12 | 7 | 1.808 | 1.864 | +3.12% | 0 | 26/42 |
| 7e5526a | 24 | 48 | 7 | 4.958 | 5.251 | +5.90% | 1 | 26/42 |
| 7e5526a | 144 | 12 | 1 | 5.815 | 5.726 | −1.54% | 0 | 2/6 |
| 7e5526a | 144 | 48 | 1 | 16.950 | 16.097 | −5.04% | 0 | 3/6 |

### Residual costs and variation

Against 4c8e2c8, pooling only the final three 24-sample trials gives +13.17% and +11.21% at 12 and 48 accounts. Against 7e5526a these subsets give +2.94% and +5.06%. The host was shared. During [repeat 1](repeat/4c8e2c8/1/process.csv), the 12-account candidate used 0.54 CPU seconds across 2.64 seconds of wall time. The miss on this trial was +67.98%. All results remain in the analysis. Aggregation, load and input shape matter.

At 48 accounts and 24 samples, 42 processes per build used 4.17 → 4.73 CPU seconds (+13.43%) against 4c8e2c8 and 4.35 → 4.68 seconds (+7.59%) against 7e5526a. Reopening took 19.16% and 8.46% longer respectively. Against the original at 48 accounts and 144 samples, construction rose from 14.164 to 21.827 ms, reopening from 14.137 to 20.906 ms and median peak memory from 14.906 to 18.688 MiB. CPU fell from 29.09 to 2.65 seconds across six processes. The effects of the individual storage changes were not isolated.

| Group | Trials | Stores | Processes | Wall seconds | CPU seconds |
|---|---:|---:|---:|---:|---:|
| Initial comparisons, both depths | 6 | 1,728 | 144 | 97.86 | 63.75 |
| Repeats at 24 samples | 12 | 3,456 | 288 | 36.53 | 24.20 |
| All timed runs | 18 | 5,184 | 432 | 134.39 | 87.95 |

The [full results](comparison.log) identify each trial directory. Each contains a run log and the raw process and stage timings. Wall and CPU costs include process startup, preflight and assertions, excluding fixture creation, independent validation and restoration checks.

## Input and output checks

The [runner](measure.py) verified the [six retained executables](identity.log) and the previous timings. It used the [Round 9 protocol](../r9/run.py) with one extra [identity marker](identity.py) on each series' final point. Each launch read back identical bytes for all four starting files at a given workload size. The [input hashes](inputs.log) match Round 9 for settings, profiles and snapshot cache. Histories have the new tag. Timings from earlier rounds with different starting histories are separate. All inputs used the old array cache. Newer builds convert that cache to format 2 during construction. The isolated original build has discovery disabled, and all stores bypass discovery. No real provider, local account or credential was used.

All [12 control preflights](preflight.log) passed. Older controls discarded the new field on rewrite. [Independent rereading](audit.log) verified 5,184 stores, 124,416 account instances, all eight executable hashes and all sixteen input hashes. Refreshed quotas reached 42% from 30%. History retention, timestamps and marker checks passed. Every one of the 62,208 candidate instances had identical nonzero subsecond fractions on the snapshot and latest history point.

### PRD-25 restoration

All [eight cases](restore.log) passed using copies of 48-account outputs at depths 25 and 144. The [fixture driver](restore.py) replaced one account's history with 11% readings using the old Round 7 or Round 9 representation, another profile's identity marker or another folder's marker. The [Swift check](Restore.swift) confirmed that the 42% snapshot remained available while the mismatched trend was withheld. After a fresh check only 91% remained in that trend. Across two reopens the new observation retained its 0.875-second fraction. Original timestamps and all 47 sibling series survived intact. These cases do not test concurrent delivery order.

## Reproduction and limits

From this folder, run `python3 -B metrics.py` and compare the output to [comparison.log](comparison.log). Run `shasum -a 256 -c SHA256SUMS` for the evidence manifest. A fresh run requires the original local benchmark caches plus the matching source and debug build. From the workspace root use `python3 -B projects/shadowtracker/Shadowfetch-Review/Evidence/Performance/r10/measure.py 0579243` near the beginning of a 20-minute bucket. Pass its printed scratch folder to [metrics.py](metrics.py) or [restore.py](restore.py). The [audit script](recheck.py) compares the original scratch set to this retained evidence. Paths and times on a fresh run will differ.

The benchmark excludes network latency, release builds, cold launch, energy, rendering, real account sign-in and older hardware.
