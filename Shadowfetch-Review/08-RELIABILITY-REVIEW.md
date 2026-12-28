# 08 · Reliability review

Nathan Brooks · SRE director · Phase 2 · Original 3dea6f5 · 27 December 2026

## Executive summary

**Blocked · 32/100 · VERIFICATION INCOMPLETE.** A failed profile decode can destroy the recoverable original. A duplicate cache record can prevent every launch. Verify can replace a working credential even when the user cancels. Fix these first. A successful build and ordinary profile round trip give little assurance about recovery.

## Initial score and retest criteria

Each row is worth 20 points. Full credit requires the stated behavior under the corresponding fault tests below.

| Criterion | Score | Evidence and gaps |
| --- | ---: | --- |
| Preserve accounts and credentials through edits, cancellation and failed writes | 7/20 | Atomic file replacement, per-store locks and ordinary round trips. No transaction across secrets and profiles. |
| Start safely, migrate, restore and roll back damaged or incompatible data | 4/20 | Valid cache and settings reload. Unsafe decode fallback, launch traps and no demonstrated rollback. |
| Report offline state, freshness and actionable recovery accurately | 6/20 | Error states and card age indicator exist. False verification, synthesized quota and indistinguishable failure causes. |
| Synchronize polling, pause, deletion and interruption | 7/20 | Main-actor updates, enabled filter and timer cancellation. Concurrent and obsolete requests still commit. |
| Bound work and isolate slow or failed dependencies | 8/20 | HTTP request/resource timeouts of 15/20 seconds, connectivity wait disabled and 144-sample cap on append. Callback, process and batch limits incomplete. |
| **Total** | **32/100** | **Release blocked independently of score.** |

## Evidence and coverage

I compared all 34 exported source and test files byte-for-byte with Git at 3dea6f5. All matched. I traced startup, dashboard and settings actions, account editors, scheduling, discovery, all five probes, OAuth, storage, quota models and the four XCTest files. Supplied `baseline.log` records 13 passes with isolated discovery. `original-build.log` records a successful release build. The tests cover successful storage, discovery, mock verification, callback, parsing and pace. I did not run the app or tests. **All reproductions below are static simulations** of original control flow. References use unique source filenames under `Sources/`.

## Confirmed defects

### P0 · Data loss or unusable app

- **REL-01 · Startup can replace recoverable profiles.** Restore a writable `accounts.json` containing one unknown provider alongside valid entries, with one discoverable local account. Decode failure becomes an empty list, discovery replaces the file and startup polls the replacement. Deleting the final profile also triggers rediscovery on restart. Distinguish missing, intentionally empty, incompatible and unreadable data. Preserve original bytes, provide recovery and require explicit selection before polling. `ProfileStore.swift:33–49`, `UsageMonitorEngine.swift:43–55,65–68`.
- **REL-02 · Persistent launch traps.** Duplicate a valid snapshot in the cache, or set a valid settings document’s interval to `1e20`. Duplicate UUIDs violate the unique-key initializer’s precondition. The unbounded interval overflows conversion to unsigned nanoseconds. Both inputs survive restart. Validate before use, retain corrupt originals, resolve duplicate IDs safely and fall back to a supported interval. `UsageHistoryStore.swift:32–39`, `UsageMonitorEngine.swift:54–56,82–89`, `AppSettings.swift:74–80`.
- **REL-03 · Cancel cannot restore a token.** Edit a manual account, enter a replacement, Verify, then Cancel. Draft construction writes to the existing UUID’s Keychain slot before verification. Verification also commits cache, history and potentially identity. Cancel only closes the editor. Keep draft credentials and results isolated until explicit save, check persistence and discard cancelled work. `AddEditAccountSheet.swift:52,217–235,258–263,288–294`, `UsageMonitorEngine.swift:196–218`, `StatusBarController.swift:272–275`.
- **REL-04 · Partial deletion loses credentials.** With profile storage full or read-only and secret deletion successful, remove an account and restart. The old profile returns without its secret. Reversing the fault leaves an orphaned secret. Errors are discarded and memory changes first. Commit profile removal durably before secret cleanup, journal pending cleanup and surface retryable failures. Also check session writes before activating a new credential. `UsageMonitorEngine.swift:242–257,294–296`, `AccountSignInView.swift:324–341`, `OAuthManager.swift:391–399`.

### P1 · Incorrect results or major interruption

- **REL-05 · Late work defeats pause and deletion.** Delay a poll, trigger wake or manual refresh, then disable, edit or remove the account. Forced refresh bypasses the busy flag, disabling schedules another fetch and old completions can overwrite newer data or repopulate deleted history. Stop cancels only the timer. Coalesce requests by account, invalidate previous revisions, cancel work and check membership, enabled state and revision before committing. `StatusBarController.swift:82–90`, `UsageMonitorEngine.swift:70–73,96–145,165–178,242–256`.
- **REL-06 · Offline data appears verified.** With Codex offline and two recent session files, the fallback invents 16% used. Local-only counts as usable for verification, history and the headline. A cached live snapshot older than 35 minutes also qualifies. A successful HTTP response containing only `{}` can verify with no quota. Separate activity, identity and fresh measured usage. Show only fresh validated quota in the headline and preserve dated last success separately from failures. `CodexProbe.swift:19–26,216–226,231–266`, `UsageSnapshot.swift:85–90,142–144`, `UsageMonitorEngine.swift:127–141,220–228,308–324`.
- **REL-07 · Restored account can silently switch identity.** Restore an Antigravity profile keyed to B with only A in the credentials array. A missing match falls back to the first entry and A’s quota is stored against B’s profile ID. Require an exact unique match or stop and request reconnection. `AntigravityProbe.swift:22–24,48–49,75–90`.
- **REL-08 · Browser sign-in can hang, lose a result or crash.** Abandon the browser and the waiter has no deadline. A callback before waiter registration drops its result. Repeated valued query names trap during dictionary creation. Retain one terminal result, enforce a deadline, reject ambiguous requests safely and release the listener once. `OAuthManager.swift:113–115,209`, `LoopbackCallbackServer.swift:105–139,171–195`.
- **REL-09 · One CLI can stall everyone.** A verbose process can fill a pipe before exit. A descendant retaining a writer can block the subsequent EOF read past the 12-second timeout. The task group withholds completed accounts until all return. Drain both streams concurrently with byte limits, enforce cancellation and deadlines through cleanup, and publish completed accounts independently. `ProviderProbe.swift:123–150`, `MuseProbe.swift:42–53`, `UsageMonitorEngine.swift:112–129`.

### P2 · Operational degradation

- **REL-10 · Main-thread write amplification.** Twelve usable profiles cause twelve full history rewrites plus the cache write. Each sample saves the entire dictionary synchronously. Accumulate changes, serialize one ordered history flush per batch off the main actor and report write failures. `UsageMonitorEngine.swift:6–7,127–141`, `UsageHistoryStore.swift:87–105`.
- **REL-11 · Misleading recovery advice.** With valid Claude file credentials, offline, 401, 429 and server errors collapse to the same sign-in advice. Muse launch failure appears as timeout and raw CLI errors can reach the cache. Preserve sanitized failure categories, offer Retry for transient failures, honor retry delays and reserve reconnect for authentication failures. `ClaudeProbe.swift:23–33,191–203`, `MuseProbe.swift:42–65`, `ProviderProbe.swift:128–143`, `UsageMonitorEngine.swift:129–141`.

## Potential concerns

Concurrent app instances may overwrite each other because locks belong to individual stores. Large session trees and buffered HTTP responses may increase latency or memory pressure. Neither impact was measured. No versioned migration or downgrade recovery was demonstrated.

## P4 option

Offer a local, redacted diagnostics summary with each account’s last attempt, last successful measurement, failure category and next retry time.

## Required retests and unverified areas

1. Use synthetic stores and a fake secret service. Exercise empty, truncated, unknown-version, duplicate and extreme-value fixtures. Deny each write, interrupt each commit step, restart twice, restore a verified pre-upgrade copy and reopen with the prior build. Compare original bytes, identities, pins, enabled flags and secret references. Require zero automatic discovery or traffic on empty or invalid input.
2. Hold and reorder mock responses across wake, preview, Verify, Cancel, pause, edit, delete and stop. Require one active request per account, no late writes and no draft residue. Test offline, timeout, 401, 429, 5xx, empty success, stale cache, missing identity and reconnection.
3. Test early, duplicate, fragmented, denied and absent callbacks, plus noisy, stalled and cancelled CLI fixtures. Verify bounded completion, no remaining children and prompt healthy-account updates. Repeat the supplied 11-run, 12-profile workload with one history flush and median at most 3.9908 ms against 3.628 ms.
4. Physical disk exhaustion, forced termination, real wake, memory pressure, cold launch, energy, older macOS, live provider and Keychain recovery, native bundle, signing, notarization and accessibility remain unverified here. Require independent retest and all board gates before release.

## Round one challenge

**Performance PERF-06 · P2 understates the impact.** In a static simulation at `3dea6f5`, the Muse CLI exits promptly but a descendant keeps stdout open. The 12-second deadline covers only process exit. The subsequent EOF read can wait indefinitely (`MuseProbe.swift:42–53`, `ProviderProbe.swift:135–150`). A timer-driven batch then withholds every healthy account’s result and cannot start its next cycle (`UsageMonitorEngine.swift:82–90,112–129`). Treat this as P1 under REL-09. Retest with a helper that exits while its child holds the pipe open and a second, fast mock account. Require bounded cleanup, prompt publication of the healthy result and a successful next scheduled refresh.

## Round 2 · 4e7d451 · Independent retest

**69/100, up from 32. Blocked · VERIFICATION INCOMPLETE.** A malformed history entry can still cost other accounts their valid samples. Reconnection violates the one-request limit.

| Same criterion | Initial → current /20 | Material change and residual risk |
| --- | ---: | --- |
| Account and credential integrity | 7 → 16 | Staged verification, denied writes, cancellation and restartable cleanup pass with doubles (`debug.log:11–23,75–89`). Abrupt exit between secret write and profile commit remains untested. |
| Startup, migration, restoration and rollback | 4 → 10 | Profile protection, cache migration, duplicate handling and timer bounds improve (`debug.log:62,70,98,104`). History recovery fails below. No downgrade drill. |
| Offline accuracy and recovery | 6 → 16 | Dated readings, Retry and Edit Connection are distinct in both `failure-*.png` renders. Expiry and HTTP classification pass (`debug.log:56,112,208`). A 429 gives advice but does not defer polling (`UsageRequest.swift:14–16,36–37`). |
| Polling, pause, deletion and interruption | 7 → 13 | Late results rejected after pause, stop, removal and replacement (`debug.log:83,100,122`). Reconnect and overlapping batches remain exposed. |
| Bounded work and dependency isolation | 8 → 14 | Callbacks and CLI drains improved (`debug.log:43–47,198`). No aggregate probe limit, confirmed child reaping or off-main history writer. |

### Assigned verification

E = `UsageMonitorEngine.swift`, H = `UsageHistoryStore.swift`. The additional reproductions below are **executed offline simulations**.

- **ST-20 · Partial.** Saved refreshes share tasks (E:183–221). Grok sequences billing and resets (`GrokProbe.swift:23–32`). The held transport reached one request per account, two overall (`ProviderSafetyGrokTests.swift:27–49`, `debug.log:116,178`). Reconnecting bypasses that protection.
- **ST-32 · Partial.** One history save for 12 accounts (`DashboardTests.swift:131–155`, `debug.log:68`). My 12 × 144 run retained 1,728 samples and all 12 new values with one save. The receipt fired on the main thread (E:6,270–296, H:132–140,155–170). Matched 12-account medians improved from 7.913 to 1.200 ms at depth 24. The separate 11-run median was 0.822 ms (`Performance/README.md:5–16`, `render.log:1`). The timing and isolated count gates pass. Overlap still delays persistence.
- **ST-34 · Verified.** E:135–174,199–201,402–414,520 separates expiry from polling. Empty and disabled engines ran for 33 seconds at a 15-second test interval. Each made zero probe calls and zero history saves, with no snapshot or history file created. Resume produced one immediate call and save, then exactly one more of each after the next interval. See also `debug.log:68,106,108` and `ax.log:45–55`.

### Newly confirmed defects

- **P0 · REL-12 · Recoverable history overwritten.** Seed two valid series, add a third malformed series, reopen and refresh only A. The engine reports a read error, then B’s valid history disappears from disk. Whole-map decoding fails and the empty fallback remains writable (H:96–110, E:87–91,270–292). Preserve original bytes and block replacement until explicit recovery. `EngineCleanupTests.swift:106–114` restores the file before any refresh.
- **P1 · REL-13 · ST-20 reconnect gap.** Hold Grok billing for a saved folder account, then save a manual replacement with the same UUID and synthetic credential. Using the existing intercepted transport (`ProviderSafetyGrokTests.swift:89–178`), I observed two billing requests before release, peak **2**, then two reset requests. `AccountConnection.swift:92–97` calls E:303–310 directly. Serialize draft verification behind outstanding work for that UUID while keeping credentials and results isolated.
- **P2 · REL-14 · ST-32 persistence regression.** Let A finish, hold B, start another A refresh and release B. The original batch returned with two in-memory readings and zero persisted rows. Releasing A finally saved both. A crash in between would lose the completed batch. E:187–188,208–213 flush only at global idle. Give completed batches an ordered, bounded persistence point.

### Coverage and confidence

I reviewed the original diff, cross-examination, 22 candidate renders and gate logs, reran 15 selected XCTests with `--skip-build` (all passed), and ran temporary Swift fixtures against the unmodified Git core. I confirmed identical core trees at `387a063` and `4e7d451` and recalculated the performance medians. For the CLI objection, a helper exited with a two-second descendant holding the pipe. Both calls returned within 0.31 seconds, the healthy sibling appeared within 7 ms and both ran again next tick. Descendant termination remains unproven.

The earlier cache failure (`round2.log:96–98`) passed on retest (`retest.log:95`). Supplied debug, release, address and thread logs report 86 passes each (lines 226, 230, 236, 236 respectively). Offscreen AX passed 40 checks (`ax.log:209`). Packaging was ad hoc and simulated signing denial exited 9 (`package.log:25–27,45`). Confidence is high for the reproduced paths. Require regression fixtures for REL-12–14, renewal during deletion, disk exhaustion, forced interruption, backup restoration and rollback. Live Keychain, providers, wake, VoiceOver, supported hardware and distribution remain unverified here.

## Round 3

**544ba1d vs 4e7d451 · 84/100 (was 69) · Blocked · VERIFICATION INCOMPLETE.** E denotes `UsageMonitorEngine.swift` at 544ba1d.

| Criterion | /20 | Evidence and limits |
| --- | ---: | --- |
| Account and credential integrity | 18 | Staged cleanup survives denied rollback and restart. Late renewal after removal, replacement or cancellation did not commit with doubles (`debug.log:86–96,340–348`). Real interruption during a system write remains untested. |
| Startup, migration, restoration and rollback | 16 | REL-12 passed. Malformed history stayed byte-identical through polling, then restored paused series survived reopening (`ReadingRecoveryTests.swift:94–171`). In my cache-only rollback simulation, the original reader saw one record before migration, zero after and one after restoring the backup (`UsageHistoryStore.swift:55–80`, original lines 35–39). Preserve the pre-upgrade copy. |
| Offline accuracy and recovery | 17 | Check time and reading age survive restart. Both failure renders distinguish Retry from Edit Connection. HTTP 429 still lacks automatic deferral (`UsageRequest.swift:14–16,36–37`). Storage advice can stay wrong after recovery. |
| Polling, pause, deletion and interruption | 17 | Reconnect and rapid resume serialize through cancellation. Startup persistence can still wait on a later request. |
| Bounded work and dependency isolation | 16 | Direct CLI children ignoring termination are reaped. Inherited pipes no longer block return, independent descendants survive (`CLIShutdownTests.swift:35–78`). History writes still run on main, with no overall probe cap. |

| ID | Disposition | Evidence |
| --- | --- | --- |
| ST-20 | Verified | My intercepted Grok reconnect repeated billing, response and resets in sequence, peak one per account (REL-13). Distinct accounts progressed together (`E:229–250,341–350,767–788`, `debug.log:211–215,240`). |
| ST-32 | Partial | My 12 × 144 run wrote history once, retaining 1,728 samples and all 12 new values. Explicit `refreshAll` persisted A and B before A2 finished (`debug.log:211`). Startup still fails that ordering below. Matched 12-account medians fell from 10.629 to 2.080 ms at depth 24 and 50.619 to 5.582 ms at 144. |
| ST-34 | Verified | At a 30 s interval both empty and paused engines made zero calls and zero reading writes in 61 s. Resume made one immediate call and save. I saw no second call at 31 s in the first run. On repeat I saw exactly two calls and saves by 30.2 s after the initial check. Cadence remains uncertain (E:191–202,582). |

**REL-14 · P2 still reproducible at startup.** Start A and B, finish A, hold its card refresh A2, then finish B. I saw two accounts in memory and zero in both disk maps until A2 finished. A crash in that gap loses both readings. Only `refreshAll` waits for its own tasks. Give startup, menu refresh and import the same completion handling (E:135–159,207–218,241–246,536).

**REL-15 · P2 misleading recovery.** With malformed history, refreshing replaced the file-specific restore instruction with generic storage advice. After restoring and refreshing, I read the new 22% from disk while the warning persisted. Keep the affected filename visible until recovery and clear only that resolved error (E:85–89,319–335,497–510).

**Coverage.** I reran 40 selected offline tests, all passed, and ran synthetic fixtures against the pinned core. I inspected 26 renders, verified benchmark checksums and recalculated medians. Full-depth 48-account reopen regressed from 11.896 to 13.469 ms. Supplied verdict logs report 134 passes each in debug, release, ASan and TSan, 40 AX, 50 controls and 40 window assertions plus a rejected negative control. Privacy AXPress twice returned false. Window doubles leave focus and draft retention unproven. Isolated launch, relative packaging and signing denial checks passed with ad hoc builds. Require full rollback, forced exit, disk and memory pressure, live providers, Keychain, wake, keyboard, VoiceOver, supported hardware, identity signing and notarization.

## Round 4

**2ced119 vs 544ba1d · 18 + 16 + 18 + 19 + 17 = 88/100 (was 84). Blocked · VERIFICATION INCOMPLETE.** I reproduced cross-account history after restoration. E denotes `UsageMonitorEngine.swift` at 2ced119.

| Criterion | /20 | Change and evidence |
| --- | ---: | --- |
| Account and credential integrity | 18 | Unchanged. Staged cleanup and renewal doubles passed again. A forced exit mid-write remains untested. |
| Startup, migration, restoration and rollback | 16 | Matching legacy reconnect retained the paused trend (`close/debug.log:331`). A folder without a saved identity still fails below. Only cache rollback was exercised. |
| Offline accuracy and recovery | 18 | +1. A 120 s HTTP 429 delay survived restart and blocked manual and automatic retries until simulated expiry (`ProviderRetryTests.swift:85–131`). Single-file warnings cleared. Partial recovery still misleads. |
| Polling, pause, deletion and interruption | 19 | +2. Completed batches now persist during overlap. Pausing or deleting a queued reconnect prevented dispatch. Live wake remains untested. |
| Bounded work and dependency isolation | 17 | +1. Sibling polls continue during deferral and CLI failures now distinguish timeout, denial and offline. Writes still run on main. At 48 × 144, paired construction rose 15.1%, reopen 8.7% and peak memory 1.11 MiB. |

| ID | Disposition | Original case and retest |
| --- | --- | --- |
| ST-20 | Verified | Held Grok transport peaked at one request per account and two overall. Rapid resume, reconnect and invalidation passed (`close/debug.log:213–217,263`). |
| ST-32 | Verified | REL-14 passed for startup, menu, import and Refresh All while A2 stayed held (E:295–311,704, `close/debug.log:211,219`). My 12 × 144 run saved once, preserving 1,728 samples and 12 new values. Paired refresh medians went from 2.110 to 2.096 ms at depth 24 and 11.891 to 11.845 ms at 144. |
| ST-34 | Verified | Empty and two paused engines made zero calls or reading writes in 64.9 s. Both resumed engines polled and saved at 0, 30.5 and 60.6 s. |

**REL-16 · P1 · ST-46 residual on both revisions.** Imported Codex folders can lack a saved email (`AccountDiscovery.swift:74–85`). With cache unreadable, I polled Work at 42% used, quit, then restored a 21-minute-old Personal cache at 95% for the same UUID. Two reopens showed **5% left** under Work and a mixed [95, 42] trend. Restoring before quit also mixed the trend. The saved Work email control retained only [42] on 2ced119. E:121–169,420–423 tags samples using only the saved identifier. Retain the observed identity during cache failure and quarantine contradictory restored data before display.

**REL-15 · P2 · ST-55 residual.** I damaged both stores and varied restore order and prior polling. Retry Cleanup still requested restoration of the first repaired file after successfully pruning it in 4/4 interrupted removals. All four controls cleared that filename. After both repairs, refresh cleared warnings and all eight reopened with [21, 62]. E:671–678 gates reload on complete cleanup. Reconcile each readable map independently.

**Coverage.** I reran 66 offline tests successfully, inspected six renders, verified hashes and recomputed four timing tables. The core matched `Performance/close/run.log` and production sources matched 0216307. The `qualify` failures passed after binding the positive fixture and synchronizing the descendant marker. Supplied `close` logs show 155 passes each in debug, release, ASan and TSan. Live providers, Keychain, disk and memory pressure, full downgrade, keyboard, VoiceOver, supported hardware and signed distribution remain separate release gates.

## Round 5

**9332820 vs 2ced119 · 18 + 17 + 19 + 19 + 17 = 90/100 (was 88). Blocked · VERIFICATION INCOMPLETE.** Work can still show Personal’s quota after restoration. E denotes `UsageMonitorEngine.swift` at 9332820.

| Criterion | /20 | Change and limits |
| --- | ---: | --- |
| Account and credential integrity | 18 | Staging and renewal doubles passed again. Forced exit mid-write remains untested. |
| Startup, migration, restoration and rollback | 17 | +1. Ordinary folder recovery and tagged reconnect passed. Two identity gaps remain. Full downgrade untested. |
| Offline accuracy and recovery | 19 | +1. Explicit 503 waits, retry controls and per-file advice improved. Pending work can trigger a false warning. |
| Polling, pause, deletion and interruption | 19 | Both draft orderings and late cancellation passed. Live wake remains untested. |
| Bounded work and dependency isolation | 17 | Matched refresh passed. History still writes on main. At 48 × 144, reopen cost 36.2% more than the original (`Performance/finish/comparison.log`). |

| ID | Disposition | Evidence |
| --- | --- | --- |
| ST-46 | Open | Eight ordinary cases kept only Work’s 42% through two reopens and another poll, preserving the paused sibling. Both cache formats failed the additional cases below. |
| ST-55 | Verified | All 24 interrupted-removal simulations cleared each repaired filename immediately, retained unrelated settings advice and preserved surviving data. I varied repair order, malformed versus inaccessible paths, prior polling and active, paused or held work. |
| ST-58 | Verified | Four simulations crossed refresh before or after draft rejection with readable or damaged history. Files stayed byte-identical, 18% and check time survived, busy cleared and there were zero credential operations or early saved polls. One poll produced 42% after a shortened 0.7 s wait. See also the 120 s fixtures in `finish/debug.log:270–272`. |
| ST-20 | Verified | Held Grok and rapid resume passed again (`finish/debug.log:219–223,290`). |
| ST-32 | Verified | One save and ordered startup, menu and import completion passed (`finish/debug.log:108,217,225`). |
| ST-34 | Verified | Round 4 timer evidence carries. Paused batches still skipped saves. |

**REL-16 · P1.** With cache unreadable, Work returned either a valid Codex balance alone or 42% usage while a damaged cleanup journal blocked saving its email. I cleared the journal fault before shutdown. Restoring Personal’s 95% cache under the same UUID after shutdown showed **5% left** on two reopens and rejected Work’s next poll. Restoring before shutdown mixed [95, 42] by the next poll. E:419–443 binds only inside window sampling and ignores a failed profile save. Bind every verified observation. If saving fails, withhold conflicting data until reconciled.

**REL-17 · P2.** In four fresh batches with a sibling held, both repaired filenames cleared but “Some readings couldn’t be saved” appeared before the batch attempted a save. It persisted for 500 ms and cleared on release. Track failed writes separately from pending work (E:176–184,694–702).

**Coverage.** I reran 83 offline tests successfully and verified benchmark checksums. The 4.414 ms render-harness median missed the short benchmark target. Balanced repeats gave 0.798 vs 4.108 ms across 66 refreshes per build. Supplied `finish` logs show 172 passes per configuration across debug, release, ASan and TSan, retry 37/37, discovery 15/15 and packaging contention 16/16. Live providers, Keychain, resource exhaustion, keyboard, VoiceOver, supported systems and signed distribution remain separate gates.

## Round 6

**efd775d vs 9332820 · 18 + 18 + 19 + 19 + 17 = 91/100 (was 90). Blocked · VERIFICATION INCOMPLETE.** A restored account can inherit another folder’s identity. Hold release until ST-46 passes the folder replacement test below.

| Criterion | /20 | Change and limits |
| --- | ---: | --- |
| Account and credential integrity | 18 | Staging, cancellation and reordered edits passed. A stale owner can still change a repaired profile. |
| Startup, migration, restoration and rollback | 18 | +1. Both cache formats, credit-only recovery and Preview repair improved. Full downgrade remains untested. |
| Offline accuracy and recovery | 19 | Deferred writes and failed writes now give distinct feedback. A valid replacement folder can still get a sign-in error. |
| Polling, pause, deletion and interruption | 19 | Held batches and paused restoration passed. Actual wake and forced termination remain untested. |
| Bounded work and dependency isolation | 17 | One history flush on release. Writes remain on main. Supplied 12 × 144 refresh was 14.7% slower than Round 5, 88.2% faster than original (`Performance/r6/comparison.log:9–12,25–28`). |

| ID | Disposition | Evidence from isolated simulations |
| --- | --- | --- |
| ST-67 | Verified | Eight repairs in both orders showed no false warning through a 500 ms hold. Each released batch saved history once. Four real write failures using directories at the file paths warned until the last blocked save succeeded. The separate settings error remained. |
| ST-55 | Verified | Sixteen Preview trials and the eight held controls cleared only repaired filenames. I varied repair order, malformed files vs directories, prior polling and active vs paused survivors. Demo data stayed separate. Survivors and deletion held on disk, on Preview exit and after reopening. |
| ST-46 | Open | 64 same-folder trials passed across both formats, headlines, restore orders, credit vs quota, known vs missing email and broken account vs cleanup files. Damaged bytes and paused sibling survived. Eight renames passed. Eight replacement folders failed. |

**REL-18 · P1 · ST-46.** With unreadable cache and a damaged `accounts.json`, poll an unidentified Codex Work folder and stop. Restore a profile with the same UUID, no email and a Personal folder, plus Personal’s matching cache. The candidate saved Work’s email on Personal at first reopen and rejected Personal’s valid poll on both reopens. Quota cases also showed Work’s 42% history. On 9332820 all four comparison trials accepted Personal. With Work’s cache instead, all four candidate trials showed 5% remaining under Personal on first reopen. This simulates restoring files outside the editor.

`UsageMonitorEngine.swift:129–149,221–227` reapplies a pending owner without its original source. `ProfileStore.swift:231–246` then compares the replacement folder to itself. Bind fallback evidence to the original source without storing secrets. On mismatch withhold the old readings, preserve the replacement and require fresh verification. Repeat through two reopens with both caches and the rename controls.

**Coverage.** I reran 93 offline tests successfully, including ST-20, ST-32 and ST-58. Only the Round 4 idle timer measurement carries for ST-34. I traced tooltip selection (`StatusBarController.swift:108–139`) and inspected six supplied retry captures. Supplied `r6` logs report 182 passes each in debug, release, ASan and TSan, retry 41/41 and window routing 81/81. Live providers, Keychain, physical resource exhaustion, native input, VoiceOver, supported systems and signed distribution remain external gates.

## Round 7

**4c8e2c8 vs efd775d · 19 + 18 + 19 + 18 + 18 = 92/100 (was 91). Blocked · VERIFICATION INCOMPLETE.** A partial restore can mix two accounts’ trends. A rejected edit can erase another account’s latest reading.

| Criterion | /20 | Change and limits |
| --- | ---: | --- |
| Account and credential integrity | 19 | +1. Independent names, order, identifiers and credential references survived stale edits. |
| Startup, migration, restoration and rollback | 18 | Replacement folders recovered. Missing cache entries still admit unverified history. |
| Offline accuracy and recovery | 19 | Failed first polls preserved replacement guards. Three supplied AX-15 captures confirm age and deadline behavior. |
| Polling, pause, deletion and interruption | 18 | −1. Simulated removals passed, but stale rollback lost a sibling’s completed refresh. |
| Bounded work and dependency isolation | 18 | +1. Redundant draft clearing removed. Supplied 144-sample refresh medians changed +2% at 12 accounts and −4% at 48. Writes remain on main (`Performance/r7/comparison.log:25–32`). |

| ID | Disposition | Independent scratch simulations |
| --- | --- | --- |
| ST-46 | Open | All 240 folder changes passed, including 120 legacy owner records, both change timings, Codex quota or balance, Muse, both headlines, offline first poll and two reopens. On efd775d 192 failed the fresh poll checks. Restoring both files after missing, corrupt, partial or empty lists passed 48/48 vs 12/48 previously. Removal passed 24/24. |
| ST-69 | Partial | All 16 conflict trials preserved account bytes and rejected stale pins, edits and deletes with reopen advice. Both local pin/reorder/edit controls passed. The prior revision failed the combined checks in all 16. Four rejected folder edits still changed sibling data. |

**REL-19 · P1 · ST-46.** Start with Personal’s verified 95% history. Restore an unidentified Work folder under that UUID, damage the cache, remove or damage the list, poll Work and reopen before repairing the list. Leave the cache absent or restore only the sibling row. After an offline attempt and a successful Work poll, all 48 trials retained **[95, 42]** on disk and across two reopens despite a correct 58% headline. Restoring Personal’s cache late cleared the mix in 24 additional trials after initial exposure. `UsageHistoryStore.swift:47–52` and `UsageMonitorEngine.swift:188–231` treat a missing row as no conflict. Withhold untagged points during recovery until ownership is established. Require only [42] in the chart input (`PopoverDashboardView.swift:131`).

**REL-20 · P1 · ST-69.** After owner repair, use a second engine to rename, reorder, annotate or change a sibling’s identity and refresh it from 73% to 19%. Change Work’s folder in the stale editor. All four saves refused the conflict yet restored 73% on disk and lost 19% through two reopens. Four label-only controls preserved 19%. Zero credential calls. `UsageMonitorEngine.swift:736–749,884–889` replaces both maps before checking the list and rolls back from stale memory. Check for conflict before writes and preserve current unrelated rows throughout commit and rollback.

**Scope.** Prior ST-20, ST-32, ST-34, ST-55, ST-58 and ST-67 results carry only for their tested scheduling, cleanup and retry paths. Supplied `r7` logs show 188 passes each in debug, release, ASan and TSan, retry 71/71. Forced exit, full disk, live wake, providers, Keychain, VoiceOver, supported systems, installed rollback and signed distribution remain unverified.

## Round 8

**306b2da vs 4c8e2c8 · 19 + 19 + 19 + 18 + 18 = 93/100 (was 92). Blocked · VERIFICATION INCOMPLETE.** Both Round 7 reproductions now pass. A late poll can still destroy a sibling’s newer reading. Older caches can still identify the wrong folder. E denotes `UsageMonitorEngine.swift` at 306b2da.

| Criterion | /20 | Change and limits |
| --- | ---: | --- |
| Account and credential integrity | 19 | Profile conflicts rejected. All staged credential doubles rolled back on denial. |
| Startup, migration, restoration and rollback | 19 | +1. Missing rows and failed commits recovered. Legacy folder attribution remains unsafe. |
| Offline accuracy and recovery | 19 | No unpaired trends surfaced. An older misattributed quota survived an offline check. |
| Polling, pause, deletion and interruption | 18 | Reconnect preserved new sibling data. An outstanding poll could still overwrite it. |
| Bounded work and dependency isolation | 18 | Supplied 144-sample refresh medians rose 0.3% and 3.6% at 12 and 48 accounts. Main-thread writes remain (`Performance/r8/comparison.log:25–32`). |

| ID | Disposition | Independent scratch simulations |
| --- | --- | --- |
| ST-46 | Open | REL-19 passed 96/96. Missing, sibling-only, late and complete caches produced only Work’s [42] after offline recovery and two reopens. Unpaired sibling history stayed on disk. See REL-21. |
| ST-69 | Partial | All 16 metadata conflicts, two local reorder controls and 40 rejected label edits passed through immediate reopen. The linked sibling safeguard still fails if a poll finishes first. |
| ST-74 | Open | REL-20 passed. All 40 rejected folder changes preserved three files byte-for-byte through shutdown. All 16 successful changes kept [73, 19], including eight followed by a poll. All 18 account, cache or history write denials restored exact bytes across both formats and folder, simulated token and browser credentials. |

**REL-21 · P1.** Produce a committed 42% Work cache with 4c8e2c8 or efd775d after binding clears the pending file. Replace only the profile list with Personal’s folder under the same UUID. All 16 absent or shared-email cases showed 58% left and retained Work offline. Eight unnamed rows rejected Personal’s poll. Eight shared-email rows persisted [95, 18] through two reopens. Current writers and pending-record controls excluded Work. E:202–210,285–295,529–535 trusts unbound legacy folder caches. Require verified source agreement before using their quota, email or trend.

**REL-22 · P0.** Hold a third account’s poll. In a second engine rename a paused sibling, resume it with a 19% reading after 73%, then pause it. The first engine rejects Work’s reconnect. Release the held poll without further edits. All eight rejections and eight no-edit controls reverted [73, 19] to [73] on disk and on both reopens. Eight accepted reconnects preserved both points. E:490–501,603–614 flushes stale whole maps. Merge only changed rows against current storage under the transaction lock and recheck source ownership. Require both points after release.

**Scope.** I repeated recovery, metadata and held-poll probes against frozen source and the linked debug core. Round 7 scheduling, cleanup and retry controls carry within their tested scope. Supplied `r8` logs report 198 passes each in debug, release, ASan and TSan. Forced exit, disk exhaustion, wake, live providers, Keychain, VoiceOver, supported systems, installed rollback and signed distribution remain unverified.

## Round 9

**7e5526a vs 306b2da · 19 + 18 + 19 + 18 + 19 = 93/100 (unchanged). Blocked · VERIFICATION INCOMPLETE.** The original late-poll and migration failures passed. Two orderings still lose saved readings. E denotes `UsageMonitorEngine.swift` at 7e5526a.

| Criterion | /20 | Change and limits |
| --- | ---: | --- |
| Account and credential integrity | 19 | Stale edits rejected. A connection alone cannot prove the owner of missing-cache history. |
| Startup, migration, restoration and rollback | 18 | −1. Older caches stayed hidden, but a successful check before cache repair can destroy a valid series. |
| Offline accuracy and recovery | 19 | Offline-first migration passed. A changed email can still inherit prior usage. |
| Polling, pause, deletion and interruption | 18 | Independent sibling changes survived. Two observations within a second can reverse on shutdown. |
| Bounded work and dependency isolation | 19 | +1. Supplied 48 × 24 pooled refresh improved 8.67% over Round 8. Two of ten trials exceeded the limit versus Round 7 (`Performance/r9/README.md`). |

| ID | Disposition | Independent scratch simulations |
| --- | --- | --- |
| ST-74 | Open | REL-22 passed across 240 cases covering held polls, batches, stop, expiry, offline and single refreshes after accepted, rejected, metadata-only, no-edit and changed-source scenarios. REL-23 still loses a newer observation. |
| ST-69 | Partial | All 16 stale metadata cases and both local reorder controls passed. The linked reading loss remains after a rejected reconnect. |
| ST-46 | Open | REL-21 passed 192 migrations from the actual efd775d and 4c8e2c8 writers, including automatic detection, both formats and headlines, offline checks and two reopens. REL-24 affects newly saved series. |
| ST-76 | Open | All 192 matching-source controls preserved in-window samples through offline or direct refresh, two reopens and expiry. REL-25 fails when the first successful check precedes repair. |

**REL-23 · P0.** Hold a third poll. Leave 27% pending at +0.1 s, then save 19% from another engine at +0.9 s. The disk timestamp decoded as +0.0 s. Completion, stop or expiry followed by release restored 27% across two reopens in 27/27 trials. All 27 controls at +2.9 s preserved 19%. Eighteen real-clock simulations reproduced the loss. Actual pruning independently replaced [73, 19] with [27] before release in 9/9 trials. Preserve timestamp precision and prefer durable data on ambiguous ties (`UsageHistoryStore.swift:32–38`, E:838–851).

**REL-24 · P1.** Keep UUID and folder, restore a different email and omit the cache row. All 36 cases mixed Work’s 11% with Personal’s 91% through two restarts. Intact cache, different folder and rename controls passed. Bind history to provider and verified account as well as source (E:237–252).

**REL-25 · P0.** Damage the cache, poll successfully and stop. Disk still holds [8, 9, 11, 91]. Reopen with absent, empty or sibling-only cache and poll again. All 96 cases shrank to [91] before expiry. All 32 complete-cache repairs passed. Preserve the verified prefix’s ownership independently of the newest recovery point (E:254–269,582–585,628–639).

**Scope.** I repeated all three residuals against frozen source and the linked debug core. Round 8 write-denial, cleanup and retry evidence carries within its tested scope. Supplied `r9` logs show 204 passes each in debug, release, ASan and TSan. Forced exit, full disk, wake, providers, Keychain, VoiceOver, supported systems, installed rollback and signed distribution remain unverified.

## Round 10

**0579243 vs 7e5526a · 19 + 18 + 19 + 19 + 19 = 94/100 (was 93). Blocked · VERIFICATION INCOMPLETE.** A repair within the same 20-minute interval can erase earlier verified points. E denotes `UsageMonitorEngine.swift` at 0579243.

| Criterion | /20 | Change and limits |
| --- | ---: | --- |
| Account and credential integrity | 19 | Stale metadata stayed protected. Upgraded unnamed accounts can miss their first identity save. |
| Startup, migration, restoration and rollback | 18 | Cross-interval repair passed. Same-interval repair still loses data. |
| Offline accuracy and recovery | 19 | Changed-account controls passed. Tied exports can disagree with the chart. |
| Polling, pause, deletion and interruption | 19 | +1. Pending readings now survive subsecond ordering, stop and actual pruning. |
| Bounded work and dependency isolation | 19 | Supplied 48 × 24 pooled refresh rose 5.90% versus Round 9. One of seven trials exceeded 10% (`Performance/r10/README.md`). |

| ID | Disposition | Independent scratch simulations |
| --- | --- | --- |
| ST-74 | Open | REL-23 passed 288/288 across both formats and headlines, including ties, reverse order, adjacent seconds, wall clock and expiry. Delayed Claude exports passed 92/96. Only ties released after successful reconnect failed. |
| ST-69 | Verified | All 16 metadata conflicts, two local reorder saves and 72 rejected reconnect cases within REL-23 preserved the expected profiles and readings. |
| ST-46 | Open | REL-24 and history-only controls passed 160/160. All 48 migrations from 7e5526a passed. The earlier writer exposed REL-27. |
| ST-76 | Open | All 256 cross-interval repairs passed. All 256 same-interval repairs lost earlier samples across both stop orders and absent, empty, sibling-only or complete restores. |

**REL-26 · P1.** Hold a 24% export, commit 74% at the identical capture time and reconnect its sibling. Release showed 76% left while the trend ended at 74% used through two reopens. E:522–524 accepts the tie while E:593–594 skips the sample. Prefer the durable observation consistently.

**REL-27 · P1.** Upgrade an unnamed folder written by 4c8e2c8. Work’s first successful 19% check left its email unset in 36/36 cases. Remove the cache and switch to Personal. All 12 such trials combined [19, 91] through two reopens. Intact-cache and prebound controls excluded Work. E:260–266,581–586,651–679 skips binding while replacing unproven data. Bind the verified owner before clearing the recovery guard.

**REL-28 · P0.** Poll [11, 44], damage the cache and poll 91 in 44’s interval. Disk held [11, 91]. Even a complete cache restore reduced it to [91] through two reopens in four additional unmodified Codex and Muse trials. E:339–344 drops the ordinary point carrying proof for 11. E:237–269 then withholds or prunes 11. Transfer verified ownership to the retained ordinary series before coalescing.

**Scope.** I reproduced all three residuals from frozen source. Later working edits are excluded. Round 9 scheduling, cleanup, denied-write and retry results carry within their tested scope. Supplied `r10` logs show 210 passes each in debug, release, ASan and TSan. Forced exit, disk exhaustion, wake, live providers, Keychain, VoiceOver, supported systems, installed rollback and signed distribution remain unverified.

## Round 11

**1f4a040 vs 0579243 · 19 + 18 + 19 + 19 + 19 = 94/100 (was 94, Δ 0). Blocked · VERIFICATION INCOMPLETE.** REL-26 through REL-28 passed their original reproductions. A second cache failure can still erase a verified interval. E denotes `UsageMonitorEngine.swift` at 1f4a040.

| Criterion | /20 | Evidence and limits |
| --- | ---: | --- |
| Account and credential integrity | 19 | New profiles bind correctly. Upgraded Cockpit selectors remain ambiguous. |
| Startup, migration, restoration and rollback | 18 | Single repairs passed. Repeated repairs lost history. |
| Offline accuracy and recovery | 19 | A tied export still conflicts with a surviving trend after interruption. |
| Polling, pause, deletion and interruption | 19 | Pending checks survived stop, expiry and both reconnect outcomes. Forced exit remains untested. |
| Bounded work and dependency isolation | 19 | Round 10 limits carry. No completed Round 11 performance comparison at review time. |

| ID | Disposition | Independent scratch simulations against the debug core |
| --- | --- | --- |
| ST-74 | Open | All 96 delayed exports and 288 pending checks passed. REL-29 persists without a usable snapshot. |
| ST-69 | Verified | All 16 metadata conflicts, two local edits and 72 rejected reconnects within the pending checks passed. |
| ST-46 | Open | All 160 owner controls and 96 migrations from 4c8e2c8 and 7e5526a passed. REL-30 affects 0579243. |
| ST-76 | Open | All 256 overlapping and 256 separate-interval repairs passed. REL-31 requires a second outage. |
| CX-24 | Verified | README line 23 matched 48 simulated switches. Returning to Work recovered its trend. Adding Personal separately isolated both accounts across two reopens. |

**REL-29 · P1.** Poll Claude at 74%, lose the cache or encounter an invalid, stale or failed check, then export 24% at the same time or one second earlier. All 64 cases showed 76% left against 74% used through two reopens. All 40 newer controls advanced. E:542–546,614–615 must reject conflicts against verified history even when the snapshot is unavailable.

**REL-30 · P1.** Poll Work at 11% with Cockpit key `Org` on 0579243. Reuse the key for Personal before upgrading. All eight intact or missing-cache cases bound Personal and retained [11, 91] through two reopens. E:150–157,250–255,575–581,603–627 lets a selector authenticate the prefix. Require matching email evidence or start a separate series.

**REL-31 · P0.** Recover 12% during cache damage, repair, poll 53% in the next interval, then damage the cache and poll 92% in a third interval. Disk immediately held [12, 92] through repair and two reopens in 64/64 cases across both first-repair orders. All 192 controls passed. E:283–288,347–364 cuts ordinary history at the earliest recovery point. Merge by interval, retaining each distinct verified point and its ownership.

**Scope.** All three failures reproduced from frozen source. Later edits excluded. Round 10 scheduling, cleanup, write-denial and retry results carry only within their tested scope. Supplied `r11` logs show 213 passes each in debug, release, ASan and TSan. Disk exhaustion, wake, providers, Keychain, VoiceOver, supported systems, installed rollback and signed distribution remain unverified.

## Round 12

**c5bc2be vs 1f4a040 · 19 + 19 + 19 + 19 + 19 = 95/100 (was 94, +1). Blocked · VERIFICATION INCOMPLETE.** REL-29 through REL-31 passed. A valid Claude quota can disappear on the next check after a reset.

| Criterion | /20 | Evidence and limits |
| --- | ---: | --- |
| Account and credential integrity | 19 | Cockpit upgrades kept owners separate. Live Keychain untested. |
| Startup, migration, restoration and rollback | 19 | +1. Repeated outages preserved intervening history. Installed rollback untested. |
| Offline accuracy and recovery | 19 | Conflicting exports stayed hidden. REL-32 also hides a valid reading. |
| Polling, pause, deletion and interruption | 19 | Stop, expiry and reconnect passed. Forced exit untested. |
| Bounded work and dependency isolation | 19 | Round 11 matched trials against 0579243 met the refresh limit. Round 12 performance pending. |

| ID | Disposition | Independent scratch simulations against the refreshed debug core |
| --- | --- | --- |
| ST-74 | Partial | All 120 export cases and 120 subsequent checks passed, including REL-29’s 64 interruptions. All 96 delayed exports passed. REL-32 affects unchanged exports. |
| ST-69 | Verified | All 16 metadata conflicts, two local saves and 288 pending-reading cases passed, including 72 rejected reconnects. |
| ST-46 | Verified | All 40 upgrades from the 0579243 writer passed through two reopens and another poll. Cached Work email rejected Personal. With only the selector or no cache, the first email started a separate trend. All 160 owner controls and 48 switch cases passed. |
| ST-76 | Verified | All 64 repeat outages, 192 controls, 512 interval repairs and 480 replay cases passed. Both stop orders preserved [12, 53, 92] through two reopens. Replay covered restoring either file first. |

**REL-32 · P1.** Export 74% used for five hours and 24% for the week. First poll after the five-hour reset showed 76% left. Refreshing unchanged data or reopening hid the weekly quota through two restarts. All 48 affected cases failed on c5bc2be and passed on 1f4a040. All 96 controls and 144 newer updates passed. Four real-time trials with the bundled helper and simulated input confirmed the failure. `UsageMonitorEngine.swift:689–698` records the maximum at poll time. Lines 396–415 compare it with the maximum at capture. Use the same time for both history decisions and keep displaying unexpired windows.

**Scope.** Frozen source confirmed REL-32. Later revisions excluded. Earlier scheduling, cleanup, denied-write and retry evidence carries within its tested scope. Supplied `r12` logs show 218 passes each in debug, release, ASan and TSan. Full disk, wake, live providers, VoiceOver, supported systems and signed distribution remain unverified.

## Round 13

**0f08842 vs c5bc2be · 19 + 19 + 19 + 19 + 18 = 94/100 (was 95, −1). Blocked · VERIFICATION INCOMPLETE.** Claude recovery passed. An interrupted Muse reactivation can still report an inactive plan.

| Criterion | /20 | Evidence and limits |
| --- | ---: | --- |
| Account and credential integrity | 19 | Owner controls held. Live Keychain untested. |
| Startup, migration, restoration and rollback | 19 | Recovery passed across both file orders. Installed rollback pending. |
| Offline accuracy and recovery | 19 | REL-32 fixed. REL-33 misstates plan status. |
| Polling, pause, deletion and interruption | 19 | Stop and expiry passed. Live wake pending. |
| Bounded work and dependency isolation | 18 | −1. Supplied 48-account, 24-sample refresh rose 5.90% versus Round 12 and 14.25% versus Round 7. CLI timing remains unresolved. |

| ID | Disposition | Independent isolated simulations |
| --- | --- | --- |
| ST-79 | Verified | All 48 REL-32 cases, 96 controls and 144 newer updates passed. Four timed helper runs retained 76% left across two reopens. All nine series XCTests passed. |
| ST-74 | Verified | 120 interruption and ordering cases, 120 fresh checks and 96 delayed exports passed, including ties and older captures. |
| ST-69 | Verified | All 16 metadata conflicts, two local saves and 288 pending-reading cases passed. |
| ST-46 | Verified | 160 owner controls passed. Round 12 Cockpit migration coverage carries. |
| ST-76 | Verified | 512 interval repairs and 480 replays passed. |
| ST-80 | Partial | CX-28 active conflicts now prompt retry. REL-33 remains. |
| ST-81 | Verified | Offscreen dashboard passed 54/54 including the prior expired-reading failure, missing and invalid exports, public and private guidance, Edit Connection callbacks and recovery. |

### V2 extension

1. **Interrupted saves passed.** Six scratch processes exited after either history or cache alone persisted. Two reopens preserved the expected fractional timestamps. Fresh checks restored 39% left.
2. **Second outage passed.** All 144 combinations retained [12, 53, 92] through two reopens, including both restoration orders.
3. **Middle interval passed.** All 144 retained 12 at exactly 48 hours, then [53, 92] one second later. Updating 92 preserved 53 and the new capture time.
4. **REL-33 · P1.** Cache an inactive Muse response, then exit after saving reactivated usage at 91%, 59.75 seconds later, before cache commit. Both simulated browser and token profiles still reported inactive through two reopens. A fresh poll recovered. Active conflicts prompted retry and genuine newer inactivity remained visible. Frozen source confirmed that `UsageMonitorEngine.swift:304–308,396–398` skips `.localOnly`. Show retry when verified usage postdates the inactive response.
5. **Both expiration orders passed.** All 16 timed cases retained the surviving 76% balance and original timestamp, cleared the headline after both resets, then recovered on fresh data.

**Limits.** The supplied 5.779 s empty-marker failure at `CLIShutdownTests.swift:32` did not recur in 20 isolated runs (0.223–0.437 s). Cause unknown. Supplied Round 13 logs show 221 passes each in debug retry, release, ASan and TSan. Earlier cleanup and write-denial limits carry. Later revisions, full disk, live providers, VoiceOver, supported systems and signed distribution remain unverified.

## Round 14

**86c73a2 vs 0f08842 · 19 + 19 + 19 + 19 + 18 = 94/100 (was 94, Δ 0). Blocked · VERIFICATION INCOMPLETE.** REL-33 passed. Conflicting reset times can still reverse the displayed balance.

| Criterion | /20 | Evidence and limits |
| --- | ---: | --- |
| Account and credential integrity | 19 | First binding passed. Live Keychain untested. |
| Startup, migration, restoration and rollback | 19 | Both writers’ shared fields survived cross-reading 8,064 samples. Installed rollback pending. |
| Offline accuracy and recovery | 19 | Muse status recovered. Claude replay remains ambiguous. |
| Polling, pause, deletion and interruption | 19 | Stop and both expiration orders passed. Live wake untested. |
| Bounded work and dependency isolation | 18 | The 48-account workload recovered. The 12-account result narrowly exceeded the limit. |

| ID | Disposition | Evidence |
| --- | --- | --- |
| ST-80 | Verified | All 14 Muse simulations passed. Older and tied inactive responses prompted retry. Genuinely newer inactivity remained visible. Fresh checks recovered across two reopens. |
| ST-74 | Partial | All 168 CX-29 amount, window membership and ordering cases passed. REL-34 affects reset times. |
| ST-69 | Verified | 16 metadata conflicts, two local saves, 288 pending readings and 192 delayed exports passed, including 96 with overlapping windows. |
| ST-76 | Verified | Single and multiple windows preserved history, ownership and timestamps through both file repair orders. |
| ST-82 | Verified | Each of 108 first checks published one history change and saved once. Identity and subsequent readings survived two reopens. |
| ST-77 | Partial | Recomputed seven supplied 24-sample trials against Round 7. Median refresh rose 8.06% at 48 accounts and 10.35% at 12. Omitting one trial moved the latter between 9.26% and 12.22%. |

**REL-34 · P1.** Generate two helper exports in one second at 74% session and 24% weekly use. Change only the session reset from +3 to +7,200 seconds. After three seconds, replay either over the other after invalid or missing input or cache loss. All 12 trials switched between 76% and 26% left through two reopens without advancing history. Four intact controls held. All 16 newer exports recovered. Frozen source confirmed `UsageMonitorEngine.swift:395–397,423–425` compares percentages alone. Include per-window reset times in replay checks while accepting unchanged exports across natural expiry.

### V2 extension

Six interrupted saves recovered. All 288 second outages retained the middle interval and pruned only expired samples. The Muse checks above and all 16 timed expiration cases passed. Supplied Round 14 logs show 225 passes each in debug, release, ASan and TSan. Earlier cleanup, write-denial and CLI timing limits carry. Full disk, live providers, VoiceOver, supported systems and signed distribution remain unverified.

## Round 15

**8cf78de vs 86c73a2 · 94/100 → 94/100. Blocked · VERIFICATION INCOMPLETE.** REL-34 passed. An interrupted legacy upgrade can still hide a valid quota.

| Criterion | Before /20 | After /20 | Evidence and limits |
| --- | ---: | ---: | --- |
| Account and credential integrity | 19 | 19 | Ownership checks held. Live Keychain pending. |
| Startup, migration, restoration and rollback | 19 | 18 | REL-35. Matched backup restore passed. Installed rollback pending. |
| Offline accuracy and recovery | 19 | 19 | Reset conflicts and stale Muse tiers cleared. Providers simulated. |
| Polling, pause, deletion and interruption | 19 | 19 | Exit and restart checks passed. Live wake pending. |
| Bounded work and dependency isolation | 18 | 19 | Round 7 budget recovered. Full-history timing varies. |

| ID | Disposition | Independent checks against compiled core unless noted |
| --- | --- | --- |
| ST-74 | Partial | All 368 integer and fractional replay cases passed. Helper reversals fell from 12 to zero. Four intact controls held and 16 newer exports recovered. REL-35 remains. |
| ST-69 | Verified | 192 delayed exports, 288 pending readings, 16 metadata conflicts and two local saves passed. |
| ST-76 | Verified | All 288 repeated outages preserved the middle interval and pruned only expired points. |
| ST-79 | Verified | Both reset orders passed 16 real-time crossings. Unchanged timestamps survived at 76% left, then both limits expired. |
| ST-83 | Verified | Six older Muse error fixtures and six interrupted reactivations removed Starter from dashboard data and disk through two reopens. |
| ST-80 | Verified | Newer inactivity retained Starter. Fresh active readings restored Power and 39% left across all 20 simulations. |
| ST-77 | Verified | Recomputed seven supplied 24-sample trials versus Round 7. Median refresh rose 2.52% at 12 accounts and 7.54% at 48. Separately, 48 × 144 versus Round 14 rose 17.16% then 4.24%, pooled 11.74%, above budget. |

### V2 extension

**REL-35 · P2.** Upgrade Claude data from 0f08842 or 86c73a2 with either cache or history unreadable. Poll unchanged, restore the original file and refresh. All eight cases persisted waiting through two reopens instead of showing 26% or 76% left. Both old readers passed all eight controls. Trends survived. Newer captures and four quit-and-restore controls recovered. `UsageMonitorEngine.swift:202,230–233,312–321,459–461` loses the validated pair across calls. Retain the original snapshot separately until history returns and validate both before accepting any replay.

Six one-file exits and 12 exits immediately after saving upgraded history passed with whole-second resets. Four unpaired trends waited for newer captures. Four old caches had lost fractional reset precision and required newer data after cache loss. Supplied debug, release, ASan and TSan logs show 230 passes each. Prior cleanup, write-denial and CLI limits carry. Full disk, live providers, VoiceOver, supported systems and signed distribution remain unverified.
