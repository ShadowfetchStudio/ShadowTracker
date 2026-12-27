# Intermediate engine measurements at a4399a7, 27 December 2026

Refresh time fell at both account counts. Moving from 12 to 48 accounts increased median refresh time about 10.7× on the baseline and 2.8× on the candidate. The candidate saves history once per batch. Construction and reopening took slightly longer, and the median process peak grew by about 0.7 MiB.

| Accounts | Build | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 12 | baseline | 96 | 0.483 | 7.661 | 0.509 | 0.84 | 0.62 | 7.54 |
| 12 | candidate | 96 | 0.546 | 1.050 | 0.562 | 0.24 | 0.12 | 8.27 |
| 48 | baseline | 48 | 1.888 | 82.355 | 1.963 | 4.25 | 3.47 | 8.65 |
| 48 | candidate | 48 | 1.984 | 2.895 | 2.050 | 0.38 | 0.28 | 9.39 |

These measurements preceded the cleanup journal. See the [primary report](../README.md) for the shared protocol and later results. The 288 prior cycles passed. [Stages](stages.csv) and [process measurements](process.csv) were retained separately. The a4399a7 debug archive SHA-256 was `c7c351e55480c43377938306a2432ec38e7e71b807c972a55b6ece97ccc588e1`.
