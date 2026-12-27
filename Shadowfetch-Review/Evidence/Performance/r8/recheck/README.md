# Repeat comparison with 24 samples per account

The [first trial](../paired/run.log) showed lower refresh medians but slower refresh in four of six process pairs at each account count. Three additional trials exposed missed limits at both account counts. Three later trials checked whether that result persisted. The matched 48-account result exceeded the 10% refresh limit in the later group (+11.88%) and across all trials (+11.86%). All seven trials are included. Differences use unrounded values.

| Accounts | Initial | Repeat 1 | Repeat 2 | Repeat 3 | Repeat 4 | Repeat 5 | Repeat 6 | Trials over 10% |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 12 | −4.05% | +0.01% | +11.46% | +2.00% | +13.38% | +5.93% | +4.75% | 2 of 7 |
| 48 | −5.30% | +5.29% | +16.76% | +28.75% | +11.89% | +8.37% | +21.41% | 4 of 7 |

The pooled 12-account refresh rose from 1.779 to 1.931 ms (+8.53%, 672 cycles per build). It was slower in 30 of 42 pairs. The pooled 48-account refresh rose from 4.455 to 4.983 ms (+11.86%, 336 cycles per build). It was slower in 34 of 42 pairs. Reopening rose by 12.94% and 16.55%, respectively. This recurring cost merits profiling. Shared-host timing variation is visible in repeat 5 where the 12-account candidate took 1.68 seconds of wall time and used 0.31 seconds of CPU across six processes.

## Trial costs

The six repeats alone added 1,728 fresh stores, 41,472 account instances and 144 processes. All disk and timing checks passed. The new source tags matched for 20,736 candidate instances. The repeats used 15.91 seconds of wall time and 10.38 seconds of CPU across all measured processes. Initial rows are included here for comparison and counted once in the [overall totals](../README.md).

| Trial | Accounts | Core | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| Initial | 12 | 4c8e2c8 | 96 | 1.139 | 2.017 | 1.235 | 0.56 | 0.38 | 8.94 |
| Initial | 12 | 306b2da | 96 | 1.101 | 1.935 | 1.342 | 0.51 | 0.39 | 9.08 |
| Initial | 48 | 4c8e2c8 | 48 | 3.663 | 5.428 | 3.744 | 0.72 | 0.54 | 10.38 |
| Initial | 48 | 306b2da | 48 | 3.808 | 5.141 | 4.191 | 0.68 | 0.61 | 10.69 |
| Repeat 1 | 12 | 4c8e2c8 | 96 | 1.081 | 2.985 | 1.200 | 0.62 | 0.36 | 8.92 |
| Repeat 1 | 12 | 306b2da | 96 | 1.102 | 2.985 | 1.332 | 0.62 | 0.38 | 9.04 |
| Repeat 1 | 48 | 4c8e2c8 | 48 | 4.562 | 5.494 | 4.057 | 0.83 | 0.67 | 10.86 |
| Repeat 1 | 48 | 306b2da | 48 | 4.581 | 5.785 | 4.807 | 0.83 | 0.73 | 11.22 |
| Repeat 2 | 12 | 4c8e2c8 | 96 | 1.111 | 2.185 | 1.250 | 0.57 | 0.41 | 8.95 |
| Repeat 2 | 12 | 306b2da | 96 | 1.275 | 2.435 | 1.524 | 0.62 | 0.43 | 9.16 |
| Repeat 2 | 48 | 4c8e2c8 | 48 | 4.509 | 5.662 | 4.561 | 1.23 | 0.68 | 10.78 |
| Repeat 2 | 48 | 306b2da | 48 | 4.234 | 6.611 | 4.813 | 0.86 | 0.72 | 11.17 |
| Repeat 3 | 12 | 4c8e2c8 | 96 | 1.040 | 2.193 | 1.104 | 0.74 | 0.37 | 8.92 |
| Repeat 3 | 12 | 306b2da | 96 | 1.108 | 2.237 | 1.256 | 0.62 | 0.38 | 9.08 |
| Repeat 3 | 48 | 4c8e2c8 | 48 | 2.998 | 3.620 | 2.994 | 0.51 | 0.41 | 10.26 |
| Repeat 3 | 48 | 306b2da | 48 | 3.021 | 4.661 | 3.458 | 0.64 | 0.44 | 10.62 |
| Repeat 4 | 12 | 4c8e2c8 | 96 | 0.787 | 1.271 | 0.807 | 0.33 | 0.24 | 8.77 |
| Repeat 4 | 12 | 306b2da | 96 | 0.834 | 1.441 | 0.947 | 0.39 | 0.26 | 8.95 |
| Repeat 4 | 48 | 4c8e2c8 | 48 | 2.907 | 3.918 | 3.058 | 0.52 | 0.38 | 10.26 |
| Repeat 4 | 48 | 306b2da | 48 | 3.190 | 4.384 | 3.502 | 0.60 | 0.43 | 10.60 |
| Repeat 5 | 12 | 4c8e2c8 | 96 | 0.960 | 1.622 | 0.996 | 0.53 | 0.31 | 8.76 |
| Repeat 5 | 12 | 306b2da | 96 | 0.993 | 1.718 | 1.133 | 1.68 | 0.31 | 8.95 |
| Repeat 5 | 48 | 4c8e2c8 | 48 | 3.301 | 4.162 | 3.482 | 0.61 | 0.44 | 10.35 |
| Repeat 5 | 48 | 306b2da | 48 | 3.476 | 4.510 | 3.942 | 0.67 | 0.49 | 10.60 |
| Repeat 6 | 12 | 4c8e2c8 | 96 | 0.964 | 1.538 | 1.005 | 0.37 | 0.30 | 8.75 |
| Repeat 6 | 12 | 306b2da | 96 | 0.962 | 1.611 | 1.130 | 0.38 | 0.30 | 8.97 |
| Repeat 6 | 48 | 4c8e2c8 | 48 | 3.232 | 3.816 | 3.194 | 0.52 | 0.42 | 10.31 |
| Repeat 6 | 48 | 306b2da | 48 | 3.557 | 4.634 | 4.035 | 0.62 | 0.52 | 10.60 |

[Repeat 1](24-1/run.log) · [Repeat 2](24-2/run.log) · [Repeat 3](24-3/run.log) · [Repeat 4](24-4/run.log) · [Repeat 5](24-5/run.log) · [Repeat 6](24-6/run.log)

Each run directory contains the process and stage CSVs and source check output. The [comparison script](compare.py) verifies matching executable hashes, counts and order, and recomputes [trial and pooled statistics](comparison.log). Pooled medians use all individual stages across the specified trials.
