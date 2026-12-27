# Tagged-store measurements at 7e5526a

**All pooled median refresh results stayed within the 10% limit. Three individual trials exceeded it.** Against Round 7 with 48 accounts and 24 samples each, the median rose from 3.628 to 3.716 ms (+2.42%). Two of ten trial medians exceeded the limit. The three later confirmations together measured +5.12%, with none over the limit. Against Round 8 at the same size, median refresh fell by 8.67%. The build still incurred higher construction and reopen costs than Round 7.

These results use new, identical inputs for all four builds. Earlier runs with untagged sources answer a different question. Their timings and the Round 8 miss remain separate. With the final ownership rules, an engine must check an untagged local profile again before displaying its prior quota. Timing an engine that withheld its starting data would change the workload.

## Median refresh in milliseconds

Each row compares only its own paired processes. An account count of 12 represents 96 stages per build in each trial, and 48 represents 48 stages. Each trial has six process pairs at each account count. The budget column counts trial medians exceeding 110% of the control. Pooled medians use all individual samples.

| Control | Samples | Accounts | Trials | Control ms | 7e5526a ms | Change | Over budget | Slower pairs |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 3dea6f5 | 24 | 12 | 1 | 9.627 | 1.557 | −83.83% | 0 | 0/6 |
| 3dea6f5 | 24 | 48 | 1 | 118.894 | 3.959 | −96.67% | 0 | 0/6 |
| 3dea6f5 | 144 | 12 | 1 | 40.444 | 4.352 | −89.24% | 0 | 0/6 |
| 3dea6f5 | 144 | 48 | 1 | 536.754 | 14.751 | −97.25% | 0 | 0/6 |
| 4c8e2c8 | 24 | 12 | 10 | 1.290 | 1.369 | +6.17% | 1 | 49/60 |
| 4c8e2c8 | 24 | 48 | 10 | 3.628 | 3.716 | +2.42% | 2 | 38/60 |
| 4c8e2c8 | 144 | 12 | 1 | 4.364 | 4.360 | −0.09% | 0 | 3/6 |
| 4c8e2c8 | 144 | 48 | 1 | 15.821 | 15.265 | −3.51% | 0 | 2/6 |
| 306b2da | 24 | 12 | 4 | 1.285 | 1.262 | −1.78% | 0 | 9/24 |
| 306b2da | 24 | 48 | 4 | 3.831 | 3.499 | −8.67% | 0 | 6/24 |
| 306b2da | 144 | 12 | 1 | 3.844 | 3.841 | −0.08% | 0 | 3/6 |
| 306b2da | 144 | 48 | 1 | 12.704 | 11.556 | −9.03% | 0 | 1/6 |

### Variability and costs

The first sweep ran while other suites could overlap. Against Round 7, the 12-account [initial trial](paired/24/run.log) rose 10.83%. At 48 accounts [repeat 3](repeat/3/run.log) rose 27.15% and [repeat 4](repeat/4/run.log) rose 14.40%. The first seven trials together yielded +5.81% and +1.84% for 12 and 48 accounts respectively. After the anticipated two-minute overlap, three later confirmations gave +4.80% and +5.12%. The shared Mac was never reserved exclusively. Small absolute differences and variation between trials limit what this establishes about real users.

With 48 accounts and 144 samples, construction rose from 11.124 to 16.410 ms against the original build and reopening from 10.816 to 15.825 ms. Median peak resident memory rose from 14.156 to 15.703 MiB. Total CPU across six processes fell from 23.22 to 2.05 seconds. Against Round 7 at 24 samples, pooled construction rose 13.07% at 12 accounts and 9.09% at 48. Reopening rose 11.41% and 8.76%. Only refresh carries the 10% limit.

| Group | Trials | Stores | Processes | Wall seconds | CPU seconds |
|---|---:|---:|---:|---:|---:|
| Initial, all controls at both depths | 6 | 1,728 | 144 | 65.70 | 51.98 |
| Round 7 repeats at depth 24 | 6 | 1,728 | 144 | 12.20 | 9.21 |
| Later Round 7 and 8 confirmations at depth 24 | 6 | 1,728 | 144 | 11.58 | 8.50 |
| All timed runs | 18 | 5,184 | 432 | 89.48 | 69.69 |

Process costs include startup, preflight and assertions. They exclude fixture preparation, compilation, separate disk validation and the restoration scenarios. See [full stage, CPU, wall and RSS results](comparison.log). The run folder named in each section contains process.csv, stages.csv and run.log.

## Matched inputs and independent checks

The [runner](run.py) used the same [24-sample](../Bench.swift) and [144-sample](../final/full/Bench.swift) Swift harnesses as previous measurements. It verified the [retained executables](identity.log) and prior CSVs. Both previously retained original executables matched across two earlier runs at each depth. The isolated original archive has local discovery disabled. Preseeded profiles bypass discovery. Each build ran first in three pairs and second in three pairs per trial. Each timed process performed one offline refresh per store, bounded by construction and a separate reopening in that process.

The [fixture preparation](tagged.py) used the original runner to seed each workload once. Each profile had its own synthetic directory, identity, source fingerprint in the cache and matching source tag on the last history point. The original build can only read an array cache. All builds started from that same array. Newer engines convert it to format 2 during construction. The original and Round 7 drop the newer marker fields on write, which the check explicitly distinguishes from Round 8 and 9 persistence. All four starting files were reread and verified byte for byte before timing, including fixed timestamps in completed 20-minute buckets. The oldest seed stayed over a minute inside the 48-hour cutoff throughout. See the [input manifest](inputs.log) and [preflight results](smoke.log).

[Disk checks](../final/check.py) and a second [read-only audit](audit.log) verified 5,184 stores and 124,416 synthetic account instances, including 62,208 on 7e5526a. The checks cover exact profiles and settings, account identifiers, source tags, 30% to 42% refresh, history retention, chronology and process timing alignment.

### Changed destinations and readings

All [12 restoration cases](restore.log) passed on disposable copies of 48-account outputs. The [Swift checks](Restore.swift) opened each result twice and the [disk checks](restore.py) verified all 576 account instances. The source specimens retained their original hashes.

- The final engine withheld pre-tagging local quotas from original and Round 7 outputs until a new synthetic check. That row restarted with one verified point.
- For Round 8 and 9 outputs at both depths, changing the folder while keeping the account ID and email blocked a stale writer and withheld the old quota. The new check restored only the new reading.
- Two engines refreshing different rows retained both updates after reopening.

The fixtures use synthetic custom folders. This work does not establish live provider latency, UI performance, production memory, cold start, energy use, compatibility on older devices or the cost of any individual code change.

## Reproduction

From this directory run `python3 -B compare.py` and compare the output with [comparison.log](comparison.log). Verify the retained evidence with `shasum -a 256 -c SHA256SUMS`.

To rerun locally with the retained workspace binary caches, the 7e5526a debug archive and matching source tree, set `D=projects/shadowtracker/Shadowfetch-Review/Evidence/Performance/r9` at the workspace root. Start near the beginning of a 20-minute bucket. Run `python3 -B "$D/run.py" 7e5526a` and keep its first line as the new scratch path. Pass that path to `confirm.py` for the additional six trials, then to `restore.py` and `compare.py`. The original input times and scratch paths are unique to this run. [audit.py](audit.py) checks only the original scratch set against the retained hashes.
