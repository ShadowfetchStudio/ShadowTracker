# Matched engine measurements, 27 December 2026

Refresh time fell at both account counts. Moving from 12 to 48 accounts increased median refresh time about 10.5× on the baseline and 2.4× on the candidate. The candidate saves history once per batch. Construction and reopening took slightly longer, and the median process peak grew by 0.8 to 0.9 MiB.

| Accounts | Build | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 12 | baseline | 96 | 0.551 | 7.913 | 0.594 | 0.94 | 0.67 | 7.57 |
| 12 | candidate | 96 | 0.627 | 1.200 | 0.661 | 0.29 | 0.19 | 8.45 |
| 48 | baseline | 48 | 1.918 | 83.058 | 1.958 | 4.33 | 3.50 | 8.69 |
| 48 | candidate | 48 | 2.141 | 2.928 | 2.145 | 0.38 | 0.30 | 9.48 |

Each row covers six processes. Baseline ran first in three pairs and second in three. Each cycle used a separate preseeded directory with enabled synthetic profiles, settings, one cached reading per account and 24 history samples per account. The harness checked each nonempty profile file before constructing the engine. It verified that every injected probe's new reading and the 25th history sample survived reopening. All 288 cycles passed. An independent read of the resulting JSON confirmed account IDs, sample counts and latest usage in all 288 directories. No real provider, network, Keychain or user account was used.

Stage values are medians of monotonic timings from [stages.csv](stages.csv). Refresh covers the awaited refresh of all accounts through persistence. Reopening constructs new stores and an engine in the same process. [process.csv](process.csv) contains individual `/usr/bin/time -lp` values. Wall time and CPU time (user plus system) are six-process totals, including startup, preflight and assertions, excluding fixture preparation. Process times have 0.01 s resolution. RSS is median peak resident memory across those processes.

This warm-file debug workload excludes UI launch, rendering, idle polling, live transport delay, cold disk, migration and release builds. Timings describe this host and run. Small differences can reflect background activity.

## Reproduction

From the workspace root, run `python3 -B projects/shadowtracker/Shadowfetch-Review/Evidence/Performance/run.py` with the two debug libraries in place. Pass the printed scratch directory to `summary.py`. Both binaries use [Bench.swift](Bench.swift) on arm64 macOS 27.3.1 with Apple Swift 6.4.

* The isolated baseline uses 3dea6f5 with local discovery disabled in AccountDiscovery.swift. The preseeded profiles bypass that path. Its debug archive SHA-256 was `62134ea666152e98d222f9b199db6eede2d97d8ef40fbedd7c61fe3cbfb5991e`.
* The candidate core was measured at 387a063. Its debug archive SHA-256 was `adca873ae580fffe35d8e1368e28391b9203d3b2d1bfeade8c0385ce000ba696`.

The [earlier a4399a7 measurements](a4399a7/README.md) are separate from this comparison.
