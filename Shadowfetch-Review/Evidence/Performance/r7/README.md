# Matched engine measurements at 4c8e2c8

All 1,152 warm debug cycles passed the offline checks for 27,648 synthetic account instances. All four median refresh times were within the 10% slowdown limit against efd775d. No workload needed a repeat. The 96 measured processes used 44.86 seconds of wall time and 38.36 seconds of CPU in total.

## Original baseline

Refresh was faster in every process pair, with reductions of 84.3% to 97.3% in workload medians. Construction and reopening were slower in every pair. With 48 accounts and 144 samples each, median refresh fell by 464.105 ms while construction rose by 3.187 ms and reopening by 3.772 ms. Median peak memory increased by 2.14 MiB at that workload. Changes use unrounded observations.

| Samples | Accounts | Core | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 24 | 12 | 3dea6f5 | 96 | 0.554 | 7.878 | 0.594 | 0.91 | 0.69 | 7.55 |
| 24 | 12 | 4c8e2c8 | 96 | 0.776 | 1.241 | 0.792 | 0.33 | 0.23 | 8.74 |
| 24 | 48 | 3dea6f5 | 48 | 2.019 | 84.382 | 2.047 | 4.40 | 3.66 | 8.71 |
| 24 | 48 | 4c8e2c8 | 48 | 2.637 | 3.229 | 2.718 | 0.45 | 0.36 | 10.28 |
| 144 | 12 | 3dea6f5 | 96 | 2.389 | 31.004 | 2.362 | 3.57 | 3.04 | 8.63 |
| 144 | 12 | 4c8e2c8 | 96 | 3.088 | 3.505 | 3.047 | 1.00 | 0.91 | 10.09 |
| 144 | 48 | 3dea6f5 | 48 | 10.255 | 477.074 | 9.585 | 24.52 | 21.01 | 13.23 |
| 144 | 48 | 4c8e2c8 | 48 | 13.441 | 12.969 | 13.356 | 2.29 | 1.83 | 15.38 |

[24-sample log](run.log) · [Stages](stages.csv) · [Process costs](process.csv)

[144-sample log](full/run.log) · [Stages](full/stages.csv) · [Process costs](full/process.csv)

## Direct comparison with Round 6

In table order, refresh changed by +0.3%, −2.0%, +2.0% and −4.0%. At 48 accounts with 144 samples each, median reopening time rose by 0.829 ms (+6.7%), though only three of six pairs were slower. Median peak memory rose by 0.09 to 0.23 MiB across the four workloads. Small differences may reflect background activity on the shared Mac.

| Samples | Accounts | Core | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 24 | 12 | efd775d | 96 | 0.832 | 1.450 | 0.829 | 0.33 | 0.30 | 8.69 |
| 24 | 12 | 4c8e2c8 | 96 | 0.881 | 1.455 | 0.826 | 0.34 | 0.30 | 8.79 |
| 24 | 48 | efd775d | 48 | 2.955 | 3.896 | 2.771 | 0.51 | 0.42 | 10.13 |
| 24 | 48 | 4c8e2c8 | 48 | 2.990 | 3.817 | 2.823 | 0.54 | 0.45 | 10.34 |
| 144 | 12 | efd775d | 96 | 2.988 | 3.256 | 2.771 | 0.93 | 0.85 | 10.01 |
| 144 | 12 | 4c8e2c8 | 96 | 2.799 | 3.321 | 2.825 | 0.93 | 0.86 | 10.09 |
| 144 | 48 | efd775d | 48 | 12.342 | 13.571 | 12.379 | 1.88 | 1.69 | 15.16 |
| 144 | 48 | 4c8e2c8 | 48 | 13.081 | 13.026 | 13.207 | 1.93 | 1.76 | 15.38 |

[24-sample log](paired/run.log) · [Stages](paired/stages.csv) · [Process costs](paired/process.csv)

[144-sample log](paired/full/run.log) · [Stages](paired/full/stages.csv) · [Process costs](paired/full/process.csv)

## Scope and verification

The [matched protocol](../README.md) alternated build order in six process pairs per workload on 27 December 2026. Fresh stores held [24](../Bench.swift) or [144](../final/full/Bench.swift) history samples per account. A synthetic probe supplied one new reading. The original baseline had discovery disabled and seeded profiles bypassed discovery. The [identity record](identity.log) identifies the revisions and core trees. Each retained efd775d executable matched its previous SHA-256 and both prior CSVs matched the corresponding evidence. The paired runs reused the exact 4c8e2c8 executables from the original comparison.

Stage times are medians across stores. Wall time and CPU sum six processes per row including startup, preflight and assertions. RSS is the median process peak. Seeding and [independent checks](../final/check.py) ran outside the timed processes. These checks matched process and stage times, reread all stores and verified account IDs, history depth, quota and source. Recompute [pair statistics](comparison.log) with `python3 -B comparison.py` and check the evidence with `shasum -a 256 -c SHA256SUMS` in this directory.

Compare builds only within a matched run. These measurements exclude app launch, UI responsiveness, live providers, energy use, cold disk, release builds and older devices.
