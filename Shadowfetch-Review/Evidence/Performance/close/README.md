# Matched engine timings at 0216307

Refresh improved against the isolated 3dea6f5 baseline across both history depths. With 48 accounts and full histories, median refresh dropped from 716.104 to 18.093 ms. Engine construction and reopening were slower on the new core.

## Baseline comparison

| Samples | Accounts | Revision | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 24 | 12 | 3dea6f5 | 96 | 1.054 | 12.663 | 1.031 | 1.59 | 1.12 | 7.70 |
| 24 | 12 | 0216307 | 96 | 1.344 | 2.250 | 1.245 | 0.58 | 0.40 | 8.78 |
| 24 | 48 | 3dea6f5 | 48 | 3.214 | 132.950 | 3.265 | 6.99 | 5.70 | 9.16 |
| 24 | 48 | 0216307 | 48 | 4.748 | 5.710 | 4.618 | 0.79 | 0.68 | 10.55 |
| 144 | 12 | 3dea6f5 | 96 | 3.396 | 49.239 | 3.644 | 5.91 | 4.46 | 9.33 |
| 144 | 12 | 0216307 | 96 | 4.228 | 5.020 | 4.231 | 1.48 | 1.28 | 10.55 |
| 144 | 48 | 3dea6f5 | 48 | 13.897 | 716.104 | 13.016 | 39.42 | 28.54 | 15.05 |
| 144 | 48 | 0216307 | 48 | 18.444 | 18.093 | 19.988 | 3.21 | 2.48 | 17.01 |

The [24-sample log](run.log) and [144-sample log](full/run.log) record archive hashes and validation. Raw [24-sample stages](stages.csv), [process totals](process.csv), [full stages](full/stages.csv) and [full process totals](full/process.csv) are separate.

## Direct comparison with 544ba1d

The largest workload shows a repeatable regression. At 48 accounts and 144 samples, construction took 2.041 ms longer (+15.1%) and reopening took 1.189 ms longer (+8.7%). Both were slower in all six matched pairs. Median process peak grew 1.11 MiB. Refresh rose 0.318 ms (+1.9%) in this workload and was slightly faster in the other three. The measurements show no consistent material refresh regression.

| Samples | Accounts | Revision | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 24 | 12 | 544ba1d | 96 | 1.051 | 2.110 | 1.100 | 0.64 | 0.36 | 8.66 |
| 24 | 12 | 0216307 | 96 | 1.229 | 2.096 | 1.268 | 0.58 | 0.41 | 8.80 |
| 24 | 48 | 544ba1d | 48 | 3.993 | 5.466 | 3.846 | 0.85 | 0.59 | 10.32 |
| 24 | 48 | 0216307 | 48 | 4.353 | 5.391 | 4.446 | 0.88 | 0.66 | 10.52 |
| 144 | 12 | 544ba1d | 96 | 3.938 | 11.891 | 3.830 | 2.25 | 1.25 | 10.33 |
| 144 | 12 | 0216307 | 96 | 4.093 | 11.845 | 4.099 | 2.11 | 1.21 | 10.59 |
| 144 | 48 | 544ba1d | 48 | 13.496 | 16.591 | 13.720 | 2.19 | 1.88 | 15.62 |
| 144 | 48 | 0216307 | 48 | 15.537 | 16.909 | 14.909 | 2.41 | 2.09 | 16.73 |

The direct comparison reran the preserved candidate executables in alternating pairs with fresh fixtures. Their original raw timing files matched the [544ba1d results](../final/README.md) and this run byte for byte. In the [24-sample](paired/run.log) and [full](paired/full/run.log) control directories the logs identify executable hashes and the CSV baseline is 544ba1d.

## Scope and verification

The [original protocol](../README.md) uses six process pairs per workload. Columns report stage medians, summed wall and CPU times, and median peak RSS. We used the unchanged [24-sample](../Bench.swift) and [144-sample](../final/full/Bench.swift) harnesses. The independent [disk check](../final/check.py) passed for all 576 baseline cycles and all 576 additional control cycles. [Checksums](SHA256SUMS) cover the harnesses, runner, checks, raw timings and logs.

This was an offline debug test on a shared arm64 Mac on 27 December 2026. Other tests, rendering and packaging work overlapped the main measurements. Use within-run comparisons. Results exclude cold app launch, live network delays, rendering and release performance.
