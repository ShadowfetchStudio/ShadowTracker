# Matched engine measurements at 9332820

All 1,152 cycles passed across 96 timed processes and 27,648 synthetic account instances. Refresh was faster in all 24 pairs against the original baseline. The R4 comparison showed no consistent material timing regression.

## Original baseline

With 48 accounts and full histories, median refresh fell from 574.721 to 14.366 ms. Construction cost an additional 3.416 ms (+31.0%) and reopening cost 3.874 ms (+36.2%). Both were slower in all six pairs. Median peak resident memory rose 1.70 MiB.

| Samples | Accounts | Core | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 24 | 12 | 3dea6f5 | 96 | 0.752 | 14.222 | 0.783 | 1.74 | 0.95 | 7.70 |
| 24 | 12 | 9332820 | 96 | 0.966 | 2.032 | 1.038 | 0.49 | 0.33 | 8.77 |
| 24 | 48 | 3dea6f5 | 48 | 2.544 | 244.967 | 2.582 | 13.84 | 4.73 | 9.12 |
| 24 | 48 | 9332820 | 48 | 3.517 | 6.712 | 3.455 | 0.79 | 0.51 | 10.23 |
| 144 | 12 | 3dea6f5 | 96 | 2.899 | 38.676 | 2.820 | 5.17 | 3.59 | 9.30 |
| 144 | 12 | 9332820 | 96 | 3.819 | 4.270 | 3.732 | 1.24 | 1.07 | 10.33 |
| 144 | 48 | 3dea6f5 | 48 | 11.035 | 574.721 | 10.693 | 29.39 | 23.57 | 14.39 |
| 144 | 48 | 9332820 | 48 | 14.451 | 14.366 | 14.567 | 2.24 | 1.98 | 16.09 |

[24-sample log](run.log) · [Stages](stages.csv) · [Processes](process.csv)

[144-sample log](full/run.log) · [Stages](full/stages.csv) · [Processes](full/process.csv)

## R4 comparison

The largest refresh increase was 0.117 ms (+2.7%) at 48 accounts with 24 samples. The corresponding six-process CPU total rose from 0.52 to 0.55 s. Refresh was faster in the other three workloads. With 48 accounts and full histories, the median process peak rose 0.27 MiB while CPU time declined by 0.07 s.

| Samples | Accounts | Core | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 24 | 12 | 2ced119 | 96 | 1.026 | 1.799 | 1.094 | 0.43 | 0.34 | 8.75 |
| 24 | 12 | 9332820 | 96 | 1.000 | 1.682 | 1.001 | 0.40 | 0.32 | 8.78 |
| 24 | 48 | 2ced119 | 48 | 3.600 | 4.306 | 3.602 | 0.60 | 0.52 | 10.06 |
| 24 | 48 | 9332820 | 48 | 3.647 | 4.422 | 3.575 | 0.59 | 0.55 | 10.18 |
| 144 | 12 | 2ced119 | 96 | 3.814 | 4.428 | 3.626 | 1.19 | 1.04 | 10.35 |
| 144 | 12 | 9332820 | 96 | 3.814 | 4.335 | 3.665 | 1.16 | 1.03 | 10.12 |
| 144 | 48 | 2ced119 | 48 | 14.495 | 14.565 | 14.354 | 2.33 | 2.03 | 14.98 |
| 144 | 48 | 9332820 | 48 | 14.463 | 14.403 | 13.895 | 2.10 | 1.96 | 15.25 |

[24-sample log](paired/run.log) · [Stages](paired/stages.csv) · [Processes](paired/process.csv)

[144-sample log](paired/full/run.log) · [Stages](paired/full/stages.csv) · [Processes](paired/full/process.csv)

The direct comparison reused the retained 0216307 benchmark executables. R4 at 2ced119 changed only a CLI test. The [identity log](identity.log) confirms identical core trees and package manifests, matching prior executable hashes and matching prior CSVs. The paired CSV baseline is the R4 core. The original baseline uses 3dea6f5 with local discovery disabled.

## Scope and checks

The [matched protocol](../README.md) alternated build order in six pairs per workload using the unchanged [24-sample](../Bench.swift) and [144-sample](../final/full/Bench.swift) harnesses. Stage values are medians. Wall and CPU times sum the six measured processes per row. RSS is median peak resident memory. [Pairwise differences](comparison.log) use unrounded times.

The [disk check](../final/check.py) independently reread all 576 stores in each comparison and verified IDs, retained history counts and refreshed readings. Run `python3 -B comparison.py` for pair comparisons and `shasum -a 256 -c SHA256SUMS` here to verify the files.

These offline debug runs used the same arm64 Mac on 27 December 2026. Release tests, rendering and packaging overlapped the original comparison. Compare builds within each section. Results exclude cold app launch, UI readiness, live provider latency and release performance.
