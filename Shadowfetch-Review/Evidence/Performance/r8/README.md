# Matched engine measurements at 306b2da

**The 48-account refresh missed the 10% limit against 4c8e2c8 at 24 samples per account.** Seven matched trials gave median refresh of 4.455 → 4.983 ms (+11.86%). The first trial alone appeared faster. [Six additional trials](recheck/README.md) confirmed a slowdown in 34 of 42 process pairs across the seven trials. Reopening was also slower by 16.55%. This finding concerns warm debug performance on the shared Mac.

All 2,880 stores passed offline checks for 69,120 synthetic account instances. The independent source check covered all 34,560 instances on 306b2da. In total 240 measured processes used 84.02 seconds of wall time and 55.80 seconds of CPU. The initial 96 processes accounted for 68.11 seconds of wall time and 45.42 seconds of CPU.

## Original baseline

Median refresh fell by 83.8% to 97.3% against 3dea6f5. Refresh was faster in all 24 process pairs. At 48 accounts with 144 samples each, construction rose by 4.269 ms, reopening by 4.503 ms and median peak memory by 2.82 MiB. CPU across six processes fell from 23.44 to 2.03 seconds. Changes use unrounded values.

| Samples | Accounts | Core | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 24 | 12 | 3dea6f5 | 96 | 0.899 | 16.928 | 1.060 | 2.22 | 1.16 | 7.70 |
| 24 | 12 | 306b2da | 96 | 1.630 | 2.742 | 1.664 | 0.84 | 0.47 | 9.12 |
| 24 | 48 | 3dea6f5 | 48 | 2.790 | 164.376 | 2.848 | 9.24 | 5.06 | 8.97 |
| 24 | 48 | 306b2da | 48 | 3.811 | 5.971 | 4.279 | 1.05 | 0.62 | 10.67 |
| 144 | 12 | 3dea6f5 | 96 | 2.719 | 39.794 | 2.765 | 5.61 | 3.28 | 8.73 |
| 144 | 12 | 306b2da | 96 | 3.939 | 4.558 | 4.052 | 1.39 | 1.05 | 10.58 |
| 144 | 48 | 3dea6f5 | 48 | 11.262 | 651.926 | 11.064 | 35.22 | 23.44 | 13.52 |
| 144 | 48 | 306b2da | 48 | 15.531 | 17.351 | 15.567 | 2.69 | 2.03 | 16.34 |

[24-sample log](run.log) · [Stages](stages.csv) · [Process costs](process.csv) · [Source check](source-check.log)

[144-sample log](full/run.log) · [Stages](full/stages.csv) · [Process costs](full/process.csv) · [Source check](full/source-check.log)

## Direct comparison with Round 7

In the first trial at 24 samples per account, overall refresh medians fell but four of six process pairs were slower at both account counts. At 48 accounts, reopening took 11.9% longer and slowed in every pair. These inconsistencies prompted the [repeats](recheck/README.md). At 144 samples, refresh rose by 0.3% for 12 accounts and 3.6% for 48 accounts. Neither full-history result crossed the 10% refresh limit.

| Samples | Accounts | Core | Cycles | Construct ms | Refresh ms | Reopen ms | Wall s | CPU s | RSS MiB |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|
| 24 | 12 | 4c8e2c8 | 96 | 1.139 | 2.017 | 1.235 | 0.56 | 0.38 | 8.94 |
| 24 | 12 | 306b2da | 96 | 1.101 | 1.935 | 1.342 | 0.51 | 0.39 | 9.08 |
| 24 | 48 | 4c8e2c8 | 48 | 3.663 | 5.428 | 3.744 | 0.72 | 0.54 | 10.38 |
| 24 | 48 | 306b2da | 48 | 3.808 | 5.141 | 4.191 | 0.68 | 0.61 | 10.69 |
| 144 | 12 | 4c8e2c8 | 96 | 3.937 | 4.661 | 4.058 | 1.39 | 1.08 | 10.47 |
| 144 | 12 | 306b2da | 96 | 3.987 | 4.675 | 4.174 | 1.33 | 1.12 | 10.91 |
| 144 | 48 | 4c8e2c8 | 48 | 15.184 | 15.217 | 15.450 | 2.29 | 2.05 | 15.94 |
| 144 | 48 | 306b2da | 48 | 15.886 | 15.764 | 16.190 | 2.37 | 2.14 | 16.02 |

[24-sample log](paired/run.log) · [Stages](paired/stages.csv) · [Process costs](paired/process.csv) · [Source check](paired/source-check.log)

[144-sample log](paired/full/run.log) · [Stages](paired/full/stages.csv) · [Process costs](paired/full/process.csv) · [Source check](paired/full/source-check.log)

## Scope and verification

The [matched protocol](../README.md) alternated build order across six process pairs per workload on 27 December 2026. Synthetic stores were preseeded with [24](../Bench.swift) or [144](../final/full/Bench.swift) samples per account. One offline probe per account replaced the quota reading. Preseeding bypassed discovery, which was disabled in the isolated original baseline. The [identity record](identity.log) lists revisions and core trees. Each retained 4c8e2c8 executable matched its previous SHA-256. The two prior timing files for each matched the corresponding evidence byte for byte. The paired runs and repeats used the same 306b2da executables as the original comparison.

Stage times are medians across distinct stores. Wall and CPU totals cover six processes per row including startup, preflight and assertions. RSS is the median process peak. Seeding and independent checks ran outside the timed processes. The [disk check](../final/check.py) verified account IDs, history depth, refreshed quota, source label and alignment with process timing. The [source check](check_sources.py) independently encoded each synthetic custom-directory source from the profile, computed its digest, checked both persisted tags and compared the fixture email. These profiles deliberately share a source within each store. The checks confirm the expected tag for each store. They do not simulate switching sources.

The trial exercised ordinary refresh and reopening, with no reconnect transaction. At 306b2da, [record](../../../../Sources/ShadowTrackerCore/Engine/UsageMonitorEngine.swift#L542) computes a source digest, stores gain additional fields and reopening checks ownership. These changes were measured together. The data cannot assign the cost to one operation. Device launch, UI, live providers, energy use, cold disk, release builds and older hardware remain outside this measurement. Varying shared-host load limits cross-run timing comparisons.

From this directory run `python3 -B comparison.py` for [initial statistics](comparison.log), `python3 -B recheck/compare.py` for [repeats](recheck/comparison.log) and `shasum -a 256 -c SHA256SUMS` to verify the evidence.
