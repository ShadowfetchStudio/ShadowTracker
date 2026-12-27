# Full-history repeat costs

Six process pairs per workload used the exact original and candidate executables from the corresponding [main comparisons](../README.md). Each run used fresh stores. The three comparisons against 9332820 and one against 3dea6f5 each passed the same disk and timing checks across 288 cycles, for 1,152 additional cycles, 96 timed processes and 27,648 account instances. The main Round 5 comparison in this table is the previously reported one and carries zero additional count.

The 12-account Round 5 refresh increased 14.68% in the initial comparison. The repeats yielded +3.56%, +1.92% and +0.74%. The direction was consistent. The threshold miss did not recur. Pooling all 384 cycles per build gave 3.977 → 4.129 ms (+3.83%). Across 48 accounts, the 192 cycles per build gave 14.312 → 14.401 ms (+0.62%).

Repeating the original at 48 accounts produced 602.088 → 15.638 ms refresh, 11.556 → 15.507 ms construction and 11.601 → 15.661 ms reopening. Median peak memory rose from 14.43 to 16.89 MiB. The original’s six process wall times ranged from 4.41 to 5.72 seconds, a narrower spread than the initial 7.30 to 18.60. Aggregate CPU fell from 24.76 to 2.01 seconds. The original and revised executable copies both matched the initial binaries byte for byte. The larger warm refresh improvement, higher construction and reopening times and increased resident memory remained observable.

| Run | Accounts | Core | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| R5 main | 12 | 9332820 | 96 | 3.160 | 3.464 | 3.162 | 1.01 | 0.93 | 10.07 |
| R5 main | 12 | efd775d | 96 | 3.446 | 3.972 | 3.192 | 1.09 | 0.98 | 10.03 |
| R5 main | 48 | 9332820 | 48 | 13.040 | 12.823 | 12.739 | 1.90 | 1.78 | 15.16 |
| R5 main | 48 | efd775d | 48 | 12.924 | 13.189 | 12.098 | 1.97 | 1.79 | 15.20 |
| R5 repeat 1 | 12 | 9332820 | 96 | 3.305 | 4.038 | 3.099 | 1.07 | 0.92 | 10.11 |
| R5 repeat 1 | 12 | efd775d | 96 | 3.416 | 4.182 | 3.266 | 1.11 | 0.94 | 10.04 |
| R5 repeat 1 | 48 | 9332820 | 48 | 14.118 | 14.238 | 13.983 | 2.13 | 1.92 | 15.50 |
| R5 repeat 1 | 48 | efd775d | 48 | 13.581 | 13.599 | 13.783 | 2.03 | 1.86 | 15.21 |
| R5 repeat 2 | 12 | 9332820 | 96 | 3.860 | 4.373 | 3.868 | 1.28 | 1.11 | 10.59 |
| R5 repeat 2 | 12 | efd775d | 96 | 3.885 | 4.457 | 3.764 | 1.20 | 1.10 | 10.54 |
| R5 repeat 2 | 48 | 9332820 | 48 | 15.434 | 14.912 | 15.336 | 2.31 | 2.15 | 16.98 |
| R5 repeat 2 | 48 | efd775d | 48 | 15.331 | 15.065 | 16.074 | 2.34 | 2.17 | 17.36 |
| R5 repeat 3 | 12 | 9332820 | 96 | 3.425 | 3.829 | 3.266 | 1.04 | 0.95 | 10.03 |
| R5 repeat 3 | 12 | efd775d | 96 | 3.311 | 3.857 | 3.275 | 1.06 | 0.96 | 10.04 |
| R5 repeat 3 | 48 | 9332820 | 48 | 15.022 | 14.138 | 14.446 | 2.19 | 2.04 | 15.30 |
| R5 repeat 3 | 48 | efd775d | 48 | 15.057 | 14.901 | 14.795 | 2.91 | 2.06 | 16.62 |
| Original repeat | 12 | 3dea6f5 | 96 | 2.925 | 36.081 | 2.856 | 5.92 | 3.50 | 8.82 |
| Original repeat | 12 | efd775d | 96 | 3.839 | 4.494 | 3.753 | 1.40 | 1.04 | 10.09 |
| Original repeat | 48 | 3dea6f5 | 48 | 11.556 | 602.088 | 11.601 | 31.37 | 24.76 | 14.43 |
| Original repeat | 48 | efd775d | 48 | 15.507 | 15.638 | 15.661 | 3.15 | 2.01 | 16.89 |

[Repeat 1](1/run.log) · [Repeat 2](2/run.log) · [Repeat 3](3/run.log) · [Original repeat](original/run.log) · [Results from unrounded data](comparison.log)

Each adjacent process.csv and stages.csv contains the raw timings. From here, run `python3 -B compare.py` to recompute. The repeats ran after the initial qualification, at varying shared-host load. The aggregate comparisons include the first Round 5 trial to avoid discarding the measured slowdown. Additional checks cannot resolve cold start, production memory, energy or live delay.
