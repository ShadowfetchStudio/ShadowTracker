# 07 · Performance review

Marcus Chen · Phase 2 · ShadowTracker v1.3.0 build 4 · Original `3dea6f5`

## Executive summary

**Initial score 33/100. Blocked. VERIFICATION INCOMPLETE.** One successful 12-account refresh attempts 12 full history saves on the main actor. Overlapping triggers can poll the same account twice. Both violate explicit release gates. The supplied 3.628 ms median covers a small local simulation. It cannot substantiate “instant” refresh, unlimited scaling or any optimization claim.

## Fixed scoring for both rounds

Each row has four five-point checks in order. Five means demonstrated, three means partial evidence, one means only a reported baseline and zero means failed or pending. Pending measurements remain open independently of the score.

| Criterion | Evidence and scoring anchors | Initial |
|---|---|---:|
| Launch and interactive rendering | Empty start avoids discovery 0, cached headline path 3, trends built only on expansion 5, measured launch and interaction latency pending 0 | 8/20 |
| Scheduling and network | Timer and stale guard 3, one request per account 0, bounded aggregate work 0, shared HTTP request/resource timeouts of 15/20 s 5 | 8/20 |
| Disk, memory and scale | 144-point cap on recording 5, one history save per batch 0, cache ownership and eviction 0, measured peak memory at scale pending 0 | 5/20 |
| CPU, energy and cleanup | Sleeping timer with cancellation 5, no empty polling 0, sign-in and child cleanup 3, idle CPU and energy pending 0 | 8/20 |
| Measurement and endurance | Reproducible fixture with retained output 3, comparable timed runs 1, endurance pending 0, supported-device matrix pending 0 | 4/20 |

Full timing credit requires equivalent work, raw samples and a passing comparison.

## Evidence and coverage

I verified all 36 exported source, test, manifest and README files against Git. I traced launch, status updates, account actions, all five providers, authorization, persistence and rendering. I inspected all eight light/dark baseline PNGs. The 12-account view shows collapsed cards. Static images cannot establish frame pacing. Supplied `baseline.log` records 13 passing tests in an isolated build. `original-build.log` measures compiler resource use. I ran no app, provider, build, XCTest or timing trial.

**Benchmark audit.** Scratch `check.sh:4–5` links debug code. `Review.swift:5–35,41–64` times 11 sequential forced batches with `Date`, one engine, 12 concurrent mock Codex profiles and two constant windows each. The sixth sorted sample is the median. Setup and subsequent rendering fall outside timing. Discovery was stubbed per the overview. I independently checked the saved fixture. All 12 profile IDs match the cache and history, with two windows and **one sample each**. Near-identical samples replace one another. The final snapshot count cannot prove 132 fetches, peak concurrency or flush count. Neither supplied build log contains the raw timings.

## Confirmed defects

These are original source paths and simulated reproductions. Counts below describe code operations, not measured physical I/O or elapsed time. E denotes `UsageMonitorEngine.swift` and H denotes `UsageHistoryStore.swift`.

- **P1 PERF-01 · Startup discovers and polls unselected accounts.** Start with empty profiles and a discoverable fixture. Before the status item exists, the main actor scans the home directory four times, can query credentials, saves discoveries and starts polling them. Require zero discovery and traffic until selection. Defer an opt-in scan to a worker and persist only confirmed choices. `ShadowTrackerApp.swift:18–23`, E:6,43–55,65–68,109–118, `AccountDiscovery.swift:12,26,38,59,69,83,96,126–154`.
- **P1 PERF-02 · Duplicate work and stale completion.** Hold a probe, then wake, force refresh or refresh its card. Force bypasses the busy flag. Sign-in also adds or updates and then verifies, invoking two fetch paths. Disabling triggers another fetch. Deleting during a fetch permits a late cache write. Share one task per account and revision, cancel on pause/delete/stop and validate membership before applying results. E:70–73,96–129,144–177,196–209,242–256, `StatusBarController.swift:82–91,208–210`, `AccountSignInView.swift:333–341`. Even one Grok probe starts billing and resets concurrently. Serialize these under the literal one-request gate and count transport requests separately from probes (`GrokProbe.swift:23–26,123–152`).
- **P1 PERF-03 · Repeated history serialization.** Give each of 12 accounts a usable result. Each mutation encodes the entire map and attempts an atomic save, followed by one separate snapshot save per batch. At 144 points each, this processes 20,736 sample entries versus 1,728 for one pass. Accumulate changes, publish once and perform one ordered history save off the main actor. E:6,127–141, H:68–105.
- **P2 PERF-04 · Empty polling writes to disk.** Leave all accounts disabled for two intervals. The timer repeatedly publishes refresh state and rewrites the unchanged snapshot cache. Suspend polling until work exists and skip unchanged saves. E:82–110,141, H:42–49.
- **P2 PERF-05 · Cancelled drafts accumulate.** Repeatedly verify a new draft, then cancel. Each UUID leaves a persisted snapshot and successful samples. Reload restores orphan entries. The per-series cap does not bound their number. Keep draft results transient and reconcile caches against valid saved profiles after successful load. `AddEditAccountSheet.swift:52,217–232,258–263`, E:54–55,196–210, H:32–39,52–65.
- **P2 PERF-06 · CLI output can block completion.** A fixture writing beyond pipe capacity stalls because the parent waits for exit before draining either stream. The 12-second timeout requests termination without confirming exit. Drain both streams concurrently with byte limits, propagate cancellation and confirm cleanup within a deadline. `MuseProbe.swift:42–53`, `ProviderProbe.swift:109–150`.

## Potential concerns and P4 options

A slow probe delays every result. Per-account publication also queues repeated summary scans and image creation (E:112–129,308–332, `StatusBarController.swift:69–79,96–119`). Grouped cards share an eager stack inside the lazy list (`PopoverDashboardView.swift:85–98,240–264`). Offline Codex recursively walks session metadata (`CodexProbe.swift:231–250`). Actual stalls, memory pressure and battery cost remain unmeasured.

**P4** Profile first. Consider deduplicating identical gauge updates, flattening provider sections and indexing recent session metadata only if traces justify them.

## Required retest and open evidence

1. Repeat the unchanged isolated workload on both revisions with identical build, machine, storage and initial state. Retain all samples. Require median ≤1.10× baseline (about 3.991 ms using the rounded reference), 132 completed fetches, peak one request per account and ≤1 history flush per batch. Include persistence completion. Separately use a monotonic clock and report cold and warm distributions.
2. Use delayed, failed and rate-limited fixtures at 0/1/12/50/100 accounts with full histories. Race wake, timer, sign-in, refresh, edit, pause, delete and stop. Count requests, writes, bytes and late results. Exercise noisy and non-exiting children, abandoned callbacks and repeated draft cancellation.
3. On the release bundle measure cold launch to usable menu, first fresh card, scroll and expansion hitches, idle and active CPU, wakeups, energy and peak footprint. Run a 48-hour sleep/wake and offline recovery soak tracking memory, descriptors, children and disk growth. Repeat on macOS 14 and current macOS, including older supported hardware. Only Apple silicon on macOS 27.3.1 is documented for the baseline.

**Recommendation** Hold release pending corrections, independent retest and the board’s remaining gates.

## Round one challenge

**Principal Engineer · PE07 and retest 1.** A test counting only active probes could pass while the account exceeds the HTTP request limit. At `3dea6f5`, a single `fetchUsage` call can start billing and reset requests concurrently (`GrokProbe.swift:23–26,123–132,142–151`). The existing Grok test covers parsing only (`ProviderParsingTests.swift:83–100`). Keep PE07 open until a fake transport delays the first response and records both endpoints completing with peak concurrency of one per account, including during a forced refresh. This is a proposed test based on source inspection.

## Round 2 · Phases 6 and 7 · `4e7d451`

**64/100, up 31. Blocked · VERIFICATION INCOMPLETE.** Matched refresh passes both timing limits. Rapid resume can overlap probes and a timed-out CLI can continue running. This assessment excludes subsequent checkout changes.

| Same criterion and check order | Scores | Initial → Round 2 | Evidence and limits |
|---|---|---|---|
| Launch and interactive rendering | 5 + 5 + 5 + 0 | 8 → 15 | Empty start and restored headline passed (`debug.log:104,106`). Lazy cards defer trends (`PopoverDashboardView.swift:126–143`, `AccountCardView.swift:48`). No launch or frame trace. |
| Scheduling and network | 5 + 0 + 0 + 5 | 8 → 10 | Stale guard and timer work. No global cap or guaranteed single active probe across resume (E:125–132,163–204). HTTP timeouts retained (`ProviderProbe.swift:15–19`). |
| Disk, memory and scale | 5 + 5 + 3 + 3 | 5 → 16 | 144-point cap, one successful history write for 12 accounts, draft isolation and expiry (`debug.log:62,68,126,128`). Legacy orphans filtered in memory. Only harness peak RSS measured. |
| CPU, energy and cleanup | 5 + 5 + 3 + 0 | 8 → 13 | Empty/paused timer suppressed, cancellation and callback tests passed (E:117–123,163–174, `debug.log:45,68,83`). Child exit and idle energy remain unresolved. |
| Measurement and endurance | 5 + 5 + 0 + 0 | 4 → 10 | Matched raw trials and persistence verified. Simulated history cannot establish endurance or device coverage. |

### Independent verification

- **ST-21 · Partial.** Held quota results were rejected after pause, stop, deletion and replacement (E:199–233,393–427, `debug.log:83,100,122`). The replacement retained its newer disk reading. Renewal checks cancellation and compares the previous session under a lock before update (`OAuthManager.swift:368–386`, `KeychainHelper.swift:79–92`). Still need delayed renewal with fake storage across all four transitions, counting writes and reopening after each.
- **ST-22 · Partial.** Nonblocking drains cap each pipe at 1 MiB (`ProviderProbe.swift:146–181`). Both 180,000-byte streams, timeout and cancellation passed (`ProviderSafetyTests.swift:215–231`, `debug.log:198`). I also confirmed rejection at 1,048,577 bytes. In a combined simulation an exiting shell left a one-second writer open. The fast sibling appeared alone at 13 ms, both readings persisted by 379 ms and both refreshed again by 30.38 s. Cleanup still fails below.

### Newly confirmed cases in isolated simulations

- **P1 · PERF-07, ST-20/21.** Hold an 11% probe that ignores cancellation. Pause, force a refresh, then resume before releasing it. No additional call occurred while paused. Resume raised the same UUID’s active probe count to **two**. The second returned 77% and the busy indicator cleared while the first remained active. Only 77% survived reopening. E:231–233 removes the task before exit and E:402–413 starts another. Queue resume behind confirmed completion. The earlier Grok objection is resolved for ordinary competing triggers (`ProviderSafetyGrokTests.swift:31–49`, `debug.log:178`). Repeat rapid resume at HTTP level.
- **P2 · PERF-08, residual ST-22.** A synthetic shell ignored TERM, slept 650 ms and wrote a marker. With a 200 ms deadline, the runner returned nil at 226 ms. The marker was absent then and present at 1.08 s. The deferred termination request never waits for exit (`ProviderProbe.swift:155–157`). Confirm exit with bounded escalation and test descendants, cancellation and descriptor counts.

### Measurements and coverage

I verified identical core sources from `387a063` to `4e7d451`, both archive hashes, all 288 persisted fixture sets and the medians in `Evidence/Performance/stages.csv:2–289` and `process.csv:2–25`. Six alternating pairs per load used warm debug stores with 24 samples per account and verified the 25th on reload (`Bench.swift:23–47,85–101`).

| Accounts | Median refresh ms, original → candidate | 110% ceiling ms | Construction / reopen change | Median peak RSS change | Total CPU seconds |
|---|---|---:|---|---:|---|
| 12 | 7.913 → 1.200 | 8.704 | +13.8% / +11.3% | +0.875 MiB | 0.67 → 0.19 |
| 48 | 83.058 → 2.928 | 91.364 | +11.6% / +9.5% | +0.797 MiB | 3.50 → 0.30 |

The separate original 11-batch fixture yielded 0.822 ms against the reported 3.628 ms baseline (`render.log:1`). Its original raw samples remain unavailable. The 10% gate applies to refresh. Construction, reopening and memory regressed in these runs. Persistence still runs synchronously on the main actor (E:287–297, H:155–170). Measure UI stalls at full history depth.

**Coverage and confidence.** I reran 11 selected offline XCTest cases with `--skip-build` (11 passed) and streamed frozen Swift sources into isolated fixtures for the additional simulations. The interpreter could not link the static archive directly. Supplied gate logs show the same 86 passes in debug, release, ASan and TSan (lines 226, 230, 236 and 236). The earlier cache failures cleared (`round2.log:96–98`, `retest.log:95`). I inspected all 22 candidate renders. Offscreen AX passed 40 checks and simulated signing denial exited 9 (`ax.log:209`, `package.log:24–28,45`). Correction to PERF-01 accepted. Original discovery preceded status-item creation and polling followed it (`ShadowTrackerApp.swift:18–23`). Confidence is high for the measured fixtures. Hold release for both partial findings, cold launch, interactive latency, idle CPU and energy, release memory, a 48-hour soak and older supported hardware. No live app or provider testing.

## Round 3

**74/100, up from 64 at `4e7d451`. Blocked · VERIFICATION INCOMPLETE.** I reviewed frozen `544ba1d`. Refresh passes. A queued reconnect can still contact a provider after pause or removal.

| Criterion | Same checks /20 | Basis |
|---|---|---|
| Launch and interactive rendering | 5 + 5 + 5 + 3 = 18 | Inert start, cached headline, expansion-only trends. Supplied package reached OS launch completion in 225.0, 50.0 and 47.6 ms paused, 49.2 ms empty (`verdict/launch.log`, `first-use.log`). No controlled cold start or input-to-frame measurement. |
| Scheduling and network | 5 + 5 + 0 + 5 = 15 | Timer, freshness and HTTP timeouts retained. Rapid resume and my mock Grok reconnect peaked at one per account. No aggregate cap. |
| Disk, memory and scale | 5 + 5 + 3 + 3 = 16 | 144-point cap, one history save for 12 accounts, zero paused. Legacy orphans filtered in memory. Main-actor writes remain (E:101–121,319–331). Only harness RSS measured. |
| CPU, energy and cleanup | 5 + 5 + 5 + 0 = 15 | Sleeping timer, empty suppression, callback cancellation and direct-child cleanup pass. Idle CPU and energy unknown. |
| Measurement and endurance | 5 + 5 + 0 + 0 = 10 | Matched data verified. Still require a 48-hour soak and older hardware including macOS 14. |

| ID | Decision | Independent evidence |
|---|---|---|
| ST-21 | Partial | Held quota tests passed. My delayed renewal simulation produced zero writes after pause, replacement, deletion and stop. Reopening retained only the replacement’s 81%. PERF-07 overlap is fixed (E:229–250,770–787). PERF-09 below still violates the no-dispatch requirement. |
| ST-22 | Verified | PERF-08 cleared. My TERM-ignoring shell wrote 180,000 bytes per stream with a 200 ms deadline. Fast sibling published at 3 ms, batch finished at 396 ms, no marker 850 ms later. Reap, cancellation, overflow, descriptor and inherited-writer tests passed (`verdict/debug.log:66–74,260`). Independent descendants can outlive the direct child. |

**P1 · PERF-09.** Hold a poll, queue a manual-token reconnect, pause or delete, then release the poll. In all four offline trials (two per action), Grok sent billing and resets to the mock transport after invalidation. Save failed with zero credential writes. `AccountConnection.swift:45–54,92–97` checks the original before queuing and after verification. E:345–348 checks only preview and task cancellation on acquisition. Revalidate the original account immediately after acquisition and assert zero requests for invalidated drafts.

**Matched warm debug medians in ms** from `Evidence/Performance/final` against isolated `3dea6f5`. I verified both archives, harness and CSV checksums, six alternating pairs per workload and 576 reopened stores (13,824 account instances).

| Accounts × depth | Original → candidate | 110% ceiling | Peak RSS change, MiB |
|---|---:|---:|---:|
| 12 × 24 | 10.629 → 2.080 | 11.692 | +0.99 |
| 48 × 24 | 108.218 → 4.020 | 119.040 | +0.73 |
| 12 × 144 | 50.619 → 5.582 | 55.681 | +1.04 |
| 48 × 144 | 631.638 → 14.687 | 694.802 | −0.41 |

Process CPU totals fell 63–93%. Construction and reopening each regressed across all loads (+0.210–1.761 ms). The separate 11-batch median was 1.212 ms against a reported 3.628 ms (`render.log:1`). Release memory, live transport and UI responsiveness remain unmeasured.

I reran 25 offline tests, all passing, and inspected 26 renders. Supplied logs show the same 134 XCTest passes in debug, release and both sanitizers, AX 40, Controls 50 with two false AXPress returns, Windows 40 with a rejected negative control, and package, denial and relative-path checks. Offscreen controls and window doubles leave live interaction open. I launched no app.

## Round 4

**74/100 · Blocked · VERIFICATION INCOMPLETE.** I compared `544ba1d` with `2ced119`. Production sources match `0216307`. Both assigned cases pass. A separate draft failure still changes saved account state.

| ID | Decision | Evidence |
|---|---|---|
| ST-21 | Verified | My intercepted Grok replay reproduced PERF-09 on `544ba1d`. On `2ced119`, eight invalidations produced zero draft requests or credential writes across pause, deletion, rapid resume, same-ID re-add, replacement and stop. The valid control reached billing and resets once and saved. E:359–370,465–482 checks the generation across the queue. Delayed quota and renewal tests passed. |
| ST-22 | Verified | The missing descendant marker at `qualify/descendant-failure.log:66` remains unexplained. The revised fixture releases the writer only after parent exit, retaining the 400 ms deadline, status 7 and stdout assertions. Three supplied repeats and my rerun passed (60 ms locally). Overflow, cancellation, timeout, reaping and descriptor checks passed. Independent descendants survive by design. |

**New P1 · PERF-10 · ST-04/33.** Seed a healthy 18% reading. Hold a manual reconnect, queue Refresh All, then return a simulated Grok 429 with a 120-second wait. Twice, reopening showed “Last known” with no current quota and a persisted retry deadline. Both controls that refreshed after rejection retained identical cache bytes and current 18%. Neither ordering polled the saved account again or wrote credentials. E:325,335–351,393–408,447–456 records a draft wait as a completed saved check. After queue acquisition, honor the wait and finish bookkeeping without recording a reading. Add both orderings to `ProviderRetryTests.swift:134–155`.

### Matched refresh medians in milliseconds

I checked the archive and executable hashes, alternating orders, raw timings and all 1,152 stores (27,648 account instances) under the `Evidence/Performance/close` protocol. Each column compares within its own warm debug run. All medians pass the 10% refresh limit.

| Accounts × depth | Original → candidate | Round 3 → candidate | Round 3 ceiling |
|---|---:|---:|---:|
| 12 × 24 | 12.663 → 2.250 | 2.110 → 2.096 | 2.321 |
| 48 × 24 | 132.950 → 5.710 | 5.466 → 5.391 | 6.013 |
| 12 × 144 | 49.239 → 5.020 | 11.891 → 11.845 | 13.080 |
| 48 × 144 | 716.104 → 18.093 | 16.591 → 16.909 | 18.250 |

At 48 × 144, construction (+15.1%) and reopening (+8.7%) slowed in all six Round 3 pairs. Median peak RSS rose 1.11 MiB and aggregate CPU rose from 1.88 to 2.09 s.

**Unchanged score, 18 + 15 + 16 + 15 + 10 = 74/100.** Launch and rendering 18/20 (four OS readiness samples, no cold or interactive trace), scheduling and network 15/20 (serialized, no aggregate cap), disk and memory 16/20 (one batch flush, partial cache ownership, harness RSS), CPU and cleanup 15/20 (idle energy pending), measurement and endurance 10/20 (no real 48-hour soak or older-device matrix). PERF-09 closed within existing serialization credit.

I reran 33 offline tests successfully. Supplied `close` logs agree on 155 passes per configuration after the provider-bound fixture correction and pipe retest. Six renders and offscreen checks cannot establish frame pacing. Release memory, live providers, assisted desktop use and macOS 14 remain unverified.

## Round 5

**74/100 · Blocked · VERIFICATION INCOMPLETE.** I compared `2ced119` with `9332820`. All three original cases pass. No new release blocker reproduced.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-58 | Verified | I intercepted Grok replies with Refresh All queued before rejection or triggered afterward. All six trials (429 with 120 s and 1 s waits, 503 with 1 s) preserved current 18%, check time and identical profile, cache and history bytes. The engine returned idle with no early saved poll or credential write. In all four short trials, one poll after expiry persisted 42%. E:329–359,788–798 keeps the wait in memory and skips recording the queued result. |
| ST-21 | Verified | Rechecked generation guards (E:485–502). Pause, removal, rapid resume, replacement, stop, delayed renewal and reconnect tests passed. Prior invalidation controls still apply. |
| ST-22 | Verified | Both pipes, oversized output, timeout, cancellation, descriptor reuse and direct-child reaping passed. The inherited-writer test returned in 86 ms locally. Independent descendants remain outside cleanup. |

**Warm debug refresh medians in ms.** I verified hashes, recomputed both comparisons and checked 1,152 stores (27,648 account instances) in `Evidence/Performance/finish`. All eight comparisons meet the 10% limit.

| Accounts × samples | Original → candidate | Round 4 → candidate |
|---|---:|---:|
| 12 × 24 | 14.222 → 2.032 | 1.799 → 1.682 |
| 48 × 24 | 244.967 → 6.712 | 4.306 → 4.422 |
| 12 × 144 | 38.676 → 4.270 | 4.428 → 4.335 |
| 48 × 144 | 574.721 → 14.366 | 14.565 → 14.403 |

At 48 × 144, construction and reopening cost 3.416 and 3.874 ms more than the original. Median peak RSS rose 1.70 MiB. Against Round 4, RSS rose 0.27 MiB and six-process CPU fell from 2.03 to 1.96 s.

**Retain the outlier.** `finish/render.log:1` missed the 3.991 ms ceiling at 4.414 ms. The two-window repeat measured 4.108 → 0.798 ms (`Performance/repeat.log`). My separate headless run without AppKit or empty startup measured 4.606 → 1.082 ms, six alternating pairs of 11 batches. Cause unresolved.

**Unchanged anchors, 18 + 15 + 16 + 15 + 10 = 74/100.** Launch and rendering 18/20 (OS readiness 38.5–141.1 ms, cold and interactive latency pending), scheduling and network 15/20 (no aggregate cap), disk and memory 16/20 (draft fixed, legacy orphan eviction and release RSS incomplete), CPU and cleanup 15/20 (idle energy pending), measurement and endurance 10/20 (48-hour soak and older hardware pending).

I reran 36 offline tests successfully. Supplied logs agree on 172 passes per configuration. Hosted retry 37/37, discovery 15/15 and packaging contention 16/16 leave live providers, assistive interaction and macOS 14 unverified.

## Round 6

**74/100 · Blocked · VERIFICATION INCOMPLETE.** Reviewed `9332820` → `efd775d`. The saved quota and retry action survived overlapping waits. One refresh comparison exceeded budget and I measured extra change notifications.

| ID | Decision | Independent offline evidence |
|---|---|---|
| ST-58 | Verified | In both Refresh All orderings, an intercepted Grok 429 with a 120 s delay preserved 18%, check time and byte-identical profile, snapshot and history files. No early saved poll, credential write or stuck busy indicator. Reopening showed no draft deadline (E:382–417). |
| ST-60 | Verified | For the second-wait case, my 429 and 503 controls on `9332820` lost A’s expired card when B began waiting. Four short-delay cases on `efd775d` preserved A’s retry state or existing quota in both privacy modes. B stayed blocked, C refreshed and one allowed A poll persisted 42% (E:525–566,853–861). Scope covers engine state and supplied offscreen controls. |

**P3 · PERF-11.** On two healthy batches per size with no drafts, Combine `objectWillChange` counts increased from 38 to 50 at 12 accounts and 146 to 194 at 48. I counted exactly one empty draft-map publication per reading. E:54,480 assigns nil even for absent keys. Guard that assignment and repeat with a real wait to verify cleanup. Frame and timing impact remain unknown.

**Matched warm debug refresh.** I verified 36 checksums and reread 2,304 stores under the `Evidence/Performance/r6` protocol. All four original comparisons passed. Against Round 5, 12 and 48 accounts rose 0.9% and 4.1% at depth 24. At depth 144, 48 rose 2.9%. **12 missed the 10% limit** at 3.464 → 3.972 ms (+14.68%). Three repeats rose 3.56%, 1.92% and 0.74%. Pooling all 384 cycles per build gave +3.83%. The 48 × 144 original repeat showed refresh 602.088 → 15.638 ms and CPU 24.76 → 2.01 s across six processes. Construction and reopening each added about 4 ms and peak RSS rose 2.46 MiB.

**Unchanged anchors, 18 + 15 + 16 + 15 + 10 = 74/100.** Launch and rendering 18/20 (supplied OS readiness 50–144 ms), scheduling and network 15/20 (no aggregate cap), disk and memory 16/20 (legacy eviction and release RSS incomplete), CPU and cleanup 15/20 (idle energy pending), measurement and endurance 10/20 (original comparison passes, soak and older hardware pending). Prior ST-21/22 results carry and focused tests passed.

My separate scratch build passed 62 tests. Supplied logs agree on 182 per configuration, Retry 41, Controls 56 with two false privacy AXPress returns and Windows 81 with three negative controls. Cold launch, interactive latency, live services and assistive use remain unverified.

## Round 7

**74/100 · Δ 0 · Blocked · VERIFICATION INCOMPLETE.** Reviewed `efd775d` → `4c8e2c8`. ST-21/22 and ST-58/60 retain their prior offline verdicts. Independent descendants remain outside direct-child cleanup.

| ID | Decision | Independent offline evidence |
|---|---|---|
| ST-71 | Verified | I instrumented Combine on both cores. In each of two healthy batches per size, `objectWillChange` fell from 50 to 38 at 12 accounts and 194 to 146 at 48. Empty wait-map emissions dropped from 12 and 48 to zero. Cache and history retained every 42% reading with one history save per batch (UsageMonitorEngine.swift:524). |

I queued a poll behind a simulated rate-limited edit in four cases per revision. No early saved probe or disk change occurred. An eligible poll cleared A once and saved 42%. When B started waiting, A’s expired retry remained actionable without a reading. With 18% saved, pruning removed A’s expired wait first. B stayed blocked. Neither refreshing C nor repeating A republished the map. Creating a wait can still publish an unchanged filter result (lines 623–628).

**Warm debug benchmarks.** I verified 21 checksums, build identities and 1,152 stores (27,648 synthetic accounts) in `Evidence/Performance/r7` and its scratch fixtures. Against Round 6, median refresh changed +0.3% and −2.0% at depth 24, +2.0% and −4.0% at depth 144 (12 then 48 accounts). All passed the 10% limit. At 48 × 144, reopening rose 6.7%, peak RSS rose 0.23 MiB and six-process CPU rose 1.69 → 1.76 s. Against the original, refresh improved but construction and reopening slowed in every pair. These runs isolate neither PERF-11’s timing effect nor recovery costs.

**Unchanged scores.** Launch and rendering 18/20, scheduling and network 15/20, disk and memory 16/20, CPU and cleanup 15/20, measurement and endurance 10/20. Supplied logs show 188 passes per configuration and 35–117 ms OS readiness. Aggregate concurrency remains uncapped. Cold launch, interaction and frame timing, release memory, live services, idle CPU, energy, soak and older hardware remain unverified.

## Round 8

**72/100 · Δ −2 · Blocked · VERIFICATION INCOMPLETE.** Reviewed `4c8e2c8` → `306b2da`. ST-21/22 and ST-58/60 retain Round 7’s offline scope, including the direct-child cleanup limit.

| ID | Decision | Independent offline evidence |
|---|---|---|
| ST-71 | Verified | The linked debug core and an instrumented source build reproduced 38 and 146 Combine changes per healthy batch at 12 and 48 accounts, twice each. Zero empty wait-map emissions, one history save and every 42% reading restored. Four queued edit controls preserved the expired retry or saved 18%. A cleared once when present, B stayed blocked and C refreshed without republishing waits (UsageMonitorEngine.swift:564,664–669). |

**P2 · PERF-12 · Refresh regression.** I checked 53 hashes, 2,880 stores and 34,560 candidate source bindings in [the warm debug trials](Evidence/Performance/r8/README.md). All four original comparisons passed. Against Round 7, 48 × 24 initially improved 5.30%. Across seven trials, median refresh rose 4.455 → 4.983 ms **(+11.86%, slower in 34/42 pairs)**, exceeding 10%. Reopening rose 16.55%, CPU totaled 3.54 → 3.94 s and median peak RSS rose 0.30 MiB. My separate 12 alternating pairs with the same executables reproduced 3.209 → 3.570 ms (+11.24%, 96 cycles/build). Other pooled or initial refresh changes were +8.53% at 12 × 24 and +0.32%/+3.59% at 12/48 × 144. Profile source checks and serialization separately, preserve ownership checks and repeat all loads.

**Reconnect cost.** I timed synchronous main-actor `updateProfile` with one verified folder change in fresh unoptimized fixtures. Median time rose 2.738 → 4.488 ms at 12 × 24 and 25.102 → 52.591 ms at 48 × 144 (48/24 operations per build, slower in all six pairs each). Two history saves per reconnect persisted correct sibling data. Frame impact remains unknown.

Launch/rendering 18/20, scheduling/network 15/20, disk/memory 16/20, CPU/cleanup 15/20, measurement/endurance 8/20 (mixed timing results). Supplied logs show 198 passes per configuration. Cold launch, interactive latency, live services, idle CPU, energy, release memory, soak and older devices remain open.

## Round 9

**74/100 · Δ +2 · Blocked · VERIFICATION INCOMPLETE.** Reviewed `306b2da` → `7e5526a`. ST-21/22 and ST-58/60 carry within Round 8’s offline limits.

| ID | Decision | Independent offline evidence |
|---|---|---|
| ST-77 | Verified | The 48 × 24 warm refresh met the 10% pooled median limit. Against Round 7, ten trials gave 3.628 → 3.716 ms (+2.42%, slower in 38/60 pairs). Against Round 8, four gave 3.831 → 3.499 ms (−8.67%, 6/24). My separate 12 alternating pairs per control gave +1.79% and −6.64% respectively, 96 cycles per build. |
| ST-71 | Verified | Linked debug and instrumented builds reproduced 38/146 changes at 12/48 accounts and one history save per ordinary batch. No empty wait publications during healthy polls. A cleared once while B stayed blocked. Changing folders still published one empty map. |

I verified 72 checksums, all 5,184 [archived stores](Evidence/Performance/r9/README.md), retained samples and 62,208 candidate bindings. Identical tagged seeds let every engine start with visible quota. My untagged auto-detect control hid 18% until polling restored only 42%. Keep Round 8’s untagged miss separate.

All four original comparisons passed. Against Round 7, individual 24-sample trials missed at 12 (+10.83%) and 48 (+27.15%, +14.40%). My 48 × 144 trial missed (+13.87%). Three repeats yielded +3.16%, +1.40% and −0.11%. At 48 × 24 versus Round 7, pooled reopening rose 8.76%, CPU 4.59 → 4.97 s and median peak RSS 10.39 → 10.77 MiB.

In 12 instrumented 48 × 24 refreshes, median fingerprint lookup, map preparation, encoding and atomic write times were 0.013, 0.020, 1.904 and 0.837 ms. No concurrent merge ran. Eight linked 48 × 144 folder reconnects took 41.8 ms median on the main actor. Frame impact is unknown.

Launch/rendering 18/20, scheduling/network 15/20, disk/memory 16/20, CPU/cleanup 15/20, measurement/endurance 10/20 (timing credit restored). Frozen logs show 204 passes per configuration. Later working-tree test edits are outside scope. Cold launch, interactive latency, live services, idle CPU, energy, release memory, soak and older devices remain open.

## Round 10

**74/100 · Δ 0 · Blocked · VERIFICATION INCOMPLETE.** Reviewed `7e5526a` → frozen `0579243` only. Round 9’s ST-21/22 and ST-58/60 offline findings carry, including the direct-child cleanup limit.

| ID | Decision | Independent offline evidence |
|---|---|---|
| ST-77 | Verified | My linked debug rerun of the original 11-batch fixture gave 1.415 ms median versus 3.628 ms originally (3.991 ms ceiling). All four matched original comparisons passed. At 48 × 24, the archived seven-trial medians rose 8.28% versus Round 7 and 5.90% versus Round 9. My seven-trial repeat versus Round 7 rose 8.07% (4.535 → 4.901 ms, slower in 30/42 pairs). |
| ST-71 | Verified | Linked and instrumented builds produced 38/146 changes for 12/48 accounts, zero empty wait publications and one history save per healthy batch. First binding of unnamed accounts produced 40/148 once, then returned to baseline. A cleared once while B stayed blocked. |

I verified 77 checksums, 5,184 [archived stores](Evidence/Performance/r10/README.md) and 62,208 candidate source, identity and fractional timestamp pairs. My missing-cache check retained the proven series and hid the unproven one until polling.

**Variation matters.** Seven archived workload medians missed 10%. Against Round 7 my 12 × 144 miss (+16.39%) fell to +3.57% over three repeats. At 12 × 24, three repeats rose 13.58% together and a separate seven-trial run rose 7.14%. At 48 × 24, archived CPU rose 13.43%, peak RSS rose 0.59 MiB and reopening rose 19.16%. Eight successive folder reconnects starting at 48 × 144 took 61.5 ms median on the main actor. Frame impact remains unknown.

Launch/rendering 18/20, scheduling/network 15/20, disk/memory 16/20, CPU/cleanup 15/20, measurement/endurance 10/20. Frozen logs show 210 passes per configuration. Cold launch, interactive latency, live services, idle CPU, energy, release memory, endurance and older hardware remain open.

## Round 11

**74/100 → 74/100 · Δ 0 · Blocked · VERIFICATION INCOMPLETE.** Reviewed `0579243` → `1f4a040`. Round 10’s ST-21/22 and ST-58/60 offline findings carry, including the direct-child cleanup limit. The shared debug library had changed. I used the frozen benchmark executables and rebuilt all 25 verified core files in scratch for controls.

| ID | Decision | Independent offline evidence |
|---|---|---|
| ST-77 | Verified | The 48 × 24 warm refresh passed the 10% pooled limit. Versus Round 7, the archived increase was 8.75%. My seven-trial repeat gave 5.992 → 6.578 ms (+9.80%, slower in 37/42 pairs, three trials over budget). Versus Round 10, archived refresh fell 0.46% and my 12 pairs rose 3.78%. |
| ST-71 | Verified | Two healthy batches each at 12/48 accounts gave 38/146 Combine changes, zero empty wait emissions and one history save per batch. First binding gave 40/148 once. A cleared once while B stayed blocked. Tied Claude captures retained 42% through two reopens and a 125 ms newer capture saved 91%. |

My 11-batch median was 1.184 ms against the original 3.991 ms ceiling. I verified 86 checksums and reread 5,760 [archived stores](Evidence/Performance/r11/README.md). All 69,120 candidate bindings and fractional timestamps matched. **Exclude both original 144-sample comparisons.** Three `3dea6f5` stores had 108 history timestamps one second late. My replay reproduced 48 more. The original stamps the batch after collection. Round 11 uses capture time.

Against Round 7 at 48 × 24, archived CPU rose 11.72%, reopening 15.04% and peak RSS 0.78 MiB. Against Round 10 at 12 × 24, my first +10.27% eased to +3.45% across five repeats.

Launch/rendering 18/20, scheduling/network 15/20, disk/memory 16/20, CPU/cleanup 15/20, measurement/endurance 10/20. Frozen logs show 213 passes per configuration. Cold launch, interaction latency, live services, idle CPU, energy, release memory, endurance and older devices remain open.

## Round 12

**74/100 → 72/100 · Δ −2 · Blocked · VERIFICATION INCOMPLETE.** Reviewed `1f4a040` → `c5bc2be`. I matched the refreshed debug library to its preserved copy and used that copy after the shared build advanced. Round 11’s ST-21/22 and ST-58/60 offline findings carry, including the direct-child cleanup limit.

| ID | Decision | Independent offline evidence |
|---|---|---|
| ST-77 | Open | Warm refresh exceeded the 10% limit against Round 7. At 12/48 accounts × 24 samples, seven archived trials pooled to +13.84%/+13.18%. Every single-trial omission still missed. I reproduced +13.74%/+13.21% in 12 and 42 alternating pairs respectively. At 48 accounts, median refresh rose from 4.267 to 4.831 ms and 37/42 pairs were slower. Against Round 11, archived medians rose 1.97%/0.78% and mine rose 3.74%/4.88%. |
| ST-71 | Verified | Two ordinary batches each at 12/48 accounts produced 38/146 Combine changes and one history save per batch. Instrumentation showed zero empty wait publications. A cleared once while B stayed blocked. |

**P3 · PERF-13.** On first email binding for unnamed local profiles, Combine changes rose from 40/148 to 52/196. `UsageMonitorEngine.swift:594` clears absent history, republishing the unchanged map once per account. Guarding just that assignment in scratch restored 40/148. Fifteen interrupted replay cases, two successive cache outages and six legacy Cockpit cases passed through two reopens on frozen and guarded Round 12 builds. Frame impact is unknown.

I verified 87 hashes and 5,760 [archived stores](Evidence/Performance/r12/README.md). All 69,120 candidate bindings and fractional timestamps matched. Exclude the first original 24-sample trial for 48 timestamp mismatches. Its replacement passed. Against Round 7 at 48 × 24, CPU rose 4.20 → 4.85 s, reopening 16.71% and median peak RSS 0.60 MiB. At 12 × 144, the archived +10.16% fell to +3.38% in my repeat.

Launch/rendering 18/20, scheduling/network 15/20, disk/memory 16/20, CPU/cleanup 15/20, measurement/endurance 8/20 (reproduced budget miss). Frozen logs show 218 passes per configuration. Cold launch, interactive latency, live services, idle CPU, energy, release memory, endurance and older devices remain open.

## Round 13

**72/100 → 72/100 · Blocked · VERIFICATION INCOMPLETE.** Compared `c5bc2be` → frozen `0f08842`. ST-21/22 and ST-58/60 retain earlier offline limits.

| ID | Decision | Independent offline evidence |
|---|---|---|
| ST-77 | Open | At 48 × 24, [seven archived trials](Evidence/Performance/r13/README.md) rose 5.970 → 6.821 ms (+14.25%) against Round 7. Against Round 12, +5.90% with three misses. |
| ST-71 | Verified | Two batches at 12/48 accounts gave 38/146 changes, zero empty wait emissions and one history save each. A cleared once while B stayed blocked. |
| ST-79 | Verified | Expired fast 80% and weekly 32% kept 68% remaining through refresh, interruption and two restarts. Round 12 hid it. Expiry between checks correctly switched 20% → 68%. |
| ST-74 | Partial | Older conflicts stayed hidden after interruption. A tied conflict survived both reopens. |
| ST-80 | Verified | Interrupted Muse web and CLI fixtures retained the 84% trend and offered retry across two reopens. |
| ST-81 | Verified | Missing export named helper and folder. [Supplied offscreen checks](Evidence/r13/v2.log) confirm public/private wording in both appearances. |

**P1 · PERF-14.** After ST-79’s first read, invalidate the export or remove the cache. Replay the same second with expired fast 32% and weekly 11%. The debug library and instrumented build showed 89% remaining against 32% used. One second newer updated both. `UsageMonitorEngine.swift:410–416` accepts a numeric match across windows. Persist window identity and reject unsupported substitutions.

### V2 extension

1. **Budget.** My 42 alternating pairs reproduced +12.56% against Round 7 (37 slower), versus −2.90% against Round 12. Archived 48 × 144 missed both controls initially, then passed pooled.
2. **Repeatability.** Four of my seven groups missed 10%. Omitting any one archived group left +10.90% to +15.85%. I verified 87 hashes, 5,760 stores and 69,120 candidate bindings and fractional timestamps.
3. **PERF-13 remains open.** First email binding republished unchanged history per account (`UsageMonitorEngine.swift:605`). Scratch guards restored 40/148 changes from 52/196. Skipping redundant binding checks too still left +11.25%.
4. **Storage.** In three instrumented 48 × 24 runs of 18 balanced groups, saving added 0.205–0.460 ms, the largest paired median increase twice. A scratch encoder preserved markers and fractions. Refresh fell 7.264 → 6.947 ms but reopening rose 5.850 → 6.331 ms. No reliable overall gain.

Launch/rendering 18/20, scheduling/network 15/20, disk/memory 16/20 (partial cache credit), CPU/cleanup 15/20, measurement/endurance 8/20 (budget miss). The 5.779 s empty CLI marker failure remains unexplained despite 20 supplied and eight independent passes. Cold launch, interaction, live providers, idle CPU, energy, release memory, soak and older devices remain open.

## Round 14

**72/100 → 72/100 · Blocked · VERIFICATION INCOMPLETE.** Compared `0f08842` → frozen `86c73a2`. Earlier offline and direct-child limits carry.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-74 | Partial | PERF-14’s percentage conflict now stays hidden. All 36 overlap cases passed with two reopens. Reset-only ties still fail. |
| ST-69 | Partial | Disk window amounts matched. After interruption, matching amounts alone admitted a different active window. |
| ST-80 | Verified | Fifteen Muse fixtures retained 84.5% through two reopens. Only newer inactive states appeared. Older and tied states offered retry. |
| ST-71 | Verified | Two ordinary batches at 12/48 accounts gave 38/146 changes, zero empty wait publications and one history save each. A cleared once while B stayed blocked. |
| ST-82 | Verified | First email binding fell from 52/196 to 40/148 changes. No unchanged history publications. All readings survived two reopens. |
| ST-77 | Partial | Against Round 7, 48 × 24 passed and 12 × 24 missed. Against Round 13, archived medians changed −7.90% and +2.44% respectively. |

**P1 · PERF-15.** Read expired fast 80% and active weekly 32%. Poll an invalid export or remove the cache. Replay the same capture, changing only fast reset from 60 seconds past to one hour ahead. Round 13 rejected it. Round 14 showed 20% remaining against 32% used through two reopens. One second older was rejected, one newer updated both. `UsageMonitorEngine.swift:395–397,424–425` compares amounts only. Bind reset times to window IDs too.

### V2 extension

- **Budget and repeatability.** At 12/48 × 24 the [archived](Evidence/Performance/r14/README.md) increases were 10.35%/8.06%. My 42 pairs each gave 10.22%/8.42%. Omitting one archived group gave 9.26–12.22%/6.79–9.47%.
- **Notifications and storage.** ST-71/82 passed. I verified 91 hashes, 5,184 stores, 62,208 candidate bindings and fractional times, plus 576 encoder round trips. At 48 × 144 encoding fell 13.36% pooled and 22.50% independently. At 48 × 24 it rose 0.50% pooled and fell 4.29% independently. No general speedup established.

Launch/rendering 18/20, scheduling/network 15/20, disk/memory 16/20 (partial cache credit), CPU/cleanup 15/20, measurement/endurance 8/20 (budget miss). Cold launch, live latency, idle CPU, energy, release memory, soak and older devices remain open.

## Round 15

**72/100 → 72/100 · Blocked · VERIFICATION INCOMPLETE.** Frozen debug cores `86c73a2` → `8cf78de`, offline fixtures.

**P1 · PERF-15 persists on upgrade.** Reproduce Round 14’s reset-only conflict above by either interruption. Open those Round 14 files in Round 15. It persisted the disputed +3,600 s reset and showed **20% remaining against 32% used** through another interruption, the exact original export and two reopens. A newer 46% capture restored 54% remaining. `UsageMonitorEngine.swift:312–319,459–461,661–665` accepts matching amounts even when current usage exceeds the recorded peak. Require peak compatibility before adopting resets. Hide impossible pairs pending a newer capture.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-74 | Partial | Fresh reset-only conflicts stayed hidden, including four fractional cases. Unchanged data crossed expiry from 20% to 68% remaining. Upgrade failed above. |
| ST-69 | Partial | Eight consistent Round 13/14 upgrades passed interruption, changed reset, exact and newer controls through two reopens. Contradictory input gained trusted metadata. |
| ST-83 | Verified | Three Round 14 Muse conflicts lost “Starter” on disk and through two reopens. Retry and 84.5% history remained. |
| ST-80 | Verified | Of 15 reactivation fixtures, only newer inactive readings retained the tier. |
| ST-71 | Verified | Ordinary 12/48-account batches emitted 38/146 changes, zero empty waits and one history save each. A cleared while B stayed blocked. |
| ST-82 | Verified | First email binding emitted 40/148 changes without republishing unchanged history. |
| ST-77 | Partial | [Archived](Evidence/Performance/r15/README.md) 48 × 144 refresh against Round 14 rose 14.673 → 16.396 ms (+11.74%, 10/12 pairs slower). My six pairs gave +1.80%, another 24 gave +3.03%. |

### V2 extension

- **Budget and repeatability.** At 12/48 × 24 against Round 7, archived increases were 2.52%/7.54%, mine 5.82%/6.66% over 42 pairs each. Every single-group omission passed. Against Round 14 the archive gave +3.64%/+2.75%. Immediate refresh missed at 9.976 ms against 3.991 ms. Three repeats gave 1.093–1.230 ms, my seven 0.982–1.358 ms.
- **Notifications and storage.** ST-71/82 held. I verified 87 hashes, 5,472 archived stores, 65,664 candidate bindings and fractions, and 1,152 encoder round trips. At 48 × 144 versus Round 14, archived reopen rose 11.40%, CPU 4.69 → 5.24 s and median peak RSS 18.39 → 22.45 MiB. No general speedup established.

Before and after scores remain launch/rendering 18/20, scheduling/network 15/20, disk/memory 16/20 (upgrade defect), CPU/cleanup 15/20 and measurement/endurance 8/20 (budget miss). Direct-child limits and the CLI marker failure carry. Cold launch, interaction, live services, idle CPU, energy, release memory, soak and older devices remain open.
