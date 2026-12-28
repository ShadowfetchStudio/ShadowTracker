# Principal engineer review · ShadowTracker 1.3.0 (4)

Alexander Hayes · Independent phase 2 · 27 December 2026 · Original `3dea6f5`

## Executive summary

**Blocked · 46/100 · VERIFICATION INCOMPLETE.** A cancelled edit can replace a working credential. Startup can overwrite unreadable profiles or repeatedly crash on a duplicate cached account. A displayed percentage can belong to a different account. Fix ownership of credentials, refresh results and saved state before optimizing the interface.

## Initial scores and repeatable criteria

| Criterion | /20 | Evidence and gaps |
|---|---:|---|
| Structure and separation of effects | 13 | SwiftPM separates app and core. Sendable probes and pure parsers are useful boundaries. Views write credentials, and three engine paths independently commit probe results. |
| State, errors and recovery | 5 | Per-file atomic writes and explicit health states earn credit. Read failures masquerade as empty stores, write failures disappear and verification mutates committed data. |
| Concurrency, memory and bounded work | 8 | Main-actor publication, weak timer capture, network timeouts and a sample cap help. Overlapping requests, late writes, process waits and repeated full-history encoding remain. Runtime memory is unknown. |
| Account and quota correctness | 7 | Standard parser fixtures, maximum-use selection and even-pace arithmetic work for covered inputs. Wrong-account fallback, false verification, stale headlines and misleading trends undermine decisions. |
| Compiler evidence and testability | 13 | Supplied builds succeeded. Injectable probes, temporary stores and explicit dates help. Discovery still reaches host services in tests. Negative and interleaving cases lack coverage. |

## Scope and evidence

I compared all 35 exported package, source and test files with the original Git blobs. All matched. I traced launch, scan, edit, sign-in, callbacks, five providers, scheduling, persistence, summary, bars and trends, and read all four XCTest files. References below use unique original Swift filenames. **Reproductions are static simulations** unless a supplied render is named.

I inspected the supplied `original-build.log` (release build 19.78 s) and `baseline.log` (isolated debug build 12.79 s, 13 XCTest passes in 0.028 s). Discovery was substituted for isolation. The overview reports a 3.628 ms median for eleven 12-account mock batches. I did not execute the app, tests, builds or benchmark.

## Confirmed defects

### P0 · Data loss or unusable startup

- **PE01 — Profile replacement.** Start with malformed `accounts.json` and one discoverable account. `ProfileStore:33–48` collapses decode failure to an empty list. `UsageMonitorEngine:46–53,65–68,285–291` discovers, replaces the file and schedules polling. Deleting the last account also invites reimport on restart. Preserve invalid bytes, report recovery options, keep empty starts inert and require selection before import.
- **PE02 — Cancel cannot undo Verify.** Edit an existing manual token, enter another value, Verify, then Cancel. `AddEditAccountSheet:52,232,258–263,288–294` writes the replacement under the live UUID before testing it. `UsageMonitorEngine:196–218` also commits cache, history and possibly email. Verify in temporary state. Commit only on acceptance, check storage results and preserve the old connection on failure.
- **PE03 — Persistent launch trap.** Duplicate a valid account entry in the snapshot cache. `UsageHistoryStore:32–39` uses a dictionary initializer requiring unique keys during `UsageMonitorEngine:54`. Every launch traps before recovery. Reject or reconcile duplicate records deterministically and isolate the bad cache.

### P1 · Incorrect results or major failures

- **PE04 — Credential substitution.** Remove selected B from an Antigravity file containing A. `AntigravityProbe:48–49,75–90` falls back to A under B's profile. Muse manual credentials likewise select the default CLI environment (`MuseProbe:32–46,140–153`). Require an exact match and reject unsupported provider/source pairs before any request.
- **PE05 — Provider changes reuse secrets.** Edit a saved Codex manual profile to Claude, leave the token blank and save. `AddEditAccountSheet:106–116,288–294` reuses the same key. `ClaudeProbe:150–153,182–187` builds a Claude request with the Codex secret. Bind credentials to provider and account. Require fresh authorization on provider change.
- **PE06 — Preview affects real accounts.** Pin a demo card with a real pin saved. `PopoverDashboardView:268–296` forwards the demo UUID to `UsageMonitorEngine:259–267`, clearing every real pin. Refresh on a demo card also reaches a real probe (`144–159,383–400`). Keep preview actions and stores isolated. Reject unknown IDs at the engine boundary.
- **PE07 — Overlapping and obsolete work.** Hold a poll, force another on wake, then delete the account before completion. `UsageMonitorEngine:96–141,242–257` bypasses its busy flag and rewrites deleted cache/history after suspension. Saving Enabled off still fetches once (`144–148,173–177`). A late OAuth refresh can even recreate a deleted secret (`OAuthManager:375–397`). Share one request per account, cancel invalidated work and check current identity, revision and enabled state before every write.
- **PE08 — False quota and verification.** Codex accepts `{}` as OK. Failed remote lookup with three recent session files yields 24% used. `CodexProbe:147–152,216–226,252–265`, `UsageSnapshot:85–89` and `UsageMonitorEngine:220–230,308–332` treat local activity as verified and admit it or old cache into the headline. Require validated live quota and freshness. Separate activity, authentication and unavailable quota.
- **PE09 — Lost sign-in result.** Complete a valid callback before the browser-opening step returns (`OAuthManager:113–114`). `LoopbackCallbackServer:105–138` discards the result without a waiter, then reports cancellation. Retain one terminal result until consumed. Reject duplicate query fields safely before constructing the dictionary at lines 171–174.
- **PE10 — Save failure breaks removal.** Deny the profile write while allowing secret deletion. `UsageMonitorEngine:242–256,294–296` removes the secret first and ignores persistence failure. Restart restores a disconnected profile. Persist removal first, surface failures and retry any outstanding secret cleanup.

### P2 · Moderate

- **PE11 — Write amplification.** Twelve successful profiles cause twelve synchronous whole-history saves on the main actor (`UsageMonitorEngine:6,127–141`, `UsageHistoryStore:68–105`). At fixed series length, encoding work grows quadratically with account count. Collect mutations and flush one ordered snapshot off the UI actor.
- **PE12 — Trend loses its time scale.** At one-minute cadence, unchanged usage continually replaces the last timestamp. Changes of one point per minute leave only 143 minutes between the oldest and newest of 144 retained samples. `UsageHistoryStore:75–92` and `SparklineView:67–79` then space samples by index. Use fixed time buckets and timestamp positions over 48 hours.
- **PE13 — Remaining mode reverses the bar.** In [many-light](Evidence/baseline/many-light.png), 33% left fills 67% of the track. [Demo dark](Evidence/baseline/demo-dark.png) shows 14% left with 86% fill. `PaceBarView:18–24,64–82` switches only text. Derive text, fill and reference tick from the same selected unit.

## Potential concerns

`ProviderProbe:123–150` waits for process exit before draining either pipe. A verbose CLI could block until timeout. Test bounded concurrent reads, cancellation and child cleanup. The wake observer token is discarded (`StatusBarController:82–92`). Check repeated controller lifetimes before claiming a leak.

## P4 options

Consider extracting shared probe transport only if fixture tests demonstrate consistent failure classification across providers. Retain pure parsers. A larger rewrite earns no credit by itself.

## Required retest and release decision

1. Replay PE01–PE10 with fake discovery, credentials, HTTP, CLI, clocks and suspended probes. Assert zero unsolicited calls, unchanged bytes on cancel or denial, one active request per account, no late writes and correct restart state. The original fake-home test still permits host lookup (`MultiAccountStoreTests:42–79`, `AccountDiscovery:38,59,96`).
2. Repeat PE11 with eleven identical 12-account batches. Require one history flush per successful batch and median ≤3.9908 ms. Measure peak memory separately. Replay 48 hours of steady, changing and gapped samples. Check both percentage modes at 0, 33 and 100% in both appearances.
3. Rebuild debug, release and the native bundle. Run all tests with strict concurrency diagnostics and exercise cancellation under sanitizers. Cold launch, idle CPU, energy, memory, supported OS and device coverage, live providers, keyboard, VoiceOver, signing and notarization remain unverified here.

**Withhold release.** Require demonstrated fixes, independent retest, the 95/100 role threshold and all board gates.

## Round one challenge

**CTO-05 · Measure concurrency at the HTTP boundary.** Coalescing engine polls alone cannot establish one active request per account. At `3dea6f5`, one call from `UsageMonitorEngine.swift:112–118` can start overlapping Grok billing and reset requests via `async let` (`GrokProbe.swift:23–26,123–132,142–151`). In a fake transport, hold billing open and assert that resets wait, then release billing and verify both results. Repeat during wake and manual refresh, counting peak HTTP requests per account. Serialize these calls to meet the stated limit. This is a static finding. The transport test remains pending.

## Round 2 · 4e7d451

**76/100, up from 46. Blocked · VERIFICATION INCOMPLETE.** The candidate materially improves setup and refresh. Wrong-account readings and failed cleanup still block release. This assessment excludes later edits to Settings and core.

| Same criterion | Initial → Round 2 | Basis |
|---|---:|---|
| Structure and separation of effects | 13 → 17 | Draft, connection, transport and presentation now have distinct owners. Setup and discovery still disagree on equivalent sources. |
| State, errors and recovery | 5 → 14 | Corrupt profiles survive, duplicate cache rows load, retired keys have a retry journal. Failed draft rollback bypasses it. |
| Concurrency, memory and bounded work | 8 → 15 | Saved polls share work, Grok calls are sequential and history flushes once. Draft probes bypass that queue. Disk writes remain synchronous on the main actor (`UsageMonitorEngine:199–217,286–307`). |
| Account and quota correctness | 7 → 13 | Current-window selection, time buckets and bar direction improved. Identity loss and invalid percentages remain reproducible. |
| Compiler evidence and testability | 13 → 17 | Four passing configurations and useful test doubles. Missing low-level storage failure injection, native sign-in lifecycle and minimum-toolchain evidence. |

### Assigned verification

Line numbers refer to candidate Swift basenames and [debug.log](Evidence/gate/debug.log).

| ID | Result | Evidence and limits |
|---|---|---|
| ST-09 | **Partial** | Explicit missing and duplicate keys fail closed (`AntigravityProbe:78–103`, log 194, 200, 214). An ID-only array can still switch accounts in folder mode, detailed below. Count requests on removal, reorder and ambiguity for both file formats. |
| ST-10 | **Verified** | For the reported manual-token fallback, `MuseProbe:9–28` selects authenticated HTTP or stops. The scoped transport required the fixture credential and returned 25% (`ProviderSafetyTests:111–126,246–256`, log 202). Separately test a fake default CLI against an explicit home and a restored file source. The latter checks its key only after execution (`MuseProbe:37–45,63–67,92–97`). |
| ST-11 | **Partial** | Provider choices, blank fields and one primary action are covered (`AccountSetupDraft:62–98,112–147`, log 28–38, [Add](Evidence/candidate/add-light.png)). The sheet retains the editor (`StatusBarController:317–357`). A nonempty saved key alone still produces “Your browser session is stored in Keychain” (`AddEditAccountSheet:255–258`). Test missing items and browser close with the draft intact. |
| ST-12 | **Partial** | One task verifies before persistence and checks cancellation again after writing (`AccountSignInView:163–189`, `AccountConnection:92–131`). Cancellation, deletion and one accepted write passed (log 11, 15, 21–23). Failed compensation leaves a secret behind. Repeat cancel and close at each suspension through restart. |
| ST-13 | **Partial** | Add requires item-not-found, renewal only updates the matching item and a denied draft write blocks activation (`KeychainHelper:50–93`, `OAuthManager:379–386`, log 17–19). The fake vault returns a Boolean. Separate add, update and renewal failures, explicit data-protection selection and migration remain unproven. |
| ST-14 | **Verified** | Restricted Claude sign-in and renewal are withheld. Discovery and polling use only the local export (`AccountDiscovery:42–54`, `ClaudeProbe:13–50`, `OAuthManager:66–76,345–365`). Legacy, manual, browser, helper and expiry fixtures passed (log 13, 32, 52, 183–189). This finding covers removal of the restricted path. Live setup remains unverified. |

### Newly confirmed cases

I ran these synthetic checks in memory and repeated them using the core sources read directly from Git at `4e7d451` after the checkout changed. Both runs agreed. No real service or Keychain was used.

- **P1 PE14 · Antigravity identity loss.** Parse a lone array entry with ID A and no email, then replace it with B. The returned selector was nil and the next parse accepted B. Passing A explicitly rejected B. Array entries discard their ID when building the result (`AntigravityProbe:52–55,83–84,94–103`). Persist a stable selector independently of display email.
- **P1 PE15 · Cancelled setup strands a credential.** Cancel during a successful fake write and deny removal. One item remained after one removal attempt, with zero profiles and no pending cleanup. `AccountConnection:114–130` throws, but `AccountSignInView:184–188` suppresses the cancelled task’s failure. Journal staged keys and retry unreferenced items across restart.
- **P1 PE16 · Invalid quota becomes available capacity.** Codex primary `used_percent = -1` produced a current 100% remaining window. `CodexProbe:123–134` passes it to `UsageSnapshot:45` for clamping before `QuotaPresentation:12–14` validates it. Reject invalid measurements before conversion.
- **P1 PE17 · Duplicate Muse polling.** A saved folder and a differently named Custom Muse CLI draft with that same folder and automatic executable passed validation. Both resolve to the same command and home (`MuseProbe:31–67`). `AccountDiscovery:134–148` treats them as distinct and the engine coalesces by UUID. Normalize the effective source and count actual invocations after import and restart. I verified the duplicate acceptance, not a live process count.

### Coverage, regressions and decision

I reviewed the diff from `3dea6f5`, all 22 candidate renders and supplied gate evidence. I independently reran 32 offline setup, provider, Grok and status-line tests with `swift test --skip-build`. All passed. The Grok objection is resolved for the held transport fixture, with peak one per account and two overall (`ProviderSafetyGrokTests:31–60`, log 178). Remaining bars agree with 33% and 88% in both Many renders. Used-mode renders and actual VoiceOver remain pending.

The supplied debug, release, thread and address logs report 86 passes each at lines 226, 230, 236 and 236. The earlier cache-message failure (`round2.log:96–97`) passed on retest (debug 112). Offscreen AX passed 40 checks (`ax.log:209`). Ad hoc verification succeeded and simulated signing denial exited 9 without a bundle (`package.log:21–27,45`).

The eleven-refresh median was 0.822 ms (`render.log:1`, gate 3.9908 ms), with one history write in the batch test (debug 68). I verified unchanged core since `387a063` and recalculated the [matched measurements](Evidence/Performance/README.md). At 12 accounts, median refresh fell from 7.913 to 1.200 ms. Reopening rose from 0.594 to 0.661 ms and peak process RSS from 7.57 to 8.45 MiB. These are warm engine measurements.

**Confidence is high for the reproduced core cases and moderate for integration.** Withhold release pending the P1 fixes, regression tests, native permission and restart checks, provider journeys, supported systems, cold launch and energy measurements, accessibility, identity signing and notarization.

## Round 3

**86/100 · Blocked · VERIFICATION INCOMPLETE.** I compared `544ba1d` with `4e7d451`, excluding subsequent working edits. Restored Muse aliases still poll twice. The editor can still claim a missing session exists.

| Same criterion | R2 → R3 /20 | Evidence |
|---|---:|---|
| Structure and separation of effects | 17 → 18 | Injectable vault operations isolate failure paths. Source matching still stops at setup and discovery. |
| State, errors and recovery | 14 → 17 | Staged cleanup survives denial and restart. Restored maps merge before writing. Session text still assumes success. |
| Concurrency, memory and bounded work | 15 → 16 | Saved polls and drafts serialize per UUID. Duplicate sources bypass this. Main-actor flushes remain synchronous (`UsageMonitorEngine:318–335`). |
| Account and quota correctness | 13 → 17 | PE14 and PE16 reproduced cases now pass. Invalid provider measurements fail before conversion (debug 287–301). PE17 persists. |
| Compiler evidence and testability | 17 → 18 | Four passing configurations and useful denial tests. CLI resolution required a test substitution. Minimum toolchain remains untested. |

### Assigned findings

Numbers refer to [debug.log](Evidence/verdict/debug.log) and candidate Swift basenames. My additional simulations used Git sources, a local HTTP fixture, fake credentials and substituted Muse executable lookup and process calls.

| ID | Result | Evidence |
|---|---|---|
| ST-09 | Verified | ID-only A survived restart and rejected B (289). Across eight array and keyed fixtures, missing or ambiguous B made zero requests. Both orders fetched only B with 25% and 50% used (`AntigravityProbe:80–105`). |
| ST-10 | Verified | Manual Muse used one scoped HTTP request, 25% used and zero CLI starts (264, `MuseProbe:9–28`). Separately, a legacy file ran once against its parent before rejecting a mismatched key (37–45, 92–97). Reject unsupported files before launch. |
| ST-11 | Partial | Choices and draft routing pass (46, windows 13–31). With a provider-shaped key and no item, both browser and reconnection flags were false. `AddEditAccountSheet:254–267` still asserts storage. Use neutral wording until verified. |
| ST-12 | Verified | Cancelling held OAuth verification produced zero writes or removals and preserved the prior connection on reopen. Acceptance wrote once and retired only the prior key. PE15 denied rollback now journals and retries (340–348, `ProfileStore:107–158`). |
| ST-13 | Verified | Injected add, update and renewal denials prevent activation. Only missing items reach Add. Late rotation checks ownership (25, 90–96, 335, `KeychainHelper:66–111`). |
| ST-14 | Verified | Local Claude export only. Browser, manual, legacy and renewal paths remain withheld (21, 40, 247–251, `OAuthManager:69,351`). |
| ST-47 | Partial | Blank executable aliases fail setup and merge (329). I restored folder A, CLI A and sibling B. On each of two opens, one refresh started A twice and B once. Explicitly naming the same default binary also passed setup. Normalize executable and home at commit and restore, preserving profiles while preventing duplicate work (`AccountDiscovery:134–154`, `UsageMonitorEngine:75,229–235,540–551`). |

### Coverage and gates

I reran 74 offline tests successfully. The Grok challenge, rapid resume, reconnection and batch flush passed (167, 211–215, 240). All 26 [renders](Evidence/final/) inspected. Demo and Used agree at 14% left and 86% used in both appearances.

The 11-refresh median passed at 1.212 ms. I checked [matched CSVs](Evidence/Performance/final/) and recalculated 12-account medians with 24 samples. Refresh improved from 10.629 to 2.080 ms, reopen regressed from 0.881 to 1.090 ms and peak RSS rose from 7.72 to 8.71 MiB.

[Supplied logs](Evidence/verdict/) show 134 tests per configuration, AX 40, controls 50 with two false privacy AXPress returns, windows 40 plus rejected misrouting, three isolated launches and ad hoc, denial and relative-path packaging checks. Confidence is high for these core cases and moderate for integration. Keep native sheets, keyboard, VoiceOver, Keychain protection and migration, live providers, supported systems, cold-start comparison, energy, identity signing and notarization mandatory.

## Round 4

**90/100 · Blocked · VERIFICATION INCOMPLETE.** I compared `544ba1d..2ced119`. Production matches `0216307`. The seven original cases pass. A separate wrong-account restore path blocks release.

### New findings

**P1 PE18 · Muse cache ownership (ST-46).** Restore profile B with B’s email only in the Muse file selector, a recent CLI reading for A under the same UUID and two samples. In my simulation both cache formats returned A’s 9% left under B in lowest and pinned modes. The first check rejected the file without launching anything. A’s 53% and 91% samples remained in B’s history after another restart. Adding B’s email to `accountIdentifier` excluded both reading and history.

`UsageRequest:73–89` checks file selectors only for Antigravity. `UsageMonitorEngine:118–160` admits the Muse cache before the status item initializes (`ShadowTrackerApp:19–23`, `StatusBarController:33–39`). Withhold unsupported Muse file readings and trends until ownership is proven. Add both formats and the matching folder control to restart tests.

**P3 PE19 · Empty browser reference.** The extracted editor logic names “Sign In Again” while hiding it and showing “Continue in Browser” (`AddEditAccountSheet:55,187–189,254–258`). Use the visible action’s name.

### Assigned verification

Numbers refer to [debug.log](Evidence/close/debug.log). Simulations used the matching debug archive, temporary stores and fake providers.

| ID | Result | Evidence |
|---|---|---|
| ST-09 | Verified | Eight array and keyed cases. Missing and ambiguous B sent zero requests. Both orders returned only B’s 25% and 50% used. Selector cache tests passed (237, 249, 312). |
| ST-10 | Verified | Manual Muse made one intercepted HTTP call and no CLI lookup. Restored file sources stopped before launch (`MuseProbe:19–39`, 243, 287). PE18 concerns cached data. |
| ST-11 | Verified | A valid key name without an item produced neutral missing-or-expired advice in extracted help (267). Add has one browser action. Routing doubles retain drafts (35, windows 13–31). |
| ST-12 | Verified | Cancellation, accepted save, rollback retry and queued reconnect invalidation passed (8–20, 217, 377–385). |
| ST-13 | Verified | Injected denial stopped activation. Only item-not-found reached Add. Rejected renewal never added (14, 79–85). My captured queries included accessibility attributes on save and omitted explicit data-protection store selection (`KeychainHelper:67–109`). Apple migration remains unverified. |
| ST-14 | Verified | Claude still rejects restricted paths and uses only the local export (10, 29, 270–274). |
| ST-47 | Verified | Twelve fake CLI batches across both profile orders, two opens and automatic, explicit-default and symlink variants produced exactly 12 Work and 12 sibling starts. Duplicate reactivation failed. Setup and merge passed (119–121). |

### Scores and coverage

| Criterion | R3 → R4 /20 | Reason |
|---|---:|---|
| Structure and separation of effects | 18 → 19 | Executable resolution is injectable. Cache eligibility still differs from probe eligibility. |
| State, errors and recovery | 17 → 18 | Retry deadlines and interrupted saves survive restart. PE19 remains. |
| Concurrency, memory and bounded work | 16 → 18 | Duplicate work and queued cancellation fixed. Startup and memory costs rose. |
| Account and quota correctness | 17 → 16 | PE18 can misattribute both headline and trend. |
| Compiler evidence and testability | 18 → 19 | Deterministic pipe fixture and stronger provider tests. Minimum compiler pending. |

**19 + 18 + 18 + 16 + 19 = 90/100.** I reran 103 offline tests successfully, including the corrected provider-bound fixture and pipe handshake ([prior failures](Evidence/qualify/), debug 57, 184). [Supplied logs](Evidence/close/) show 155 passes per configuration. Two privacy presses still returned false.

I verified [timing checksums and medians](Evidence/Performance/close/). With 48 accounts and 144 samples, construction and reopening regressed in all six pairs against Round 3, by 2.041 and 1.189 ms respectively. Peak RSS rose 1.11 MiB and refresh rose 1.9%. Keep native sign-in, Keychain protection and migration, supported systems, live providers, assistive use, energy and distribution signing and notarization open.

## Round 5

**91/100 · Blocked · VERIFICATION INCOMPLETE.** I compared `2ced119..9332820` and checked the debug archive against the [recorded hash](Evidence/Performance/finish/run.log). All three assigned cases pass. A separate recovery failure can still misattribute quota.

### P1 PE20 · ST-46 residual on failed profile save

In my offline simulation, Work was a supported Muse folder without a saved email. With an unreadable cache, a mock poll reported Work at 42% used. I prevented the owner update by making `accounts.json` unreadable after startup or corrupting the cleanup journal. Both produced a save warning. After stopping, I restored access and supplied Personal’s same-UUID cache at 95% used. **Both cache formats showed 5% left under Work through two reopens and rejected the next genuine Work fixture.** With a successful save, the engine withheld Personal, retained Work’s 42% sample and returned 58% left on refresh.

`UsageMonitorEngine:430–443` ignores the result of `persist(updated)`. History records Work’s identity, but startup admits Personal before reconciling that tag (118–160), then trusts Personal on the next poll (388–396). Withhold conflicting readings until ownership is reconciled, retry the failed save and add both fault cases beside `ReadingRecoveryTests:357–384`.

### Assigned verification

| ID | Result | Evidence |
|---|---|---|
| ST-63 | Verified | I exercised extracted editor logic with recording buttons across 84 states. Three empty-key guidance failures became zero. Empty references enable Continue in Browser, older nonempty references offer Sign In Again and provider-shaped keys retain neutral advice. Invalid, changed, saving and preview states blocked dispatch. Drafts survived simulated dismissal (`AddEditAccountSheet:138,167–169,187–189,254–270,308–314`, [routing](Evidence/finish/windows.log) 17–23). |
| ST-64 | Verified | I replayed PE18 in both schemas and headline modes before and after rejection through two reopens. No unsupported quota, visible samples or CLI starts. The supported folder worked on each open. Reconnecting retained only the new 30% sample (`AccountProfile:91–97`, [debug](Evidence/finish/debug.log) 362). |
| ST-47 | Verified | Twelve batches with both profile orders, automatic, explicit-default and symlink aliases produced one fake CLI start per effective home per batch. Duplicate reactivation failed and the sibling remained active (debug 125–127). |

### Scores and limits

| Criterion | R4 → R5 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Shared source eligibility covers restore and polling. Ownership still spans separate stores. |
| State, errors and recovery | 18 → 18 | Corrected browser advice and preserved quota during waits. Failed owner saves still undermine recovery. |
| Concurrency, memory and bounded work | 18 → 18 | Alias counts hold. Timing evidence remains mixed. |
| Account and quota correctness | 16 → 17 | PE18 closed. PE20 limits credit. |
| Compiler evidence and testability | 19 → 19 | Four passing configurations. Native editor and minimum compiler checks remain open. |

**19 + 18 + 18 + 17 + 19 = 91/100.** I reran 120 offline tests successfully. [Supplied logs](Evidence/finish/) show 172 passes per configuration, 37 retry, 15 discovery and 16 packaging race checks. The [render run](Evidence/finish/render.log) exceeded 3.9908 ms at 4.414 ms. My three engine-only repeats gave 0.784–0.857 ms. I verified [paired timings](Evidence/Performance/finish/) showing at most 2.7% median refresh regression against Round 4. Keep live providers, Keychain migration, native keyboard and VoiceOver, supported systems, energy, signing and notarization open.

## Round 6

**92/100 · Blocked · VERIFICATION INCOMPLETE.** I reviewed `9332820..efd775d`, built an isolated export and passed 130 selected offline tests. All added probes, credentials and stores below were simulated. One P1 still allows a wrong-account headline.

### Assigned verification

| ID | Result | Evidence |
|---|---|---|
| ST-46 | Partial | PE20 passed 64/64 combinations of Muse percentage or Codex balance, both cache formats, both headlines, repair before or after stop, and normal, denied, damaged profile or damaged journal writes. Through two reopens, the saved owner, paused sibling, chart and next poll agreed. Changing the folder exposed PE21. |
| ST-68 | Verified | All 11 engine and connection checks passed. Moving before rename, during verification or during a simulated credential write preserved the UUID, edited label and new order after restart. Rename, pause, deletion and source conflicts blocked stale saves. Cancellation and a late conflict rolled back the staged item. Denial saved nothing. The form, probe and commit share `matchesEditor` (`AccountProfile:91–96`, `AddEditAccountSheet:32–38`, `UsageMonitorEngine:547–550`, `AccountConnection:45–54,93–98,119–129`). |

### P1 PE21 · A pending identity follows a replacement folder

Start with an unreadable cache and open Work without a saved email. Independently replace the stored folder and label with Personal under the same UUID and provider, leaving its email unset. Let the open engine poll Work, stop and restore Work’s 42%-used cache. **All 16 cases silently saved Work’s email on Personal, showed 58% left on both opens and rejected the genuine Personal fixture.** I crossed both providers, cache formats and headline modes with replacement before the poll or during journal repair. All 32 controls passed with a rename alone or a known Personal email. Even without a restored cache, Muse showed Work’s 42% trend and rejected Personal.

`ProfileStore:233–248` correctly rejects a changed source. The fallback drops that source (`UsageSnapshot:161–176`). On restart `UsageMonitorEngine:129–158,165–181,221–228` applies it to the replacement before admitting readings. Persist a nonsecret source binding and quarantine conflicting readings and history until the current source verifies. Cover both restart paths above.

### P2 PE22 · The next pin can undo a repaired profile

An independent rename and reorder survived binding on disk. Pinning the original row in the still-open engine immediately restored the old name and order. A second run also erased an independently saved email. The engine retains its stale list after the merge, and the next save checks only count, provider and source (`UsageMonitorEngine:142–147,768–773,812–829`, `ProfileStore:167–178`). Merge the committed metadata into memory or reject a stale write. Assert the repaired values after pinning and reopening.

### Scores and limits

| Criterion | R5 → R6 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Shared editor comparison is precise. The fallback still loses source context. |
| State, errors and recovery | 18 → 18 | Journal retry works. PE22 can reverse a repair. |
| Concurrency, memory and bounded work | 18 → 18 | Interleavings passed. Full-history refresh and peak memory varied. |
| Account and quota correctness | 17 → 18 | PE20 passed for a stable source, including balance-only readings. PE21 blocks release. |
| Compiler evidence and testability | 19 → 19 | Independent debug run and four supplied configurations. Minimum toolchain pending. |

**19 + 18 + 18 + 18 + 19 = 92/100.** [Supplied logs](Evidence/r6/) show 182 passes each in debug, release, ASan and TSan. The [11-run median](Evidence/r6/render.log) was 1.620 ms against 3.9908 ms. I recomputed [paired medians](Evidence/Performance/r6/) against Round 5. At 12 accounts and 144 samples refresh rose 14.7% initially and 0.7–3.6% on three repeats. No speed gain established.

I carry forward ST-09–14, ST-47 and ST-63–64 only for the prior offline provider, rollback, alias, browser guidance and unsupported-cache cases. Live provider journeys, Keychain migration and protection, native keyboard and VoiceOver, supported systems, cold launch, energy, signing and notarization remain open.

## Round 7

**93/100 · Blocked · VERIFICATION INCOMPLETE.** I reviewed `efd775d..4c8e2c8` and linked isolated Swift fixtures to the [hash-checked debug core](Evidence/r7/windows.log). All probes, credentials and file repairs were simulated.

| ID | Result | Evidence |
|---|---|---|
| ST-46 | Partial | PE21 passed 288 replacements with pending ownership, including older records, missing or known email, absent or competing cache entries, both formats and headlines, a failed poll and two restarts. Another 48 missing, damaged, empty or partial list cases and six removals passed. PE24 fails after ownership commits. |
| ST-69 | Partial | PE22 passed 140 conflicts covering pin, move, rename, delete and credential replacement. Repaired labels, order and both account and sibling emails survived byte-for-byte. Fresh pins and 12 same-engine reorder saves passed. PE23 still alters another account’s readings. |
| ST-71 | Verified | Two batches per size produced 38 and 146 Combine notifications at 12 and 48 accounts, down from 50 and 194. Each made one call per row and one history save. Two active waits produced zero events. The first eligible refresh emitted six, then five on repeat, preserving the second wait (`UsageMonitorEngine:524`). |

### P1 PE23 · A rejected connection change erases a sibling’s newer sample

After Work bound and the cache recovered, I independently repaired a paused sibling’s email, changed its cached usage from 7% to 61% and appended 61 to its chart. A stale Work folder or token replacement correctly reported a conflict and preserved the profile file. **All six replacements reopened with 7% and only the 7% point.** All six pin and rename controls preserved 61% and both points. Staged tokens rolled back.

`UsageMonitorEngine:736–750` writes both whole stores before `ProfileStore:174–180` checks the list, then restores stale memory. Check the expected list before touching readings, serialize that check with the commit and preserve unrelated disk entries on rollback. Assert all three files through restart.

### P1 PE24 · A later profile restore can still transfer Work’s quota

Bind Work during a cache failure, directly or after journal repair. Once the pending record clears, restore Personal’s folder under the same UUID and provider without an email. With Work’s cached 42%, **24/24 cases showed 58% left twice and rejected Personal’s next poll**. All 48 known-email or still-pending controls passed. Restoring only the profile list and leaving the engine’s own cache reproduced this in 12/12 cases, including an $8 credit-only balance.

Only pending identities trigger source checks (`UsageMonitorEngine:119–128,164–167,188–206`). The next poll trusts the admitted cache email (490–497). Keep source evidence with cached readings after binding and withhold conflicting quota and trends until verification. Test both restoration orders.

### Scores and limits

| Criterion | R6 → R7 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Profile comparison is centralized. The reading rollback remains separate. |
| State, errors and recovery | 18 → 18 | Metadata conflicts preserve profiles. PE23 loses history. |
| Concurrency, memory and bounded work | 18 → 19 | Fewer publications and one flush per batch. Median peak RSS rose 0.09–0.23 MiB. |
| Account and quota correctness | 18 → 18 | Pending replacements pass. PE24 blocks release. |
| Compiler evidence and testability | 19 → 19 | [Supplied runs](Evidence/r7/) passed 188 tests each in debug, release, ASan and TSan. Minimum compiler pending. |

**19 + 18 + 19 + 18 + 19 = 93/100.** I verified the [performance checksums and paired medians](Evidence/Performance/r7/). Refresh changed by −4% to +2% against Round 6. The [11-run median](Evidence/r7/render.log) was 1.349 ms against 3.9908 ms.

Carry forward ST-09–14, ST-47, ST-63–64 and ST-68 within prior offline provider, credential rollback, alias, editor and cache eligibility coverage. Live providers, Keychain protection and migration, keyboard and VoiceOver, supported systems, cold launch, energy, signing and notarization remain open.

## Round 8

**93/100 · Unchanged · Blocked · VERIFICATION INCOMPLETE.** I compared `4c8e2c8..306b2da`, replayed the Round 7 simulations against the [hash-checked core](Evidence/r8/windows.log) and ran 94 selected tests in an isolated build. All 94 passed. An upgrade can still assign another folder’s quota to an account.

| ID | Result | Evidence |
|---|---|---|
| ST-46 | Partial | All 36 profile-only trials with the new writer passed, including balances. So did 288 pending-owner replacements, 48 interrupted list repairs and six removals. The missing-cache, shared-email pending record and Cockpit selector tests passed. PE24 remains reproducible with older caches. |
| ST-69 | Verified | All 140 stale metadata cases preserved the profile bytes, including independent sibling email repairs. Fresh pins and 12 reorder saves succeeded. The separate reading loss is resolved in the ST-74 tests below. |
| ST-74 | Verified | All six PE23 failures and six controls now keep the sibling’s 61% reading and both 7% and 61% points. In 60 additional folder, token, browser, pin and rename trials across both formats, 30 rejected changes preserved all three files byte-for-byte through stop. All 30 accepted changes also preserved the sibling through two reopens. Mock credential rollback, late commit failure and an unfinished batch passed. |

### P1 PE24 · An older cache still overrides a replacement folder

I built the actual `4c8e2c8` core, let Work bind directly or after journal repair, then restored only the profile list. Personal used another folder under the same UUID without a saved email. **All 12 upgrades showed Work’s 58% left or $8 balance on two opens and rejected Personal’s first successful response.** All 24 known-email or same-folder controls accepted the correct poll. An offline check first reproduced all 12 rejections. The original untagged cache fixtures still failed 24/24 across both formats.

`UsageMonitorEngine:200–207,285–295` admits an older Codex or Muse cache without source evidence. Lines 529–535 then use its email to judge the live response. Withhold ambiguous readings and trends until the current folder verifies. Add the older writer to the regression test at `ReadingRecoveryTests:844`.

### Scores and limits

| Criterion | R7 → R8 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Stores coordinate profile validation and row replacement. Locks cover this process. |
| State, errors and recovery | 18 → 19 | Reconnect now checks before writing and rolls back from disk bytes (`UsageMonitorEngine:758–786`, `UsageHistoryStore:137–182`). |
| Concurrency, memory and bounded work | 19 → 18 | ST-71 held at 38 and 146 notifications with one history save per batch. Larger runs slowed. |
| Account and quota correctness | 18 → 18 | New source fingerprints work. Legacy adoption still transfers quota. |
| Compiler evidence and testability | 19 → 19 | [Supplied runs](Evidence/r8/) passed 198 tests per configuration. Minimum compiler pending. |

**19 + 19 + 18 + 18 + 19 = 93/100.** I recomputed [seven paired trials](Evidence/Performance/r8/recheck/comparison.log) at 24 samples. Median refresh rose 8.53% at 12 accounts and 11.86% at 48. Reopening rose 12.94% and 16.55%. The separate [11-run median](Evidence/r8/render.log) passed at 0.934 ms against 3.9908 ms.

Carry forward Round 7’s ST-09–14, ST-47, ST-63–64 and ST-68 within prior offline provider, credential, alias, editor and source-eligibility coverage. Live providers, Keychain protection and migration, native keyboard and VoiceOver, supported systems, cold launch, energy, signing and notarization remain open.

## Round 9

**94/100 · Up 1 · Blocked · VERIFICATION INCOMPLETE.** I compared `306b2da..7e5526a`, ran 106 selected tests successfully in a frozen export and linked independent offline simulations to the [hash-checked core](Evidence/r9/ax.log). The stale writes and PE24 upgrade failure passed. Account switching with a missing cache still mixes trends.

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Verified | All 168 two-engine trials preserved the newer sibling reading after accepted or rejected edits, metadata changes or no edit. I checked single and batch refreshes, a held poll, stale refresh, stop, expiry and two restarts. Another 32 source replacements kept all three files byte-identical under stale actions and reopened with 73 → 95. |
| ST-69 | Verified | All 140 stale metadata cases, 12 reorder saves and 60 reconnect and metadata controls passed with paired fixtures. Repaired sibling emails survived. The ST-74 checks cover the delayed write after rejection. |
| ST-46 | Partial | I rebuilt `4c8e2c8`. All 72 direct and offline-first upgrades withheld old quota and accepted the correct poll. Both untagged formats passed 72 further trials. Changing folders passed 80 checks. PE25 remains. |
| ST-76 | Verified | All 80 matching-source and matching-owner trials retained 23 → 95 through two reopens across missing, empty, sibling-only, late and intact caches, both headline modes and online or offline first checks. |

### P1 PE25 · The same folder can represent two owners

Start with no saved email. Poll Work at 23% used, remove its cache entry and return Personal at 95% from the same local connection 30 minutes later. **All 36 missing, empty or sibling-only cases accepted Personal and stored 23 → 95 across two reopens.** The profile file stayed byte-identical. I tested Codex and Muse folders and automatic Codex detection with injected probes. All 12 intact-cache controls rejected the switch. All 48 same-owner controls kept both points.

`AccountProfile:23–33` fingerprints the source. `UsageMonitorEngine:237–252,531–539,575–585` trusts that alone for ordinary history when the cache email disappears. Bind the verified provider and owner to the series as well. Withhold ambiguous points until identity agrees. Retest account changes and matching histories together.

### Scores and limits

| Criterion | R8 → R9 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Shared commit path covers expiry and polling. |
| State, errors and recovery | 19 → 19 | Matching history survives cache loss. Owner recovery remains incomplete. |
| Concurrency, memory and bounded work | 18 → 19 | Stale writes passed. ST-71 retained 38 and 146 notifications and one history save per batch. |
| Account and quota correctness | 18 → 18 | PE24 closed. PE25 blocks release. |
| Compiler evidence and testability | 19 → 19 | [Supplied runs](Evidence/r9/) passed 204 tests per configuration. Minimum compiler pending. |

**19 + 19 + 19 + 18 + 19 = 94/100.** I recomputed the [paired results](Evidence/Performance/r9/comparison.log). At 48 accounts and 24 samples, pooled refresh fell 8.67% versus Round 8 and median peak RSS rose 0.125 MiB. Against Round 7 refresh rose 2.42%, with two of ten trials over budget.

Carry forward Round 8’s offline ST-09–14, ST-47, ST-63–64 and ST-68 provider, credential, alias and editor checks only. Live providers, Keychain migration and protection, keyboard and VoiceOver, supported systems, cold launch, energy, signing and notarization remain open.

## Round 10

**93/100 · Down 1 · Blocked · VERIFICATION INCOMPLETE.** I reviewed `7e5526a..0579243`, ran 111 selected tests successfully in an isolated export and linked offline simulations to the [hash-checked debug core](Evidence/r10/ax.log). Two incorrect results survived two restarts.

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Partial | All 168 stale-engine trials, 32 same-ID replacements and 120 REL23 ordering checks passed, including subsecond captures, rejection and expiry. CX21 passed 60 of 64. See PE26. |
| ST-69 | Partial | All 140 metadata conflicts, 12 reorders, 6 removals and 60 edit or reconnect controls passed. Rejected changes preserved disk state. The successful reconnect still depends on ST-74. |
| ST-46 | Partial | All 96 fresh PE25 controls and 96 upgrades with intact initial cache passed. Old history stayed hidden in 36 history-only restores beside a current cache. Upgrades starting without a cache still fail PE25. |
| ST-76 | Verified | All 192 delayed repairs across four providers kept 23 → 95 and sibling 7 through three reopens, including offline starts, retry, stop and restart. |

### P1 PE25 · First successful check can leave an upgraded profile unnamed

I rebuilt `7e5526a`, polled Work at 23% and removed the cache. On upgrade the unproven trend correctly stayed hidden. A successful Work poll at 42% left all 96 profiles unbound. After a second cache loss, **36/36 switches to Personal stored 42 → 95** across automatic Codex and custom Codex and Muse. All 12 intact-cache switches were rejected and 48 same-owner controls retained 42 → 57. An older `4c8e2c8` upgrade also accepted 24/24 unnamed switches after cache loss.

`UsageMonitorEngine.swift:260–266,581–606,674–679` marks the old series for replacement, skips binding and clears the pending owner. Persist the newly observed identity with the replacement series before clearing the old guard. Test two consecutive cache losses.

### P1 PE26 · A tied export splits the headline and chart

Hold a parsed Claude reply for Other at 24% used. Save 74% independently at the same integer `captured_at`, reconnect Work successfully, then release Other. **All four ties changed 26% left to 76% left** while the chart retained 74% used. Both persisted. `UsageMonitorEngine.swift:522–524,589–594` accepts a tied snapshot but requires a newer chart point. Apply the committed-value tie rule at lines 866–870 before publishing either value. Extend `ProfileConflictTests.swift:560` with this ordering and preserve failed-check reporting.

| Criterion | R9 → R10 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Shared persistence path. Winner selection remains duplicated. |
| State, errors and recovery | 19 → 19 | Delayed repairs passed. Replacement binding remains incomplete. |
| Concurrency, memory and bounded work | 19 → 18 | PE26 and higher measured costs. |
| Account and quota correctness | 18 → 18 | Fresh identities bind. PE25 persists on upgrade. |
| Compiler evidence and testability | 19 → 19 | [Supplied runs](Evidence/r10/) passed 210 tests each in debug, release, ASan and TSan. Minimum compiler pending. |

**19 + 19 + 18 + 18 + 19 = 93/100.** I recomputed the [paired results](Evidence/Performance/r10/comparison.log). Across 42 pairs at 48 accounts and 24 samples versus Round 9, refresh rose 5.90%, reopen rose 8.46% and median peak RSS rose 0.266 MiB. One of seven refresh medians exceeded budget.

Carry forward Round 9’s offline ST-09–14, ST-47, ST-63–64, ST-68 and ST-71 provider, credential, alias, editor and notification checks only. Live providers, Keychain migration and protection, keyboard and VoiceOver, supported systems, cold launch, energy, signing and notarization remain open.

## Round 11

**93/100 → 93/100 · Unchanged · Blocked · VERIFICATION INCOMPLETE.** I reviewed `0579243..1f4a040`, passed 110 selected tests in a frozen export and replayed offline simulations against the [hash-checked debug core](Evidence/r11/ax.log). The original PE25 and PE26 failures passed. Three related cases still block release.

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Partial | All 64 Claude cases passed, including the four reconnect ties I reproduced on Round 10. All 120 ordering, 168 stale-engine and 32 replacement cases passed. PE26 persists after a failed check. |
| ST-69 | Partial | All 140 metadata conflicts, 12 reorders, 6 removals and 60 edit or reconnect controls passed. Successful reconnect still exposes PE26. |
| ST-46 | Partial | Rebuilt `7e5526a`. All 192 upgrades and 96 journal retries bound Work and rejected switches, including the 36 repeated-loss failures. All 24 unnamed `4c8e2c8` switches were rejected. Fresh Cockpit passed 32/32. PE27 affects upgrades. |
| ST-76 | Partial | All 192 original delayed repairs passed. With a newer reading in the same interval, failures fell from 192/192 to zero. All 192 ownership, boundary and expiry controls passed. PE28 affects older and tied readings. |

**P0 PE28 · Repair discards a verified point.** Poll Claude at 23% then 55%, damage the cache and supply 95% captured one second earlier, at the same time, or just across the preceding 20-minute boundary. All 36 parsed-export trials lost 55% on disk and through three reopens, even with the matching cache restored. All 12 newer controls passed. `UsageMonitorEngine.swift:347–364` drops every bucket from the first incoming bucket onward. Merge verified samples by capture time per interval, retaining later buckets and the committed value on ties.

**P1 PE26 · A failed check reopens the timestamp conflict.** After 74% used, inject Claude’s invalid-export state, reconnect a sibling and release 24% at the same time or one second earlier. All 8 conflicts showed 76% left against 74% used through two reopens. All 8 identical or newer controls passed. A single account reproduced the split after cache loss too. At `UsageMonitorEngine.swift:542–546,610–615,882–897` compare against the latest verified chart point when the snapshot is unavailable. Withhold contradictory quota and preserve the failure state.

**P1 PE27 · A reused Cockpit key inherits Work’s chart.** I rebuilt `0579243` and polled Work at 23% under key `Org`. On upgrade all 16 switches bound Personal and retained 23 → 95 through two reopens, including four with Work’s email still cached. All 16 matching controls retained 23 → 57. `UsageMonitorEngine.swift:150–157,250–259,575–581,603–627` accepts the key alone and then relabels its prefix. Check the cached email before binding. Withhold a selector-only trend when ownership is unproven.

CX24 passed 16 offline checks. Restoring Work and using Add Account with a separate Personal folder preserved both histories.

| Criterion | R10 → R11 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Shared merge helper. Snapshot and trend decisions remain separate. |
| State, errors and recovery | 19 → 19 | Binding retries passed. PE28 loses verified samples. |
| Concurrency, memory and bounded work | 18 → 18 | Ordinary ties fixed. PE26 persists. Paired memory measurements pending. |
| Account and quota correctness | 18 → 18 | PE25 closed. PE27 mixes owners. |
| Compiler evidence and testability | 19 → 19 | [Supplied runs](Evidence/r11/) passed 213 tests each in debug, release, ASan and TSan. Minimum compiler pending. |

**19 + 19 + 18 + 18 + 19 = 93/100.** Carry forward Round 10’s offline ST-09–14, ST-47, ST-63–64, ST-68 and ST-71 provider, credential, alias, editor and notification checks only. Live providers, Keychain migration and protection, keyboard and VoiceOver, supported systems, cold launch, energy, signing and notarization remain open.

## Round 12

**93/100 → 94/100 · Up 1 · Blocked · VERIFICATION INCOMPLETE.** I reviewed `1f4a040..c5bc2be`, ran 115 selected tests successfully in a frozen export and replayed offline simulations against the [hash-checked debug core](Evidence/r12/ax.log). PE26–28 passed their original cases. PE29 hides usable quota during ordinary refresh.

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Partial | PE26 passed all 16 interrupted sibling cases and 48 single-account controls. Older or conflicting ties waited, identical and newer captures worked, and a fresh update survived two reopens. All 64 ordinary export, 120 ordering, 168 stale-engine and 32 replacement checks passed. PE29 remains. |
| ST-69 | Partial | All 140 metadata conflicts, 12 reorders, 6 removals and 60 edit controls passed. PE29 hid a sibling reading immediately in 8/8 affected reconnects. Saved edits survived. |
| ST-46 | Verified | PE27 passed 64 upgrades from rebuilt `0579243` and 32 staged through `1f4a040`. A cached Work email preserved Work and rejected Personal. Missing email or only `Org` started a separate trend. Verified through two reopens. Another 32 fresh Cockpit and 96 older upgrade retries passed. |
| ST-76 | Verified | All 36 PE28 replays retained 55%, with 12 newer controls. All 240 repeated outages preserved the middle interval when applicable, including both repair orders, two reopens and a later refresh. All 384 delayed and overlapping repairs and 192 ownership and expiry checks passed. |

### P1 PE29 · Rereading an unchanged Claude export hides the remaining window

Use a two-minute-old export with 85% session usage that reset a minute ago and 30% weekly usage still valid. First refresh shows **70% left**. Refresh again or reopen. The headline disappears and the engine marks the snapshot as waiting for a newer reading. This persisted across two reopens until a newer export arrived.

Round 11 passed 40/40. Round 12 failed all 16 cases where the higher window expired before first poll, whether the session or weekly window expired, across automatic and custom folders and both headline modes. All 24 controls passed.

`UsageMonitorEngine.swift:689–699` records the current window at poll time. Lines 304–308, 406–415 and 600 compare it with the maximum at capture time, treating 30% and 85% as conflicting observations. Record which window supplied the point and compare that window on replay. Retest expiry before and after first poll alongside genuine conflicts.

| Criterion | R11 → R12 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Poll and reload share validation. Window selection still differs. |
| State, errors and recovery | 19 → 19 | Repeated damage and staged upgrades recovered. |
| Concurrency, memory and bounded work | 18 → 19 | Replays preserve later intervals. Merge retains 144 points. Paired memory results pending. |
| Account and quota correctness | 18 → 18 | Owner separation passed. PE29 hides valid quota. |
| Compiler evidence and testability | 19 → 19 | [Supplied runs](Evidence/r12/) passed 218 tests each in debug, release, ASan and TSan. Minimum compiler pending. |

**19 + 19 + 19 + 18 + 19 = 94/100.** Carry forward Round 11’s offline ST-09–14, ST-47, ST-63–64, ST-68 and ST-71 provider, credential, alias, editor and notification checks only. Live providers, Keychain migration and protection, keyboard and VoiceOver, supported systems, cold launch, energy, signing and notarization remain open.

## Round 13

**94/100 → 95/100 · Up 1 · VERIFICATION INCOMPLETE.** I reviewed `c5bc2be..0f08842`, passed 123 selected tests in isolation and linked offline simulations to the [hash-checked debug core](Evidence/r13/ax.log). My offscreen rerun passed 40/40 dashboard checks, including the expired Codex card. ST-82 remains open.

| ID | Result | Evidence |
|---|---|---|
| ST-79 | Verified | Rebuilt Round 12 and reproduced 16/40 PE29 failures. Round 13 passed 40/40. The valid weekly 70% left survived unchanged refresh and two restarts. The new XCTest passed after [six earlier assertions failed](Evidence/r13/reset-before.log). |
| ST-74 | Verified | All 16 interrupted sibling and 48 single-account trials withheld conflicting quota, accepted identical or later readings and recovered after refresh. All 120 ordering and 168 stale-engine controls passed. |
| ST-69 | Verified | Sibling edits improved from 24/40 to 40/40. All 140 conflicts, 12 reorders, 6 removals and 60 edit controls passed. |
| ST-46 | Verified | All 64 upgrades from rebuilt `0579243` and 32 fresh Cockpit controls separated owners through two reopens. |
| ST-76 | Verified | All 48 replays and controls, 384 delayed and overlapping repairs and 240 repeated outages passed. |
| ST-80 | Verified | Interrupted Muse saves improved from 0/24 to 24/24 across browser, CLI and folder fixtures. Two reopens retained 91% used. Retry restored 7% left. Hosted active and inactive controls stayed distinct. |
| ST-81 | Verified | Public and private missing-export cards named the helper and folder. Edit Connection callbacks, corrected files and weekly labels in both percentage modes passed. The offscreen Settings list exposed no rows, so I tested its status function directly. |
| ST-82 | Open | First binding still publishes unchanged histories. At `UsageMonitorEngine.swift:604–606`, guard the nil assignment when the key is absent. Preserve clearing an existing foreign series. |

### V2 extension

1. **Cancellation passed.** All 32 stop, disable, remove and replace cases rejected late replies through two reopens.
2. **Concurrent accounts passed.** In 40 two-ID trials the fast result appeared while its sibling waited. A second caller shared the held request.
3. **Pending writes passed.** All 32 damaged-store trials preserved unreadable bytes, reported failure and recovered both IDs after repair and two reopens.
4. **Reset ordering passed.** All 96 timed trials crossed a reset between reads. Both display modes handled either window expiring first, ties, older and newer exports.
5. **Publication partially passed.** Across 100 unchanged refreshes, invalid snapshots fell from 100 to zero with no history rewrites. First binding still emitted 12 and 48 redundant history updates for 12 and 48 accounts. Both batches saved once.

| Criterion | R12 → R13 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Shared validation handles both reset orders. |
| State, errors and recovery | 19 → 19 | Pending writes and Muse recovery passed. |
| Concurrency, memory and bounded work | 19 → 19 | Cancellation passed. ST-82 persists. [Paired refresh](Evidence/Performance/r13/comparison.log) rose 5.90% at 48 accounts and 24 samples. Three of seven medians exceeded budget. |
| Account and quota correctness | 18 → 19 | PE29 closed. Live providers pending. |
| Compiler evidence and testability | 19 → 19 | [Supplied runs](Evidence/r13/) passed 221 tests per configuration. The [CLI interruption](Evidence/r13/cli-interruption.log) did not recur in seven independent runs. Cause unresolved. |

**19 + 19 + 19 + 19 + 19 = 95/100.** Carry forward Round 12’s offline ST-09–14, ST-47, ST-63–64, ST-68 and ST-71 checks only. Live accounts, Keychain migration, visible layout, keyboard, VoiceOver, minimum compiler, supported systems, cold launch, energy, signing and notarization remain unverified. Phase 8 remains separate.

## Round 14

**95/100 → 94/100 · Down 1 · BLOCKED by PE30.** I reviewed `0f08842..86c73a2`, passed 122 selected tests in isolation and ran offline fixtures against the [hash-checked debug core](Evidence/r14/ax.log). Recovery checks included two reopens.

### P1 PE30 · A changed reset time revives an expired limit

In a local Claude export captured 60 seconds ago, set session usage to 85% with a reset 30 seconds ago and weekly usage to 74% with a future reset. Confirm **26% left**. Refresh once with `{}` or remove the snapshot cache. Replay the same capture and percentages with only the session reset moved into the future. Round 14 shows **15% left** while history stays at 74% used, even after two reopens. Withhold the conflicting reading until a newer export arrives.

Round 13 passed all 96 file trials. Round 14 failed all 16 interrupted ties across either window, pinned and lowest summaries, used and remaining modes. All 80 controls passed, including natural expiry with unchanged data, intact cache, older and newer exports. A later 97% reading recovered correctly.

`UsageMonitorEngine.swift:393–398,423–425` compares IDs and percentages alone. Lines 718–736 replace the snapshot but require a later capture to advance history. Retain reset instants with the latest point and compare them on ties. Test both reset directions alongside unchanged files aging normally.

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Partial | CX29 changed amounts improved from 40/48 to 48/48 single-account trials. PE30 still splits quota and history. |
| ST-69 | Partial | CX29 during sibling reconnect improved from 24/32 to 32/32. PE30 failed 4/16 staged trials. All 40 rename and reconnect controls passed. |
| ST-79 | Verified | All 40 expiry and reread checks passed. Valid weekly quota survived an already expired session. |
| ST-80 | Verified | Parsed inactive Muse fixtures improved from 16/40 to 40/40. All 24 stale or tied plans requested refresh. All 16 newer inactive plans remained authoritative. Retry restored 7% left. The 24 active-cache controls also passed. |
| ST-82 | Verified | First binding removed 12 and 48 redundant publications. Across 64 upgrades from `0579243`, 56 unproven series cleared, eight proven series stayed separate and every sibling retained its point. |
| ST-77 | Partial | I recalculated [encoding](Evidence/Performance/r14/encoding.csv) and [refresh](Evidence/Performance/r14/comparison.log) medians. At 48 accounts × 144 points, encoding fell 13.64% versus R13. At 12 × 24 it rose 17.68%. Refresh at 12 × 24 still exceeded R7 by 10.35%, with four of seven trials over budget. |

### V2 extension

1. **Cancellation passed.** All 32 stop, remove, disable and replace cases suppressed late replies.
2. **Concurrent IDs passed.** All 40 fast results appeared while a sibling waited. The second caller shared that request.
3. **Pending writes passed.** All 32 damaged-store trials preserved unreadable bytes and recovered both IDs after repair.
4. **Reset ordering partially passed.** All 96 timed crossings passed. PE30 exposes changed reset dates at an equal capture time.
5. **Publication passed.** First-batch events fell from 52 to 40 and 196 to 148 with one save each. All 100 unchanged refreshes avoided invalid snapshots and history rewrites.

| Criterion | R13 → R14 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Shared comparison covers refresh and reload. Its window representation omits reset times. |
| State, errors and recovery | 19 → 19 | Muse recovery and both store repair orders passed. |
| Concurrency, memory and bounded work | 19 → 19 | Only 12 of 1,728 points retained window maps. At 48 × 24, refresh fell 7.90% versus R13 and median peak RSS rose from 11.953 to 12.047 MiB. |
| Account and quota correctness | 19 → 18 | PE30 reproduces in single-account and concurrent flows. |
| Compiler evidence and testability | 19 → 19 | R14 read 48 R13 field combinations. R13 read the common fields of 96 R14 combinations. Both preserved file bytes across two reads. [Supplied runs](Evidence/r14/) passed 225 tests each in debug, release, ASan and TSan. |

**19 + 19 + 19 + 18 + 19 = 94/100.** Carry forward unaffected Round 13 offline evidence and limits. Live providers, credentials, visible UI, assistive use, minimum compiler, supported systems, cold launch, energy and distribution remain unverified. Phase 8 remains separate.

## Round 15

**94/100 → 94/100 · BLOCKED by PE31.** I reviewed `86c73a2..8cf78de`, passed 127 selected tests in isolation and ran offline simulations against the [hash-checked debug core](Evidence/r15/ax.log). Recovery checks included two reopens.

### P1 PE31 · Upgrade accepts a conflict already saved by Round 14

Reproduce PE30 on rebuilt `86c73a2` before upgrading. The session reset moves from past to future at the same capture time. Round 14 saves both live limits at 85% and 74% while the latest chart point remains 74%. Open that store in Round 15. **15% left** survives refresh and two restarts beside **74% used**. The upgrade writes both disputed resets into history. All 16 single-account and 16 sibling reconnect cases failed. A newer 97% reading restored agreement.

At `UsageMonitorEngine.swift:312–319`, matching amounts bypass `matchesPeak`. Lines 459–461 then trust the copied reset times. Require peak compatibility alongside any saved amounts before upgrading and when validating already migrated points. Withhold an impossible increase until a newer capture arrives. Preserve legitimate decreases when the former peak expires.

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Partial | Fresh PE30 trials improved from 80/96 to 96/96. All 96 reverse-direction and 96 fractional trials passed. All 160 R13/R14 upgrade controls passed, including missing evidence, interruption, exact replay and newer readings. PE31 remains. |
| ST-69 | Partial | Held sibling reconnects improved from 12/16 to 16/16. All 32 CX29 and 32 consistent upgrade controls passed. Reconnecting a sibling retained PE31. |
| ST-79 | Verified | All 40 first-read and 40 sibling edit trials preserved valid windows. All 64 real clock crossings between earlier builds and R15 passed. |
| ST-83 | Verified | R14 retained 24 disputed Muse tiers. R15 cleared all 24 from dashboard data and disk, including a separate upgrade of 24 previously saved errors. |
| ST-80 | Verified | All 16 genuinely newer inactive plans kept their state and tier. Active retry restored 7% left. All 24 active-cache interruption controls passed. |
| ST-82 | Verified | Zero redundant history publications at first binding for 12 and 48 accounts. One save per batch. Retain R14’s 64 owner separation checks. |
| ST-77 | Partial | I recalculated [matched refresh medians](Evidence/Performance/r15/comparison.log). At 24 points, 12 and 48 accounts rose 2.52% and 7.54% versus R7. At 48 × 144, R15 exceeded R14 by 17.16% initially and 4.24% on repeat. Pooled growth of 11.74% exceeds the 10% limit. |

### V2 extension

Cancellation blocked 32 late replies. All 40 simultaneous account trials shared the delayed request and exposed the fast result. All 32 pending-write repairs passed. The five-second setup missed 39 crossings. An 18-second lead captured all 96 with zero failures. All 100 unchanged refreshes avoided invalid publications and history rewrites.

| Criterion | R14 → R15 /20 | Basis |
|---|---:|---|
| Structure and separation of effects | 19 → 19 | Shared replay checks preserve reset precision. Migration still bypasses peak validation. |
| State, errors and recovery | 19 → 19 | Muse cleanup and both repair orders passed. |
| Concurrency, memory and bounded work | 19 → 19 | Only 12 of 1,728 points kept limit maps. Median peak RSS at 48 × 144 rose from 18.391 to 22.445 MiB. |
| Account and quota correctness | 18 → 18 | PE30 fixed for new captures. PE31 blocks upgrades with existing conflicts. |
| Compiler evidence and testability | 19 → 19 | R15 read 96 R14 field combinations. R14 read common fields of 192 R15 combinations. Two reads preserved bytes. [Supplied runs](Evidence/r15/) passed 230 tests each in debug, release, ASan and TSan. |

**19 + 19 + 19 + 18 + 19 = 94/100.** Below the 95 role gate. Carry forward unaffected R14 evidence and limits. Live providers, credentials, visible UI, VoiceOver, supported systems, minimum compiler, cold launch, energy and distribution remain unverified. Phase 8 remains separate.
