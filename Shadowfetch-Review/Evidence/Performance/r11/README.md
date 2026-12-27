# Matched engine measurements at 1f4a040

**All seven 24-sample trials against 0579243 stayed within the 10% refresh limit at both account counts.** Pooling those trials, 12 accounts took 1.802 → 1.818 ms (+0.89%) and 48 took 5.082 → 5.059 ms (−0.46%). Both full-history results also stayed inside the limit. These differences are small and do not establish a speed advantage.

The comparison against 4c8e2c8 is less consistent. At 24 samples, 12 accounts missed the limit in four trials and 48 missed in two. The first 48-account full-history trial exceeded the limit by measuring a 15.21% slowdown. The repeat measured +2.07% at 48 accounts but +10.25% at 12. At 48 accounts with 24 samples, reopening rose from 3.875 to 4.457 ms against that control.

## Refresh by workload

Each trial paired six processes per build at each account count. Each build used 96 stores at 12 accounts and 48 stores at 48 accounts. Each build ran first in three pairs and second in three. The table uses the median of individual stage times across qualifying trials. Misses count individual trial medians over 110% of their paired control. Slower pairs compare within-process medians. All changes use unrounded values.

| Control | Samples | Accounts | Trials | Control ms | 1f4a040 ms | Change | Misses | Slower pairs |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 3dea6f5 | 24 | 12 | 1 | 9.641 | 1.594 | -83.46% | 0 | 0/6 |
| 3dea6f5 | 24 | 48 | 1 | 142.503 | 5.542 | -96.11% | 0 | 0/6 |
| 4c8e2c8 | 24 | 12 | 7 | 1.672 | 1.824 | +9.09% | 4 | 37/42 |
| 4c8e2c8 | 24 | 48 | 7 | 4.621 | 5.025 | +8.75% | 2 | 36/42 |
| 4c8e2c8 | 144 | 12 | 2 | 4.929 | 4.914 | -0.29% | 1 | 8/12 |
| 4c8e2c8 | 144 | 48 | 2 | 17.292 | 18.259 | +5.59% | 1 | 8/12 |
| 0579243 | 24 | 12 | 7 | 1.802 | 1.818 | +0.89% | 0 | 20/42 |
| 0579243 | 24 | 48 | 7 | 5.082 | 5.059 | -0.46% | 0 | 20/42 |
| 0579243 | 144 | 12 | 1 | 5.630 | 5.466 | -2.90% | 0 | 2/6 |
| 0579243 | 144 | 48 | 1 | 16.698 | 17.861 | +6.96% | 0 | 4/6 |

### Over-budget trials

| Trial | Control | Accounts | Control ms | 1f4a040 ms | Change |
|---|---|---:|---:|---:|---:|
| [paired/24](paired/24/run.log) | 4c8e2c8 | 12 | 1.892 | 2.101 | +11.06% |
| [repeat/4c8e2c8/1](repeat/4c8e2c8/1/run.log) | 4c8e2c8 | 12 | 1.572 | 1.758 | +11.81% |
| [repeat/4c8e2c8/3](repeat/4c8e2c8/3/run.log) | 4c8e2c8 | 12 | 1.922 | 2.147 | +11.72% |
| [repeat/4c8e2c8/6](repeat/4c8e2c8/6/run.log) | 4c8e2c8 | 12 | 1.404 | 1.571 | +11.94% |
| [repeat/4c8e2c8/4](repeat/4c8e2c8/4/run.log) | 4c8e2c8 | 48 | 3.942 | 4.391 | +11.40% |
| [repeat/4c8e2c8/5](repeat/4c8e2c8/5/run.log) | 4c8e2c8 | 48 | 3.892 | 4.528 | +16.34% |
| [followup/144](followup/144/run.log) | 4c8e2c8 | 12 | 3.853 | 4.248 | +10.25% |
| [paired/144](paired/144/run.log) | 4c8e2c8 | 48 | 23.144 | 26.665 | +15.21% |

Both original full-history trials failed a timestamp check on the original side. Their results appear separately below. The table includes both Round 7 full-history trials. [Detailed comparisons](comparison.log) contain the stages, order checks, costs and individual results. Each named folder has the corresponding process.csv, stages.csv and run.log.

### Other costs at 24 samples

| Control | Accounts | Construction ms | Reopen ms | Peak RSS MiB | CPU seconds |
|---|---:|---:|---:|---:|---:|
| 3dea6f5 | 12 | 0.786 → 1.561 | 0.837 → 1.157 | 7.531 → 9.055 | 0.86 → 0.35 |
| 3dea6f5 | 48 | 2.982 → 6.090 | 3.130 → 4.935 | 9.570 → 11.898 | 5.59 → 0.73 |
| 4c8e2c8 | 12 | 1.546 → 1.737 | 1.099 → 1.265 | 8.805 → 9.125 | 2.42 → 2.75 |
| 4c8e2c8 | 48 | 4.626 → 5.248 | 3.875 → 4.457 | 10.594 → 11.375 | 4.01 → 4.48 |
| 0579243 | 12 | 1.828 → 1.752 | 1.345 → 1.300 | 9.227 → 9.109 | 2.86 → 2.81 |
| 0579243 | 48 | 5.549 → 5.248 | 4.635 → 4.438 | 11.375 → 11.312 | 4.73 → 4.58 |

Construction includes any migration to the newer cache format. RSS is the median process peak. CPU is the sum across six processes per build for the original and 42 per build for each other control. At 48 accounts, CPU cost rose 11.72% against 4c8e2c8 and fell 3.17% against 0579243. These are whole-process costs, including assertions and startup. They exclude setup, seeding and separate validation. The total includes both interrupted trials.

| Group | Processes | Stores | Account instances | Wall seconds | CPU seconds |
|---|---:|---:|---:|---:|---:|
| Initial | 120 | 1,440 | 34,560 | 39.37 | 28.91 |
| Repeated | 288 | 3,456 | 82,944 | 32.91 | 23.66 |
| Full-history repeat | 24 | 288 | 6,912 | 6.22 | 5.47 |
| Interrupted | 48 | 576 | 13,824 | 144.71 | 70.78 |
| Total | 480 | 5,760 | 138,240 | 223.21 | 128.82 |

## Interrupted original comparisons

A strict history timestamp check stopped [the first original 144-sample trial](interrupted/run.log) after all processes had completed. Rereading found 287 stores passing and one failure on 3dea6f5, pair 3, 48 accounts, store 4. All 48 snapshots were stamped 18:01:01 UTC. Their newest history points were stamped 18:01:02 UTC. At that revision UsageMonitorEngine.swift lines 127–136 use a new time after collecting readings. At 1f4a040, line 623 uses the snapshot's capture time directly. The fixture crossed a second boundary. The same check failed on [a second attempt](original/144/analysis.log) in two original-build stores. Once again the history points were one second later, affecting 12 and 48 rows respectively. Every R11 store in both comparisons matched.

The [interruption record](interrupted/analysis.log) retains the failed condition. It includes 48-account refresh 1,576.781 → 33.798 ms and total process wall time 83.43 → 5.68 seconds. The baseline used 30.97 seconds of CPU across those six processes. The second attempt recorded 648.090 → 16.893 ms at the same workload. Both attempts remain excluded from the verified comparison table. [The continuation](resume.py) kept the failure, rechecked all hashes and resumed the other workloads without changing the timed code or validation criteria.

## Workload and verification

All timed inputs were freshly generated after 18:00 UTC on 27 December 2026. The [driver](board.py) uses the [R10 identity tags](../r10/identity.py), [R9 source markers](../r9/tagged.py) and [alternating process runner](../r9/run.py). It verifies the [retained binaries](identity.log) against prior logs. The four [input files](inputs.log) for each shape were identical across all processes at that shape. A unique synthetic source, matching account and 30% cached reading were preseeded per profile. Every store had 24 or 144 points in completed 20-minute buckets with explicit expiry checks. The original has discovery disabled and uses a legacy array cache. Preseeding bypasses discovery. Newer builds convert the same array to format 2 when opened. The offline probe reported 42% and the harness checked the state again after reopening.

[Independent disk checks](audit.log) cover all 18 fully validated trials with 5,184 stores and 124,416 account instances. Including the two interrupted trials, 5,757 of 5,760 stores passed. The three failures were confined to 3dea6f5. All 2,880 candidate stores passed. Both 0579243 and 1f4a040 preserve source and account tags. Earlier controls discard them. Snapshot and history fractions matched across all 69,120 candidate instances. [Tied observations](observation.log) used copies of retained Round 10 and 11 stores. The final build checked synthetic conflicting readings 125 ms older, tied or 125 ms newer than the saved observation. The older and tied values preserved 42%, while the newer value changed quota and trend together to 91%. The two depths and two source builds yielded 12 scenarios and 576 account instances outside the timings. Two reopens and independent disk reads verified markers, timestamps and unchanged sibling histories.

This warm debug workload does not establish release latency, energy, cold launch, rendering, live transport or performance on older hardware. The host remained shared throughout.

## Reproduction

Run `python3 -B report.py` in this directory to recompute comparisons. Verify the evidence with `shasum -a 256 -c SHA256SUMS`. The interrupted baseline analysis is separate from the completed trials.

From the workspace root with the matching local binaries, source revision and debug archive, run `python3 -B projects/shadowtracker/Shadowfetch-Review/Evidence/Performance/r11/board.py 1f4a040` early in a fresh 20-minute bucket. Its first line identifies the scratch root. For the separate full-history Round 7 repeat, invoke `resume.py` with that root and `--recheck`. Use the same root with `observation.py` and `report.py`. The no-flag continuation mode is specific to a first original timestamp failure. For each failed group pass the original scratch path and either `interrupted` or `original/144` to `interruption.py`. The report excludes these two groups. The read-only `audit.py` compares the original scratch results with the hashes saved here.
