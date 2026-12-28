# ShadowTracker CTO review

Victoria Sterling · Phase 2 · 27 December 2026 · Original `3dea6f5` · v1.3.0 (4)

## Executive summary

**Blocked · 42/100 · VERIFICATION INCOMPLETE.** Keep the native shell, separate core and injectable probes. The five-year risk is that one malformed record, changed provider response or late refresh can affect other accounts. Establish a recoverable store, one owner for account changes and polling, and explicit contracts for each provider before expanding support. A successful build currently gives no assurance that signing succeeded.

## Initial scores and retest anchors

Each row has four five-point checks, in order. Five requires demonstrated success, partial implementation earns partial credit and absent evidence earns zero.

| Criterion | Checks and basis | Score |
|---|---|---:|
| Architecture and maintainability | App/core split 5, replaceable probes 4, isolated account edits 1, unified state transitions 1. Three fetch paths duplicate persistence. | 11/20 |
| Scalability | Concurrent polling 4, bounded per-account work 1, batch I/O 1, load evidence 2. The short mock run misses full histories and overlap. | 8/20 |
| Platform and dependency compatibility | Native dependency footprint 5, OS/toolchain evidence 2, provider contracts 2, credential isolation 1. Five positive parser fixtures cover little schema drift. | 10/20 |
| Migration and recovery | Atomic file writes 4, schema evolution 0, invalid-data recovery 0, coordinated credential/profile writes 1. A valid same-version round trip is covered. | 5/20 |
| Documentation and release process | Setup guide 3, reproducible build steps 3, regression gates 2, distribution proof 0. No tracked CI, migration or rollback procedure. | 8/20 |
| **Initial total** | **Role threshold 95** | **42/100** |

## Inspection and evidence

I compared all 42 exported files byte-for-byte with Git at `3dea6f5`. I inspected the manifest, app lifecycle, settings, dashboard and account actions, engine, storage, discovery, five probes, OAuth, all four test files, README and packaging scripts. I checked the simulated welcome-light, add-light and many-dark PNGs for available actions. They cannot establish launch behavior.

I ran `bash -n`, parsed the embedded plist and inspected the supplied release Mach-O header. Both declare macOS 14 minimum. The executable is arm64. I also ran the signing simulation below. The supplied `original-build.log` reports a 19.78 s release build. The isolated `baseline.log` reports 13 passing tests with discovery substituted. The overview reports a 3.628 ms median for 11 sequential 12-account mock batches. I did not run Swift builds, XCTest, the app or live integrations.

## Confirmed defects

Except for CTO-10, these are static findings with simulated reproductions. File references are to original basenames. Engine means `UsageMonitorEngine.swift`.

| ID | Reproduction, actual result and cause | Expected behavior and correction |
|---|---|---|
| **P0 CTO-01** | Start with one unknown provider among valid profiles and a discoverable local account. `ProfileStore.swift:33–48` converts the whole decode failure to an empty list. Engine:46–55,65–68 rediscovers, overwrites the original and starts polling. A deliberately emptied list also repopulates, contrary to the scan flow in `README.md:41`. | Distinguish absent, empty and unreadable stores. Preserve original bytes, offer recovery and require explicit selection before saving or polling. |
| **P0 CTO-02** | Repeat a valid snapshot UUID in the cache. Engine:54 calls `UsageHistoryStore.swift:32–39` on every launch. The unique-key dictionary initializer traps before recovery UI can open. | Validate IDs and discard or quarantine invalid cache entries. Preserve profiles and start safely. |
| **P0 CTO-03** | Edit a saved manual token, enter a replacement, Verify, then Cancel. `AddEditAccountSheet.swift:52,232,258–263,288–294` writes the same Keychain key while constructing the draft. Engine:196–218 persists the draft result. The original token can be lost even after failed verification. | Verify in temporary state. Commit only on Save, check both writes and restore the prior connection on failure. |
| **P1 CTO-04** | Change an existing Codex browser account to Claude and save. `AddEditAccountSheet.swift:106–116,275–278` reuses the UUID session key. `ClaudeProbe.swift:36–51,182–186` can send the old provider's still-valid token to Claude. Separately, removing a selected Antigravity account silently selects the first remaining entry in `AntigravityProbe.swift:76–90`. | Bind credentials to provider and account. Require fresh authorization on provider change and reject missing or ambiguous keys before network access. |
| **P1 CTO-05** | Disable a profile during a slow forced refresh, then delete it. Engine:96–141,144–177,242–256 launches another fetch on disable and accepts late results into deleted history. Forced refresh bypasses the busy flag. | Coordinate by account and revision. Coalesce requests, bound concurrency, cancel invalid work and check identity and enabled state again before committing. |
| **P1 CTO-06** | Pin a real account, enter preview, then pin a demo card. `PopoverDashboardView.swift:285–293` routes demo actions to the live engine. Engine:259–267,300–304 clears and persists every real pin for an unknown ID. Refresh also bypasses the demo guard at Engine:144–148. | Use isolated preview state with fixture-only actions. Reject unknown IDs in live operations. |
| **P1 CTO-07** | Supply a successful Codex response containing only `{}`. `CodexProbe.swift:147–152,216–226` returns empty success. With remote failure, one recent session file instead yields 8% used at lines 231–266. `UsageSnapshot.swift:85–89` and Engine:220–228,308–332 accept local activity as verified usage and omit headline age checks. | Separate authentication, local activity and measured quota. Reject unsupported responses and exclude inferred or stale percentages from verification, history and headline. |
| **P1 CTO-08** | Deny profile writes during removal. Engine:242–256,294–296 deletes the token first and suppresses the save failure. Restart can restore a profile whose credential is gone. | Persist the removal before irreversible cleanup. Surface failures and retain a retryable cleanup record. |
| **P2 CTO-09** | For 12 usable results, Engine:6,127–141 calls `UsageHistoryStore.swift:87–105` twelve times. Each call serializes all histories synchronously on the main actor despite the 144-sample cap. Work grows quadratically with account count at equal history depth. | Collect samples in memory and flush one immutable batch through a serialized background writer. |
| **P1 CTO-10** | **Executed simulation.** Ran only `Scripts/build-app.sh:67–69` with a shell stub returning 9 for signing. Exit was 0 and the script printed “Built native macOS app bundle”. It suppresses diagnostics and ignores failure even for ad hoc signing. | Propagate failure and verify the resulting signature. Distinguish local bundles from identity-signed, notarized distribution artifacts. |

## Five-year concerns and options

**Potential concerns.** Provider OAuth constants, internal endpoints and fixed client identifiers may drift independently of SwiftPM (`OAuthManager.swift:38–65`, `AntigravityProbe.swift:7–8`). Large CLI outputs may stall because pipes drain after process exit (`ProviderProbe.swift:123–147`). Neither was exercised live. The original tests can reach host discovery despite a temporary store (`MultiAccountStoreTests.swift:107–111`, Engine:46–50). Inject discovery, time, secret storage and transport so clean-machine tests are repeatable.

**P4 options.** Move demo fixtures out of the polling engine. Generate a provider capability table for the editor and documentation from one definition. Keep the two-target structure.

## Required retests and release decision

1. Replay CTO-01–08 with synthetic profiles, denied writes, delayed probes and a fake vault. Check restart, intact original bytes, zero unselected requests and no credential crossover. Exercise legacy and future schemas, migration rollback and missing settings fields.
2. Repeat the same 11 × 12 mock run at **≤3.9908 ms median**. Count at most one active request per account and one history flush per batch. Separately test full histories, wake overlap, cancellation, oversized CLI output and malformed responses for all five providers.
3. Rebuild debug, release and bundle from clean input. Repeat the signing failure test. Verify identity, notarization, installation, update and rollback on minimum and current supported macOS. Document supported toolchains, provider setup, storage recovery and release steps.

**Hold release.** Native bundle operation, real provider journeys, Keychain denial, login items, keyboard and VoiceOver, cold launch, idle CPU, energy, peak app memory, older hardware and independent candidate retests remain unverified.

## Round one challenge

**Principal Engineer · PE07.** Counting concurrent probe calls alone cannot prove the one-request-per-account limit. At `3dea6f5`, one `fetchUsage` call starts billing and reset requests concurrently (`GrokProbe.swift:23–26,132,151`). The Grok fixture only tests parsing (`ProviderParsingTests.swift:83–100`). Before closing PE07, hold billing open in a fake HTTP transport and trigger wake and manual refresh. Require a peak of one active HTTP request for that account, then verify both results survive sequential retrieval. This is a proposed test, pending execution.

## Round 2 · Victoria Sterling · 4e7d451

**Blocked · 67/100, up 25 · VERIFICATION INCOMPLETE.** Two independent simulations failed the board’s recovery and per-account request gates. Findings apply to the assigned revision. Later edits need separate retesting.

### Material changes

The four marks in each row follow the original checks in order. Log references below are under [Evidence/gate](Evidence/gate/).

| Criterion | Marks | Score | Decisive evidence |
|---|---|---:|---|
| Architecture and maintainability | 5, 4, 4, 3 | 16/20 | AccountConnection.swift:45–130 stages edits and locks provider identity. Preview, rollback and late-result tests pass (debug.log:11–23,83,98–106). Drafts still bypass scheduling. |
| Scalability | 4, 2, 4, 4 | 14/20 | Engine:183–221,286–296 coalesces saved polls and flushes history once (debug.log:68,116). Writes remain synchronous on the main actor. No global work limit. |
| Platform and dependency compatibility | 4, 2, 3, 4 | 13/20 | No external Swift packages. Claude now needs a local export and optional Python 3 helper. Old credential paths are rejected (debug.log:30–38,185). One OS and architecture tested. |
| Migration and recovery | 4, 2, 1, 4 | 11/20 | v1.3 settings, duplicate cache and interrupted deletion recover (debug.log:70,75–89,104). ProfileStore.swift:95–151 protects restored references. Read failures still risk history loss. |
| Documentation and release process | 5, 4, 4, 0 | 13/20 | README.md:5–53 covers setup, recovery and local builds. CTO-10 passes locally. Ad hoc arm64 signature verified, repeat preserved the bundle and simulated signing denial exited 9 without output (package.log:20–28,38–45). |

### Newly confirmed failures · offline simulations

- **P0 CTO-11 · Recoverable history lost on launch.** I ran the candidate engine and history codec with in-memory I/O, one valid recent sample for a paused profile and a malformed timestamp for an active profile. Initialization warned and preserved the bytes. After `start()` and one successful mock poll, the replacement contained one active sample and zero paused samples. Engine:79–94,110–115,270–295 treats a failed read as writable empty history. UsageHistoryStore.swift:96–110,136–140 replaces the entire file. EngineCleanupTests.swift:92–116 stops before polling. Block writes per unreadable file until recovery or preserve the original separately. Retest through refresh and restart, including future cache formats.
- **P1 CTO-05 / ST-20 · PE07 remains partial.** Held Grok billing plus open, force and manual triggers passed at one request per account, two across accounts, retaining both results (GrokProbe.swift:23–31, debug.log:178). I reused the test’s intercepted transport with a fake vault. During a held poll I saved the same manual token for the same UUID. Two billing requests were in flight before release, followed by two reset requests. AccountConnection.swift:74–79,92–97 calls Engine:303–310 outside the request map. Serialize verification behind active work while keeping draft results isolated.
- **P2 residual within ST-16.** A matching callback with an empty error value returned HTTP 200, ended as denied and refused the next valid callback (−1004). LoopbackCallbackServer.swift:208–219 checks field presence only. Require a nonempty error, return 400 otherwise and keep waiting.

### Assigned verification

| ID | Status | Evidence and scope |
|---|---|---|
| ST-15 | Verified | LoopbackCallbackServer.swift:125–167, debug.log:45,47,142. I exercised early and late completion, timeout, cancellation and 20 completion/cancellation races locally. All 24 resolved once and refused reconnection. |
| ST-16 | Partial | Duplicate, mixed and wrong-state cases and fixed denial text pass (debug.log:43,47). Empty error still ends the attempt. |
| ST-17 | Partial | PKCE.swift:14–19 replaces the ignored status with CryptoKit generation. Normal generation passes (debug.log:146). No injected failure demonstrates recoverable abort before browser or transport work. |
| ST-18 | Verified | Terminal automation removed. AccountSignInView.swift:128–143,163–189 offers retry and commits through verification. Denied and failed draft tests pass (debug.log:17–23). Both add renders show browser entry. |
| ST-19 | Verified | My synthetic Muse stderr and OAuth error markers were absent from the decoded snapshot and returned error respectively. MuseProbe.swift:63–90, OAuthManager.swift:392–396,428–438 and AccountSignInView.swift:193–213 use safe messages. Legacy cache rewrite and error tests pass (debug.log:62,220). |
| ST-41 | Verified | I exercised the view’s wait, cancel and Copy actions with an in-memory pasteboard and button double (AccountSignInView.swift:111–115,167–174,216–219). Sentinel survived wait and cancel. Copy replaced it once. Failed writes cleared the success flag. |
| ST-42 | Verified | OAuthManager.swift:261–314, debug.log:171,173. Fake clock waits were 5, 5, 10, 15 seconds. Expiry stopped at three polls and cancellation allowed none. |

### Coverage, regressions and decision

I compared the baseline diff, inspected 22 candidate renders and reran 27 focused XCTest cases successfully. Supplied debug, release, address and thread logs show the same 86 cases passing (lines 226, 230, 236 and 236 respectively). Offscreen accessibility checks passed 40/40 (ax.log:209). The earlier over-redaction of current errors (round2.log:96–98) cleared after separating legacy cache decoding (UsageHistoryStore.swift:55–84, retest.log:95).

The 11 × 12 refresh median fell from 3.628 to 0.822 ms (render.log:1). I confirmed identical core sources at 387a063 and recomputed [matched warm measurements](Evidence/Performance/). Across 288 cycles with 24 initial samples, refresh medians fell from 7.913 to 1.200 ms at 12 accounts and 83.058 to 2.928 ms at 48. Construction and reopening rose 0.067–0.223 ms and process peak memory rose about 0.8–0.9 MiB. Cause remains uncertain.

**Hold release.** High confidence in the isolated failures, limited confidence in deployment. For five-year support, prioritize versioned migration and rollback fixtures, provider contract tests and serialized background persistence. Still needed are full 144-sample histories, crash recovery during staged writes, cold launch, idle CPU, energy, app memory, macOS 14 and older hardware, real provider and Keychain journeys, keyboard, VoiceOver, system pasteboard, Developer ID, notarization, installation and rollback.

## Round 3

**544ba1d · Blocked · 75/100 (+8) · VERIFICATION INCOMPLETE.** All seven assigned defects pass within scope. Hold release for the migration regression below and outstanding platform gates. Marks follow the original check order. Line references use [verdict logs](Evidence/verdict/).

### Recovery findings · independent in-memory simulations

- **P0 CTO-12 · New migration regression.** I seeded a paused v1.3 profile, matching email and provider, legacy array cache and one hour-old trend sample. Refreshing a different profile then reopening retained the profile but silently erased its only sample for both legacy manual and browser references. The folder control and all three runs at 4e7d451 retained it. AccountProfile.swift:93–103 rejects unbound references. Engine:99–119,319–331 treats uncertain ownership as confirmed mismatch and rewrites history. Keep the old series isolated within retention until verified reconnection or explicit removal. Test both upgrades through rollback.
- **P1 CTO-13 · ST-46 residual.** With Work and Personal sharing a restored UUID, I made the Personal cache unreadable but left its 95% history. A successful Work poll produced [95, 42] for Work. After quitting, restoring the conflicting cache and reopening, both samples disappeared on stop. Engine:96–120,288–331 loads history independently of identity evidence then discards the entire series. Separate unverified history from new verified samples. Require only [42] for Work through two restarts.

### Score and prior objections

| Criterion | Marks | Score | Evidence |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/4 | 18/20 | Staged cleanup survives cancellation and restart. Drafts share the account queue (debug.log:213–215,340–348). |
| Scalability | 4/5/4/5 | 18/20 | CTO-05 and PE07 pass. My intercepted Grok reconnect held peak HTTP concurrency at one and preserved 15% used and two resets. Batch tests pass (119,211,240). Main-actor writes and unrestricted fan-out remain. |
| Platform and dependency compatibility | 4/2/4/4 | 14/20 | All five parsers and simulated renewal failures tested (88–98,287–301). Optional Python helper, one host. |
| Migration and recovery | 4/2/2/4 | 12/20 | CTO-11 passes. My startup poll preserved malformed history and future cache bytes. Restored active 42% and paused 55% survived two reopens (also 306–318). Identity gaps above remain. |
| Documentation and release process | 5/4/4/0 | 13/20 | README:23 covers reconnection. I verified the ad hoc signature. Denial exited 9 and the relative destination passed (package.log:20–45, relative.log:12). |

### Assigned verification

| ID | Status | Evidence |
|---|---|---|
| ST-15 | Verified | Early and normal callbacks, timeout and cancellation pass (debug.log:81–83,193). Single completion unchanged at LoopbackCallbackServer.swift:125–167. |
| ST-16 | Verified | Nine invalid callbacks including empty and blank errors returned 400 before valid completion. Denial text stayed fixed (CallbackTests.swift:6–35, debug.log:79,83). |
| ST-17 | Verified | Injected preparation failure propagated before listener, browser or transport. Normal generation passed (OAuthManager.swift:85–94, debug.log:197–199). |
| ST-18 | Verified | Terminal handoff remains removed. Browser retry and verified save only (AccountSignInView.swift:128–189, debug.log:19–31, both add renders). |
| ST-19 | Verified | My distinct synthetic CLI and OAuth markers stayed out of cached JSON and error text. Legacy redaction and current error retention passed (debug.log:113,163,282). |
| ST-41 | Verified | I replayed AccountSignInView.swift:111–115,167–174,216–219 with a pasteboard double. Wait and Cancel preserved the sentinel. Copy wrote once and reported failure accurately. |
| ST-42 | Verified | Fake waits of 5, 5, 10 and 15 seconds, expiry and cancellation passed (OAuthManager.swift:277–316, debug.log:233–235). |

**Coverage.** I reran 59 focused tests, inspected all 26 renders and checked the same 134 passes in each supplied debug, release and sanitizer log. I rechecked [576 warm cycles](Evidence/Performance/final/) against stored JSON. Full 48-account refresh fell from 631.638 to 14.687 ms. Construction and reopening regressed by up to 1.761 ms. The original 12-account gate passed at 1.212 ms median despite one 13.479 ms run (render.log:1).

**Open gates.** Offscreen AX 40, controls 50 and simulated routing 40 plus negative control passed. Privacy AXPress returned false twice despite state changes (controls.log:116–119). Verify real focus, keyboard, VoiceOver, clipboard, providers, Keychain, login items, macOS 14, older hardware, cold launch, idle CPU, energy, app memory, Developer ID, notarization, installation and rollback.

## Round 4

**2ced119 · Blocked · VERIFICATION INCOMPLETE · 18 + 18 + 14 + 15 + 14 = 79/100 (+4).** All eight assigned cases pass. Hold release for CTO-14 and external gates. Compared 544ba1d..2ced119 using 0216307 production sources, excluding later edits.

### Recovery challenge

**P1 CTO-14 · ST-46 residual.** I simulated a discovered Codex Work folder without a saved email. With a temporarily unreadable Personal cache sharing its UUID, Work initially showed only 42% on 2ced119. Restoring either format before or after stop mixed [95, 42] through two restarts on both revisions. Restoration after stop also selected Personal and rejected Work’s next poll. CTO-13 passes with saved email. All four candidate controls kept only Work’s 42% and the sibling’s 55%.

UsageMonitorEngine.swift:128–170,373–388,420–423 relies on the identifier omitted by AccountDiscovery.swift:74–85. Persist the observed owner with the new sample and isolate conflicting history. Test both restore orders and a subsequent Work poll (ReadingRecoveryTests.swift:310).

### Assigned verdicts

Original cases with [debug log](Evidence/close/debug.log) line numbers.

| ID | Status | Evidence |
|---|---|---|
| ST-15 | Verified | Early and normal completion, timeout and cancellation passed (70–72,193). |
| ST-16 | Verified | Nine malformed callbacks rejected before valid completion. Denial text withheld (68–72, CallbackTests.swift:6–35). |
| ST-17 | Verified | Normal generation passed. Preparation failure stopped sign-in before external actions (197–199). |
| ST-18 | Verified | Terminal handoff remains absent. Browser drafts required verification before storage (14–20). |
| ST-19 | Verified | Legacy redaction, session errors and synthetic Muse diagnostic markers passed (102,245,305). |
| ST-41 | Verified | Unchanged AccountSignInView.swift:111–115,167–174,216–219. Round 3 clipboard double confirmed explicit Copy only. |
| ST-42 | Verified | Cumulative waits of 5, 5, 10 and 15 seconds, expiry and cancellation passed (256–258). |
| ST-54 | Verified | 544ba1d lost the sample in all four combinations. Across 28 simulations, both formats survived idle stop, startup, sibling polling and two reopens. Matching manual and browser reconnects with simulated storage recovered [55, 80]. Missing or conflicting cache yielded [80]. Rejected saves preserved [55] for retry (Engine:580–593, log 331). |

### Scoring and limits

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/4 | 18/20 | Draft serialization and staged rollback pass (215–219,377–385). Recovery still spans three stores. |
| Scalability | 4/5/4/5 | 18/20 | Recomputed [48 × 144 medians](Evidence/Performance/close/paired/full/stages.csv) against 544ba1d. Refresh 16.591 → 16.909 ms, construction +15.1%, reopening +8.7%, peak RSS +1.11 MiB. Synchronous writes remain. |
| Platform and dependency compatibility | 4/2/4/4 | 14/20 | Selector and retry tests pass (237–249). One host and optional Python helper. |
| Migration and recovery | 4/4/3/4 | 15/20 | +3 for ST-54 and named-owner recovery. For both types the original reader saw zero upgraded cache entries. Restoring each backup recovered the paused profile, one reading and [55]. |
| Documentation and release process | 5/5/4/0 | 14/20 | +1 for clean local build and tested rollback guidance (README:23,44–55). Executable hash matched. Ad hoc only (package.log:20–45). |

I matched 155 passing cases across supplied [debug, release and both sanitizer logs](Evidence/close/). [Qualification failures](Evidence/qualify/) cleared after correcting the reference (MultiAccountStoreTests.swift:115) and synchronizing the descendant fixture (CLIShutdownTests.swift:67–93, three retakes). Round 3 external gates remain open, including live accessibility, providers, Keychain, hardware profiling and signed installation, upgrade and rollback.

## Round 5

**9332820 · Blocked · VERIFICATION INCOMPLETE · 18 + 18 + 14 + 15 + 14 = 79/100 (unchanged).** I compared 2ced119..9332820. Hold release for the remaining cross-account error. Round 4 verdicts on ST-15–19 and ST-41–42 carry forward.

| ID | Status | Evidence |
|---|---|---|
| ST-46 | Open | The original CTO-14 repair passes all 16 combinations of cache format, repair order, saved email and headline mode. Work retained only [42] across two restarts and another poll. The paused sibling retained [55]. I reproduced the same identity error in 24 additional cases below. |
| ST-54 | Verified | All 48 isolated manual and browser upgrade simulations passed across both formats, idle stop, startup, sibling polling, reconnect and two reopens. Matching accounts recovered [55, 80]. Conflicting owner tags stayed hidden. Rejected saves preserved [55] for retry (UsageMonitorEngine.swift:600–641). |

**P1 CTO-15 · ST-46 residual.** Discover a Codex Work folder without a saved email. Break the cache, then poll successfully with either a credits-only balance of 10 or 42% usage while temporarily corrupting accounts.json or pending_cleanup.json. Repair the affected profile or journal file and restore a fresh Personal snapshot sharing Work’s UUID. Restoring before stop yielded [95, 42] after the next poll. Restoring after stop showed Personal’s 5% remaining through both reopens and rejected Work’s next poll. All 24 missing-email variants failed on both revisions. The 24 saved-email controls passed.

CodexProbe.swift:170–196 and QuotaPresentation.swift:12–19 accept balances alone. UsageMonitorEngine.swift:419–442 binds identity only with a trend sample and ignores a failed profile save. Record verified identity independently of sampling. Keep conflicting data isolated until ownership is durable. Test both repairs with the next poll and assert the on-disk owner.

**Rollback limit.** The 1.3 reader saw zero upgraded cache entries. Both restored backups recovered one reading, [55] and the old reference. Reconnection retired that reference in simulated credential storage (ProfileStore.swift:183–185,204–206). Document possible reauthentication alongside README:23.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/4 | 18/20 | Draft isolation holds. Ownership still depends on separate writes. |
| Scalability | 4/5/4/5 | 18/20 | The 4.414 ms render run missed the 3.991 ms limit. I recomputed six [paired repeats](Evidence/Performance/repeat.log), 4.108 → 0.798 ms overall. [48 × 144](Evidence/Performance/finish/paired/full/stages.csv) stayed close to Round 4 at 14.565 → 14.403 ms. |
| Platform and dependency compatibility | 4/2/4/4 | 14/20 | Simulated provider and selector checks pass on one host. |
| Migration and recovery | 4/4/3/4 | 15/20 | The ordinary repair improved. CTO-15 prevents further recovery credit. |
| Documentation and release process | 5/5/4/0 | 14/20 | Packaging contention improved from 10/16 to 16/16 with simulated signing. The matched executable was ad hoc. |

I matched 172 distinct passes across all four supplied [test logs](Evidence/finish/). Offscreen retry and discovery passed 37 and 15 checks. Live accessibility, providers, Keychain, older hardware and OS, energy, signed installation, upgrade and rollback remain unverified.

## Round 6

**efd775d · Blocked · VERIFICATION INCOMPLETE · 18 + 18 + 14 + 15 + 14 = 79/100 (unchanged).** Hold release for two P1 recovery failures. ST-15–19 and ST-41–42 retain their prior simulated scope.

| ID | Status | Evidence |
|---|---|---|
| ST-46 | Open | CTO-15 failures fell from 40/96 on 9332820 to 0/96 in my offline Codex simulations. I varied balance or percentage, saved email, account or journal damage, cache format, repair order and headline mode. Work and its paused sibling survived two reopens and another poll. Two additional cases failed. |

**CTO-16 · Missing account list.** With the cache unreadable, move accounts.json aside during Work’s poll. Stop with the verified owner in pending_owners.json. Open once before returning the list. Startup treats absence as an empty list and deletes the fallback (ProfileStore.swift:80–84,255–263, UsageMonitorEngine.swift:139–158). Restore the list and Personal’s same-ID cache. All 16 trials showed 5% left under Work through two reopens and rejected Work’s next poll. Restoring the owner file too passed 16/16. Retain unresolved entries until a verified commit or explicit removal.

**CTO-17 · Replacement folder regression.** Replace Work’s source on disk before its poll or restore a different folder after shutdown, keeping the UUID and omitting email. The pending record lacks folder identity (Engine:129–134,221–227). Restart wrote Work’s email onto the replacement and rejected its matching poll in 16/16 cases. Percentage trials also exposed Work’s 42% history. All 16 named controls and all 32 trials on 9332820 passed. Bind recovery to the original source and isolate unmatched readings.

**Backup boundary.** I upgraded both 1.3 credential types with simulated storage. ST-54 retained [55, 80]. The old reader saw zero upgraded cache entries. Restoring each full pre-upgrade copy recovered one reading and [55]. Reconnection retired both simulated references. README:23,39 now covers reauthentication and pending identities.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/4 | 18/20 | Reordering preserves edits. Startup and deletion still share an unsafe cleanup decision. |
| Scalability | 4/5/4/5 | 18/20 | Recomputed [short medians](Evidence/r6/short.log) improved from 5.398 to 1.275 ms. Against Round 5, 12 × 144 rose 14.7% initially and 0.7–3.6% in [three repeats](Evidence/Performance/r6/recheck/). |
| Platform and dependency compatibility | 4/2/4/4 | 14/20 | One host. Live provider compatibility remains unverified. |
| Migration and recovery | 4/4/3/4 | 15/20 | Normal retries passed. Interrupted restoration still crosses accounts. |
| Documentation and release process | 5/5/4/0 | 14/20 | Backup guidance improved. Matched executable remains ad hoc. |

I matched all 182 passes across [debug, release and both sanitizer logs](Evidence/r6/), including all 172 prior cases. Offscreen controls, retry and routing passed 56, 41 and 81 checks. I verified tooltip inputs only. Live accessibility, Keychain, hardware profiling, Developer ID, notarization and installed upgrade and rollback remain open.

## Round 7

**4c8e2c8 · Blocked · VERIFICATION INCOMPLETE · 17 + 18 + 14 + 15 + 14 = 78/100 (−1).** Hold release for confirmed loss of another account’s history. Compared efd775d..4c8e2c8. ST-15–19 and ST-41–42 retain their prior isolated verdicts. ST-54 carries forward for the simulated 1.3 upgrade and backup restore only.

| ID | Status | Evidence |
|---|---|---|
| ST-46 | Verified | All 144 Codex trials covering missing, damaged, partial and intact lists or explicit removal passed. The pending identity survived two opens without the list. All 192 replacement trials passed across both timings, email present or absent, old or current pending records, both formats and headlines, balance or percentage and old, new or absent row cache. A failed check kept Work data hidden. Only Personal’s 27% remained after verification and two restarts. |
| ST-69 | Open | All 114 metadata and control trials passed, including pinning after binding, independent rename, order and email changes, ordinary edits and restart. A rejected connection change still altered an unrelated account in 24/24 trials below. |

**P0 CTO-18 · Rejected reconnect erases newer readings.** In one engine, bind Work during cache failure and repair the cache. Independently rename and reorder the accounts on disk before or after binding. Restore a paused sibling’s 78% snapshot and [55, 61, 68, 78] trend while the engine retains [55]. Attempt a verified Work folder, manual token or browser replacement. All three returned a conflict, preserved accounts.json and rolled back any simulated credential. The sibling reverted to 55% and [55] on disk and after reopen. All 16 rejected pin and rename controls preserved the restored data. efd775d accepted the stale replacements and lost the same points.

UsageMonitorEngine.swift:736–749 rewrites both reading files before the profile conflict check at 885–889. Rollback writes stale memory again. Validate the expected profile list before touching readings, serialize the commit and preserve unrelated on-disk rows. Add a regression asserting all three files remain byte-identical after rejection and reopen.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/4/4 | 17/20 | −1 for cross-account effects from a failed edit. |
| Scalability | 4/5/4/5 | 18/20 | I recomputed [1,152 warm cycles](Evidence/Performance/r7/). Refresh medians changed −4.0% to +2.0% against Round 6. Reopening 48 × 144 rose 6.7%. |
| Platform and dependency compatibility | 4/2/4/4 | 14/20 | One host and synthetic probes. |
| Migration and recovery | 4/4/4/3 | 15/20 | +1 for ownership recovery, −1 for uncoordinated rollback. |
| Documentation and release process | 5/5/4/0 | 14/20 | README:39 covers source changes. Matched executable remains ad hoc. |

All 182 prior tests and six new cases passed in each of [four supplied logs](Evidence/r7/). [Offscreen checks](Evidence/Retry/ax15/) improved from 67/71 to 71/71 and 55/56 to 56/56. Two privacy AXPress warnings persist. I checked tooltip inputs only. Live accessibility, providers, Keychain, platform profiling, signed distribution and installed rollback remain open.

## Round 8

**306b2da · Blocked · VERIFICATION INCOMPLETE · 17 + 17 + 14 + 15 + 14 = 77/100 (−1).** Hold release for data loss on refresh, mixed-version recovery and the missed performance limit. Compared 4c8e2c8..306b2da. Round 7’s unaffected ST-15–19, ST-41–42 and ST-54 results carry within their simulated scope.

| ID | Status | Independent offline evidence |
|---|---|---|
| ST-74 | Open | CTO-18’s immediate overwrite fell from 24/24 to 0/24. All 24 accepted paused-sibling reconnects retained the newer series. All 36 injected account, cache and history write denials preserved the three files and rolled back staged credentials. A later refresh before reopening still destroys readings. |
| ST-69 | Verified | All 114 metadata checks passed. Stale pins, moves, edits and deletions preserved independent changes. All 16 rejected pin and rename controls left three files byte-identical through shutdown. Polling is assessed separately. |
| ST-46 | Open | All 112 missing-cache, interrupted repair and Cockpit selector trials passed, as did 24 older pending-owner cases written by efd775d. A completed Round 7 save without a pending record still crosses folders. |

**P0 CTO-19 · Refresh after conflict.** Restore a paused sibling’s [55, 61, 68, 78] while the open engine holds [55]. The rejected edit left all files intact. Calling `refreshAll` before quitting reverted the sibling to [55] through two restarts in 40/40 trials, also 8/8 without editing. With two engines, 48/48 stale target refreshes lost the sibling’s 78% point. All 48 reopen-first controls preserved it. UsageMonitorEngine.swift:418–427,603–614 lets scheduled refresh use the same whole-file writes. Recheck the saved list and merge only refreshed rows into current disk data under the transaction lock. Test a timer tick before reopening.

**P1 CTO-20 · Older cache without source evidence.** Write Work at 4c8e2c8, then restore only accounts.json pointing the same UUID at a different Codex folder. Missing or shared email admitted Work’s readings in 16/24 ordinary and 16/24 repaired cases. Missing email rejected Personal’s next poll. Shared email mixed [11, 27] in the ordinary case. Distinct emails and all 48 equivalent 306b2da cases passed. Engine:202–230,285–296 accepts unbound legacy data. Withhold ambiguous rows and trends until source continuity is established.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/4/4 | 17/20 | Reconnect and ordinary polling still use different persistence rules. |
| Scalability | 4/5/3/5 | 17/20 | −1 for missing the 10% limit. Across [seven trials](Evidence/Performance/r8/recheck/), I measured 4.455 → 4.983 ms (+11.86%) at 48 × 24 from supplied timings. |
| Platform and dependency compatibility | 4/2/4/4 | 14/20 | One host and synthetic provider responses. |
| Migration and recovery | 4/4/3/4 | 15/20 | +1 for exact rollback, −1 for older-source recovery. |
| Documentation and release process | 5/5/4/0 | 14/20 | Matched executable remains ad hoc. |

I matched 198 distinct passes in each of [four supplied logs](Evidence/r8/). The earlier unbound-history failure cleared (debug.log:439). Hosted helper and credit layout passed eight checks each. Live accessibility, providers, Keychain, hardware profiling, Developer ID, notarization, installation and rollback remain unverified.

## Round 9

**7e5526a · Blocked · VERIFICATION INCOMPLETE · 18 + 18 + 14 + 16 + 14 = 80/100 (+3).** Compared 306b2da..7e5526a. The stale writer and untagged upgrade failures cleared. A new recovery path mixes two accounts’ trends. Prior ST-15–19, ST-41–42 and ST-54 results carry within their simulated scope.

| ID | Status | Independent offline evidence |
|---|---|---|
| ST-74 | Verified | CTO-19 fell from 48/48 losses to zero after Refresh All. All 144 two-engine trials passed, including the former 48 stale target failures. All 24 accepted reconnects and 36 write denials passed. Another 80 held-poll cases covered accepted, rejected, pin, no-edit and replaced targets across stop, completion and expiry. The fresh sibling survived an offline check and two reopens. |
| ST-69 | Verified | Repeated 114 metadata checks and 16 rejected pin or rename cases with subsequent polling. The newer names, order, identities and sibling readings survived. |
| ST-46 | Partial | CTO-20 cleared across 136 stores written by efd775d, 4c8e2c8 and 306b2da, including both formats, withheld legacy rows, offline checks and two reopens. All 112 repair and selector controls passed. Same-folder identity changes still mix history under CTO-21. |
| ST-76 | Partial | All 80 unchanged-account trials retained [73, 91] with absent, empty, sibling-only, delayed or intact cache. On the same 40 unnamed-profile controls, 306b2da discarded 73 in 24. The new fallback also accepts unrelated points. |
| ST-77 | Verified | I recomputed [supplied warm debug timings](Evidence/Performance/r9/). At 48 × 24 the pooled median rose 3.628 → 3.716 ms (+2.42%) against Round 7 and fell 3.831 → 3.499 ms (−8.67%) against Round 8. All four pooled workloads met 10%. Two of ten individual Round 7 comparisons at 48 × 24 exceeded it. |

**P1 CTO-21 · A folder can change owners.** Let an imported Codex profile without a saved email poll Work at 73% used. Leave accounts.json untouched. Remove only the snapshot row, then return Personal at 91% in a later 20-minute bucket. In 24/24 trials, Personal inherited [73, 91] in engine history, on disk and after two reopens. This covered auto-detection and explicit folders, both headline modes, with and without an offline first poll. Round 8 kept only [91] in all 24. Separately, changing the saved email or provider while retaining the source mixed 48/48 series. All 40 changed-folder controls passed.

AccountProfile.swift:23–31 fingerprints the source alone. UsageMonitorEngine.swift:237–252 accepts that as proof for the series when no cache row remains, and lines 530–542 have no prior email to compare for an unnamed profile. Bind the series to the provider and verified account or selector as well as the source. Hold uncertain points separately until identity matches. Require [73, 91] for Work and [91] for Personal through offline recovery and two reopens.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/4 | 18/20 | +1 for shared commit checks across polling, shutdown and expiry. Separate processes remain untested. |
| Scalability | 4/5/4/5 | 18/20 | +1 for recovered aggregate refresh budget. |
| Platform and dependency compatibility | 4/2/4/4 | 14/20 | One host and simulated providers. |
| Migration and recovery | 4/4/4/4 | 16/20 | +1 for untagged isolation and matching trend recovery. Account continuity remains incomplete. |
| Documentation and release process | 5/5/4/0 | 14/20 | Upgrade guidance added. The [bundle](Evidence/r9/package.log) is ad hoc. |

I matched the [debug archive checksum](Evidence/Performance/r9/identity.log) and 204 distinct passing tests in each of the [four supplied logs](Evidence/r9/), including all prior 198. My probes exercised engine state and files. Visible charts, live accessibility, providers, Keychain, hardware profiling, Developer ID, notarization, installation and rollback remain unverified. The role threshold is 95. Phase 8 remains reserved.

## Round 10

**0579243 · Blocked · VERIFICATION INCOMPLETE · 17 + 18 + 14 + 15 + 14 = 78/100 (−2).** Compared 7e5526a..0579243 across Sources, Tests, Scripts and README. I used the [matching debug archive](Evidence/Performance/r10/identity.log) and synthetic offline probes. Round 9’s unaffected ST-15–19, ST-41–42, ST-54 and direct rollback coverage carry within their original limits.

| ID | Status | Independent evidence |
|---|---|---|
| ST-74 | Open | All 300 pending-observation cases passed, including REL-23, both formats, stop and pruning. Of 300 delayed Claude exports, 252 passed. Equal capture times still split the headline from history. |
| ST-69 | Partial | All 114 metadata checks passed. Rejected reconnects and pins preserved the profile bytes. The linked expiry and late-export failure remains under ST-74. |
| ST-46 | Open | All 240 clean-start account and source checks passed, including CTO-21. Older data stayed isolated in 136 full restores and 136 history-only restores. The first verified poll after upgrading an unnamed profile can still leave it unbound. |
| ST-76 | Open | All 64 next-interval cases and 16 same-interval repairs before polling passed. All 48 same-interval repairs after polling lost an earlier point across retry, quit or restart. |

**P0 CTO-22 · Delayed repair loses the preceding interval.** Poll 31 then 73 in consecutive intervals. Damage the cache, then poll 91 in the same interval as 73. Disk initially holds [31, 91]. Even restoring the original cache leaves only [91] on reopen and [92] after another poll. UsageMonitorEngine.swift:339–344 drops 73, the only ordinary point carrying the series identity. Lines 237–269 then withhold 31 and cleanup removes it. Preserve the earlier series’ own verified identity when coalescing, and require [31, 92] after two reopens.

**P1 CTO-23 · First owner after upgrade.** I compiled 3dea6f5 to write 32 unnamed profiles with ordinary Work usage. On upgrade, Work’s successful 73% check left all 32 unbound. After removing its snapshot row, Personal’s 91% joined [73, 91] on disk and through two reopens in 24/24 cases. Eight intact-cache controls rejected Personal. The same failure affected 24 older pending or Round 7 stores. Engine:260–266,581–586,651–658 skips binding while discarding uncertain history. Commit the verified owner with the new series before clearing that state. Require an explicit account edit to switch.

**P1 CTO-24 · Equal-time exports.** Hold a 24% export while a second engine commits 74% with the same capture second. Reconnect a sibling or run expiry, then release the export. In 24 forced ties and 24 real-clock ties the headline reopened at 76% left while history ended at 74% used. Engine:522–524 accepts equality, line 594 skips the sample and lines 866–870 protect ties only during reload. Apply the durable tie rule on delivery too. Require 26% left and 74% used through two reopens.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/3 | 17/20 | −1 for inconsistent observation ordering. |
| Scalability | 4/5/4/5 | 18/20 | Recomputed [warm debug medians](Evidence/Performance/r10/). At 48 × 24, +5.90% against Round 9 and +8.28% against Round 7. All four pooled refresh loads met 10% against both. |
| Platform and dependency compatibility | 4/2/4/4 | 14/20 | One host and simulated providers. |
| Migration and recovery | 4/4/3/4 | 15/20 | −1 for confirmed loss during repair. |
| Documentation and release process | 5/5/4/0 | 14/20 | Restore guidance improved. The [package](Evidence/r10/package.log) remains ad hoc. |

I matched all 210 distinct passes, including the prior 204, across the [four supplied test logs](Evidence/r10/). Engine and file checks exclude live UI, accessibility, providers, Keychain, hardware profiling, Developer ID, notarization, installation and rollback. The role threshold is 95. Phase 8 remains reserved.

## Round 11

**1f4a040 · Blocked · VERIFICATION INCOMPLETE · 78 → 79/100 (+1).** Compared 0579243..1f4a040 across README, Sources and Tests. All three original reproductions cleared. Older Claude exports still overwrite newer evidence during recovery. Round 10’s unaffected ST-15–19, ST-41–42, ST-54, rollback and performance results carry within their original limits.

| ID | Status | Independent offline evidence |
|---|---|---|
| ST-74 | Open | CTO-24 cleared in all 600 timing cases, including equal captures, pending polls, stop, expiry and both formats. An interruption before the tied export still separates the headline from the trend. |
| ST-69 | Verified | All 114 metadata checks passed. In the timing matrix, rejected pins and reconnects preserved profile bytes and the latest sibling reading through two reopens. The remaining export failure needs no edit. |
| ST-46 | Verified | CTO-23 cleared in 32 original-release and 40 other upgrade cases. All 240 account and source controls, 136 full restores, 136 history-only restores and 144 Cockpit trials passed, including reused keys, repeated cache loss and return to Work. |
| ST-76 | Open | CTO-22 cleared in all 128 repair controls. All 192 changed-owner, changed-folder and unmarked controls excluded unrelated points. Earlier or equal captures still erase verified history. |

**P0 CTO-25 · Out-of-order repair.** Parse Claude exports at 31% and 74% in successive intervals. Damage only the cache, then deliver 24% captured one second before the 31% reading. Disk and two reopens showed [24] in 24/24 trials, even with the original cache restored. Captures two seconds before or tied with 74% left [31, 24] in 48/48. All 24 later captures correctly kept [31, 24]. Round 10 also failed the 72 earlier or tied cases. UsageMonitorEngine.swift:347–364,682–684 discards every saved interval at or after the incoming one. Merge verified samples by capture time within each interval, retain later intervals and prefer disk on ties.

**P1 CTO-26 · Interrupted export.** After 74% used, simulate a missing export, parse a stale export or remove the snapshot. Deliver 24% at the original second or one second earlier. In 40/40 trials, two reopens showed 76% left with history still at 74% used. All 32 direct or genuinely newer controls passed. Eight older-after-stale cases regressed from Round 10. Engine:542–546 checks only a currently usable snapshot while lines 614–615 still enforce history order. Compare with the latest verified sample too. Withhold a conflicting headline until a newer capture arrives.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/3 | 17/20 | Delivery and repair still order observations differently. |
| Scalability | 4/5/4/5 | 18/20 | Round 10 warm debug evidence only. Round 11 timings pending. |
| Platform and dependency compatibility | 4/2/4/4 | 14/20 | One host and synthetic responses. |
| Migration and recovery | 4/5/3/4 | 16/20 | +1 for verified ownership across upgrades. Repair loss blocks release. |
| Documentation and release process | 5/5/4/0 | 14/20 | CX24 guidance passed 24 simulated Work sign-back-in and separate-folder Add Account flows. [Package](Evidence/r11/package.log) remains ad hoc. |

I matched the [debug archive](Evidence/r11/ax.log) and all 213 distinct passes in each of the [four supplied logs](Evidence/r11/). Live UI, accessibility, providers, Keychain, hardware profiling, Developer ID, notarization, installation and rollback remain unverified. Role threshold 95. Phase 8 reserved.

## Round 12

**c5bc2be · Blocked · VERIFICATION INCOMPLETE · 79 → 81/100 (+2).** Compared 1f4a040..c5bc2be across Sources and Tests using the [matched debug archive](Evidence/Performance/r12/identity.log). Both Round 11 reproductions cleared. A normal Claude refresh now hides a valid quota after another window resets. Unaffected ST-15–19, ST-41–42, ST-54 and rollback evidence carries within its original simulated scope.

| ID | Status | Independent offline evidence |
|---|---|---|
| ST-74 | Partial | CTO-26 cleared. All 40 interrupted conflicts correctly withheld the headline and retained 74% used. The old check expected a visible number. I verified the waiting state and a newer 95% reading through two reopens in all 72 cases. All 600 timing cases passed. CTO-27 remains. |
| ST-69 | Verified | Repeated 114 metadata checks and 144 linked replay trials. Rejected pins, edits and reconnects left the independent rename and order byte-identical. Older and tied captures never replaced the trend. |
| ST-46 | Verified | All 96 Org stores written by 0579243 passed. A validated Work email blocked Personal. Without email evidence the first verified user started a separate series. A second cache loss preserved that binding. All 144 Cockpit controls and 272 full or history-only restores passed. |
| ST-76 | Verified | CTO-25 cleared in 96 replay cases, including all 72 older or tied deliveries. All 144 repeated outages preserved the intervening 53% point through both repair orders, a fresh poll and two reopens. All 128 prior repairs and 192 unrelated-history controls passed. |

**P1 CTO-27 · A valid second quota disappears.** Parse an unchanged two-minute-old Claude export. The 91%-used session reset one minute ago. The weekly window is still at 24% used. First read shows 76% left. A repeat poll or relaunch clears both windows and persists a waiting state through two reopens. All eight cases with the higher window already expired failed, including reversed window roles. All 24 controls and all 32 cases on 1f4a040 passed. A fresh capture recovers the display. The [supplementary test](Evidence/r12/independent.log) also failed on relaunch and repeat polling.

UsageMonitorEngine.swift:689–698 records the highest window valid at first read. Lines 396–415, 600 and 304–308 compare it with the highest at capture, which can already have expired by first read. Preserve the sampled window’s identity or effective observation time. Require the surviving 76% headline across refresh and relaunch while retaining the conflicting-export checks.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/4 | 18/20 | +1 for shared replay checks. Window selection still differs. |
| Scalability | 4/5/4/5 | 18/20 | [Prior warm debug evidence](Evidence/Performance/r11/README.md) only. Round 12 timings pending. |
| Platform and dependency compatibility | 4/2/4/4 | 14/20 | One host and synthetic provider responses. |
| Migration and recovery | 4/5/4/4 | 17/20 | +1 for preserving verified intervals across outages. |
| Documentation and release process | 5/5/4/0 | 14/20 | [Package](Evidence/r12/package.log) remains ad hoc. |

I matched 218 distinct passes in each of the [four supplied suites](Evidence/r12/). Separately, the [hosted accessibility check](Evidence/r12/ax.log) missed one of 40 checks on expired usage and retry. Live UI, accessibility, providers, Keychain, hardware profiling, Developer ID, notarization, installation and rollback remain unverified. Role threshold 95. Phase 8 reserved.

## Round 13

**0f08842 · Blocked · VERIFICATION INCOMPLETE · 81 → 81/100.** Reviewed c5bc2be..0f08842 Sources and Tests against the [matched debug archive](Evidence/Performance/r13/identity.log). ST-15–19, ST-41–42, ST-54 and rollback evidence retain their original simulation limits.

| ID | Status | Independent offline evidence |
|---|---|---|
| ST-79 | Verified | CTO-27 cleared in 32/32 cases. First read after reset, repeat and two reopens kept 76% left. Offscreen, a real clock reset switched 20% left to 68% left or 32% used with Retry. |
| ST-74 | Partial | All 600 timing and 72 prior conflict cases passed. CTO-28 failed four of 36 additional cases twice. |
| ST-69 | Verified | 114 metadata checks and 144 linked replays preserved independent edits and ordering. |
| ST-46 | Verified | All 32 original and 96 selector stores preserved account ownership across upgrades. |
| ST-76 | Verified | 96 damaged-cache replays, 128 repairs and 144 repeated outages preserved interval order, including the intermediate 53% point. |
| ST-80 | Verified | Eight offscreen Muse CLI/web interruption checks showed Retry without a subscription claim. Four inactive controls kept the warning. |
| ST-81 | Verified | Missing Claude export showed helper, folder and Edit Connection in four public/private light/dark checks. Privacy hid the name. |
| ST-77 | Open | I matched 64,512 persisted observations in 1,344 stores and recomputed [warm debug medians](Evidence/Performance/r13/README.md). At 48 × 24, +5.90% against R12 but 5.970 → 6.821 ms (+14.25%) against R7. Omitting any one trial still exceeded 10%. |

**P1 CTO-28 · Changed weekly value on a tie.** Read 80% session and 32% weekly used. Refresh unchanged after session expiry. After an invalid export or missing cache, replay the same capture second with weekly usage changed to 74%. Both headline modes showed 26% left through two reopens. Intact caches kept 68%. Injected and direct local Claude readers agreed. UsageMonitorEngine.swift:410–416 accepts the matching expired 80% alone. Persist both windows’ identities and values with the observation. Keep 68% or withhold conflicting ties until a newer export arrives.

### V2 extension

1. **Deployment passed.** README, manifest, debug and release Mach-O headers, core objects and [bundle](Evidence/r13/package.log) plist agree on macOS 14. Release and packaged UUIDs matched.
2. **Boundaries passed.** Built core alone. A public client parsed the export and produced 68% left without linking AppKit or SwiftUI. The five-file bundle excluded tests and reviews.
3. **Saved readings passed.** Eight intact R12 stores reopened immediately. Eight previously suppressed readings recovered on unchanged refresh. All retained one 32% sample through two reopens.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/4 | 18/20 | CTO-28 limits replay consistency. |
| Scalability | 4/5/3/5 | 17/20 | −1 for ST-77. |
| Platform and dependency compatibility | 4/3/4/4 | 15/20 | +1 for verified deployment consistency. |
| Migration and recovery | 4/5/4/4 | 17/20 | Upgrades passed. Interrupted ties remain. |
| Documentation and release process | 5/5/4/0 | 14/20 | Ad hoc only. |

I matched 221 distinct passes across all four [supplied suites](Evidence/r13/). The [six failures](Evidence/r13/reset-before.log) cleared [on retest](Evidence/r13/reset-after.log). [Hosted checks](Evidence/r13/ax.log) passed 40/40. The [CLI interruption](Evidence/r13/cli-interruption.log) remains unexplained despite 20 supplied and 12 independent passes. macOS 14 runtime, Swift 5.10, Intel, live UI, assistive technology, providers, Keychain, hardware profiling, Developer ID, notarization, installation and full rollback remain unverified. Threshold 95. Phase 8 reserved.

## Round 14

**86c73a2 · Blocked · VERIFICATION INCOMPLETE · 81 → 81/100.** Reviewed 0f08842..86c73a2 and simulated both [matched debug cores](Evidence/Performance/r14/identity.log) offline.

| ID | Status | Independent evidence |
|---|---|---|
| ST-74 | Partial | CTO-28 dropped from four failures to zero in 36 real-clock cases on fresh stores. Identical and newer controls passed two reopens. |
| ST-79 | Verified | Session expiry exposed 68% weekly remaining. All 16 R12 upgrades retained or recovered it after refresh and two reopens. |
| ST-69 | Verified | All 108 held polls with rejected pin, rename or folder changes preserved independent edits and ordering byte-for-byte. Older and tied conflicts stayed out. Newer values survived two reopens. |
| ST-80 | Verified | 18 older or tied inactive Muse records became retryable. All 12 newer inactive controls and subsequent reactivations survived two reopens. |
| ST-82 | Verified | First binding emitted [42] once in 16/16 cases. R13 also emitted an empty history in all 16. |
| ST-77 | Open | I matched 96,768 observations in 4,032 stores. [Warm debug refresh](Evidence/Performance/r14/comparison.log) against R7 recovered to +8.06% at 48 × 24. At 12 × 24, +10.35% missed the 10% budget. [Omitting one trial](Evidence/Performance/r14/sensitivity.log) gave +9.26% to +12.22%. |

**P1 CTO-29 · A tied reset revives expired usage.** After the 80% session expired, the 32% weekly reading showed 68% left. Invalidate the export or remove the cache. Replay the same capture and percentages with only the session reset moved forward two hours. All four interrupted ties showed 20% left through two reopens and a restored original export. Intact controls kept 68%. UsageMonitorEngine.swift:395–397,424–425 compares only IDs and amounts. Compare absolute reset dates too.

### V2 extension

**P1 CTO-28 · Upgrade residual.** R13 stores reopened and refreshed unchanged at 68% left. After interruption, a tied weekly change from 32% to 74% produced 26% left through two reopens in 8/48 trials. All 48 native R14 controls passed. Engine:427–433,722–736 leaves peak-only history unchanged on equal captures. Backfill from a matching trusted cache or withhold ambiguous ties.

Twelve sample encodings preserved common fields in both directions. Product boundaries were unchanged. The [matched ad hoc bundle](Evidence/r14/package.log) and executable still specify macOS 14.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/4 | 18/20 | Replay omits reset dates. |
| Scalability | 4/5/3/5 | 17/20 | One workload exceeds budget. |
| Platform and dependency compatibility | 4/3/4/4 | 15/20 | One arm64 host. |
| Migration and recovery | 4/5/4/4 | 17/20 | Legacy ties remain ambiguous. |
| Documentation and release process | 5/5/4/0 | 14/20 | Matched 225 distinct passes per [supplied suite](Evidence/r14/). Distribution unverified. |

R13 limits and the unexplained CLI interruption carry forward. Threshold 95. Phase 8 reserved.

## Round 15

**8cf78de · Blocked · VERIFICATION INCOMPLETE · 81 → 81/100.** Reviewed 86c73a2..8cf78de and tested the [matched debug core](Evidence/Performance/r15/identity.log) offline. Both R14 reproductions cleared. A separate upgrade defect remains.

| ID | Status | Independent evidence |
|---|---|---|
| ST-74 | Verified | CTO-28 and CTO-29 cleared across 576 cases written by R13, R14 and R15. Reset-only, weekly, combined and older conflicts never displaced confirmed values. Unpaired legacy ties waited for a newer capture. |
| ST-79 | Verified | With paired files, expiry before or after first read left 68% weekly remaining through unchanged refresh and two reopens. All 96 fractional reset cases passed. |
| ST-69 | Verified | 180 delayed polls with rejected pin, rename or folder changes preserved the independent rename and order byte-for-byte. Newer readings survived two reopens. |
| ST-83 | Verified | R15 removed disputed Starter subtitles from R14 conflicts in memory and on disk. All 36 offscreen checks passed, including privacy and confirmed Power controls. |
| ST-80 | Verified | Across 30 synthetic Muse cases, 18 superseded or tied inactive records became retryable. Twelve newer inactive records remained authoritative. Reactivation survived two reopens. |
| ST-76 | Partial | CTO-30 below. All 48 native R15 repair controls passed. |
| ST-77 | Open | I checked 117,504 observations in 4,896 stores. [Warm debug refresh](Evidence/Performance/r15/comparison.log) at 12 × 24 recovered to +2.52% against R7. At 48 × 144 against R14, +17.16% then +4.24% pooled to +11.74%, exceeding 10%. |

### V2 extension

**P2 CTO-30 · Delayed legacy history hides valid usage.** Open with the original cache readable and history unreadable, then restore matching history before retry or stop. Restoring the two files separately, cache first, also failed. In 32 of 96 legacy trials, 68% left became a persisted waiting state despite identical exports and two reopens. The R14 reader passed all 96. Restoring both while closed worked. A newer capture recovered every case.

UsageMonitorEngine.swift:202,230–232,312–323 forgets validated cache IDs between recovery calls. Revalidate the unchanged disk snapshot when history returns. Keep rejecting unpaired polls.

R13–15 public core clients read 12 new samples each without UI linkage. Older readers retained whole-second resets. The [ad hoc bundle](Evidence/r15/package.log) matched the release executable’s UUID. All inspected deployment targets remain macOS 14.

| Criterion | Marks | Score | Basis |
|---|---|---:|---|
| Architecture and maintainability | 5/4/5/4 | 18/20 | Repair order still matters. |
| Scalability | 4/5/3/5 | 17/20 | Full history exceeded budget. |
| Platform and dependency compatibility | 4/3/4/4 | 15/20 | One arm64 host. |
| Migration and recovery | 4/5/4/4 | 17/20 | Paired upgrades passed. Delayed history failed. |
| Documentation and release process | 5/5/4/0 | 14/20 | Matched 230 distinct passes per [supplied suite](Evidence/r15/). |

[Initial hosted checks](Evidence/r15/ax-first.log) failed 11/40. [Revised fixtures](Evidence/r15/ax.log) passed 44/44. Live providers, assistive technology, minimum OS and distribution remain unverified. Threshold 95. Phase 8 reserved.
