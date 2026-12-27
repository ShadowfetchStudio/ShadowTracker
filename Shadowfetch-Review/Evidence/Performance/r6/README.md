# Matched engine measurements at efd775d

All 1,152 warm debug cycles passed across 96 measured processes and 27,648 synthetic account instances. All four matched refresh workloads improved against 3dea6f5. One of four exceeded the 10% limit against 9332820. Three additional full-history comparisons did not reproduce that magnitude. The additional original repeat and three Round 5 repeats comprise another 1,152 independently validated cycles.

## Original baseline

At 48 accounts with 144 samples each, refresh fell from 1,422.704 to 40.555 ms. Construction increased by 15.016 ms, reopening by 9.593 ms and median peak resident memory by 2.46 MiB. CPU time declined from 29.92 to 2.54 seconds across six processes per build. Baseline process wall times varied from 7.30 to 18.60 seconds with CPU totals between 4.25 and 5.25 seconds per process. This was a heavily contended run. The [full-history repeat](recheck/README.md) records the same binaries separately.

| Samples | Accounts | Core | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 24 | 12 | 3dea6f5 | 96 | 1.172 | 13.862 | 1.136 | 1.95 | 1.21 | 7.77 |
| 24 | 12 | efd775d | 96 | 1.272 | 2.200 | 1.387 | 0.56 | 0.41 | 8.84 |
| 24 | 48 | 3dea6f5 | 48 | 3.501 | 156.385 | 3.819 | 8.34 | 6.23 | 9.15 |
| 24 | 48 | efd775d | 48 | 4.482 | 5.727 | 4.806 | 0.80 | 0.67 | 10.69 |
| 144 | 12 | 3dea6f5 | 96 | 3.795 | 50.068 | 3.915 | 6.39 | 4.64 | 9.30 |
| 144 | 12 | efd775d | 96 | 4.913 | 5.909 | 4.742 | 1.60 | 1.42 | 10.69 |
| 144 | 48 | 3dea6f5 | 48 | 18.171 | 1422.704 | 16.764 | 76.06 | 29.92 | 15.06 |
| 144 | 48 | efd775d | 48 | 33.187 | 40.555 | 26.357 | 6.34 | 2.54 | 17.52 |

[24-sample log](run.log) · [Stages](stages.csv) · [Process costs](process.csv)

[144-sample log](full/run.log) · [Stages](full/stages.csv) · [Process costs](full/process.csv)

## Direct comparison with Round 5

Refresh was slower by 0.9%, 4.1%, 14.7% and 2.9% in the order shown. At 12 accounts with full histories, refresh increased by 0.509 ms. It was slower in five of six process pairs. The [three repeats](recheck/README.md) preserved the slowdown direction at this workload, although their individual increases were 3.56%, 1.92% and 0.74%. The combined median across all four trials rose from 3.977 to 4.129 ms (+3.83%). Keep the initial budget miss visible. Neither a device-level regression nor equivalence is established.

| Samples | Accounts | Core | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 24 | 12 | 9332820 | 96 | 1.094 | 2.022 | 1.140 | 0.67 | 0.37 | 8.88 |
| 24 | 12 | efd775d | 96 | 1.090 | 2.040 | 1.144 | 0.49 | 0.37 | 8.90 |
| 24 | 48 | 9332820 | 48 | 3.464 | 4.128 | 3.539 | 0.60 | 0.48 | 10.13 |
| 24 | 48 | efd775d | 48 | 3.576 | 4.299 | 3.525 | 0.61 | 0.47 | 10.21 |
| 144 | 12 | 9332820 | 96 | 3.160 | 3.464 | 3.162 | 1.01 | 0.93 | 10.07 |
| 144 | 12 | efd775d | 96 | 3.446 | 3.972 | 3.192 | 1.09 | 0.98 | 10.03 |
| 144 | 48 | 9332820 | 48 | 13.040 | 12.823 | 12.739 | 1.90 | 1.78 | 15.16 |
| 144 | 48 | efd775d | 48 | 12.924 | 13.189 | 12.098 | 1.97 | 1.79 | 15.20 |

[24-sample log](paired/run.log) · [Stages](paired/stages.csv) · [Process costs](paired/process.csv)

[144-sample log](paired/full/run.log) · [Stages](paired/full/stages.csv) · [Process costs](paired/full/process.csv)

## Scope and verification

The [matched protocol](../README.md) alternated the order of the two builds across six process pairs per workload. The [24-sample](../Bench.swift) and [144-sample](../final/full/Bench.swift) harnesses used fresh preseeded account stores and an offline probe. The original 3dea6f5 build had discovery disabled. The [identity record](identity.log) confirms the commit and core trees, plus both retained 9332820 executable hashes checked against the prior logs. Each retained runner’s two original CSVs matched the corresponding evidence byte for byte. The direct comparison paired those binaries with the exact efd775d executables used against the original.

Stage times are medians across distinct stores. Wall and CPU time sum six timed processes per row. RSS is the median of their peak resident memory. Process costs include preflight, startup and assertions. Seeding and [independent disk validation](../final/check.py) ran outside the timed process. The latter read each store again to verify account IDs, history depth, refreshed quota, source and alignment with process timing. [Pair statistics](comparison.log) use unrounded values. From this directory run `python3 -B comparison.py` to recompute them or `shasum -a 256 -c SHA256SUMS` to verify the evidence.

These offline tests ran on the shared arm64 Mac on 27 December 2026. Other build and test activity overlapped the measurements. Use comparisons only within the corresponding pairs. No conclusion about live provider delay, app launch, UI latency, energy, release memory or older hardware follows.
