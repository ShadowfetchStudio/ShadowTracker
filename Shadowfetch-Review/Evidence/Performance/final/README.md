# Warm engine comparison at 544ba1d

The final core refreshed 12 accounts in 2.080 ms and 48 in 4.020 ms with 24 history samples per account. Construction and reopening both regressed against the matched baseline, by 0.209–0.880 ms. The median process peak rose by 0.72–0.99 MiB.

## 24 initial samples per account

| Accounts | Build | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 12 | baseline | 96 | 0.802 | 10.629 | 0.881 | 1.41 | 1.00 | 7.72 |
| 12 | candidate | 96 | 1.074 | 2.080 | 1.090 | 0.54 | 0.37 | 8.71 |
| 48 | baseline | 48 | 2.503 | 108.218 | 2.344 | 6.14 | 4.51 | 9.05 |
| 48 | candidate | 48 | 3.338 | 4.020 | 3.224 | 0.71 | 0.46 | 9.77 |

[Stage timings](stages.csv) and [process timings](process.csv) used the original [harness](../Bench.swift).

## 144 initial samples per account

| Accounts | Build | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 12 | baseline | 96 | 3.433 | 50.619 | 3.183 | 7.36 | 4.25 | 9.29 |
| 12 | candidate | 96 | 3.768 | 5.582 | 3.813 | 1.58 | 1.17 | 10.33 |
| 48 | baseline | 48 | 11.921 | 631.638 | 11.896 | 35.79 | 25.16 | 15.27 |
| 48 | candidate | 48 | 13.682 | 14.687 | 13.469 | 2.32 | 1.82 | 14.85 |

[Stage timings](full/stages.csv) and [process timings](full/process.csv) used the [full-history harness](full/Bench.swift). It seeds 144 samples at 20-minute intervals ending 10 minutes before refresh to keep the oldest inside 48 hours. Each account retains 144 samples after refresh. Construction and reopening cost an additional 0.335–1.761 ms. Median peak memory rose 1.04 MiB at 12 accounts and fell 0.42 MiB at 48.

## Scope and verification

The [matched protocol](../README.md) alternated build order in six pairs per workload. Stage values are medians. Wall and CPU times sum six processes per row. RSS is median peak resident memory. All 576 synthetic cycles passed. A [separate JSON check](check.py) confirmed the expected account IDs, retained sample counts and refreshed values for 13,824 account instances after reopening.

Both workloads used the same arm64 Mac and Swift debug libraries on 27 December 2026. The 24-sample run took 14 seconds and the full run 55 seconds including compilation and seeding. Build and test work could overlap on this shared host. Both baseline and candidate were slower than the earlier 24-sample timings. Use within-run comparisons. These results exclude cold app launch, UI responsiveness, live services, idle energy and release builds.

* The isolated baseline at 3dea6f5 with discovery disabled used archive SHA-256 `62134ea666152e98d222f9b199db6eede2d97d8ef40fbedd7c61fe3cbfb5991e`.
* The candidate at 544ba1d used archive SHA-256 `6be764f34ae1930b6aa0dc738a34248d09cfbad91dd6b0ae1aee2b9481e0059a`.

[Checksums](SHA256SUMS) cover both harnesses and all four timing files. Run `python3 -B ../summary.py .` and `python3 -B ../summary.py full` here to regenerate the table rows. For a full rerun use the [original runner](../run.py) from the workspace root with its harness path pointing to `final/full/Bench.swift`. Pass its printed scratch directory and initial depth to `check.py`.
