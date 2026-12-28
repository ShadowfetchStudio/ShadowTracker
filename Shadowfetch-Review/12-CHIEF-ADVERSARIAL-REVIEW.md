# ShadowTracker · Independent baseline review

Catherine Blackwood, Chief Adversarial Review Officer · Phase 2 · 27 December 2026

Original `3dea6f52e15929b12e6a5cce02ea5dd8dd383955` · v1.3.0 build 4

## Executive summary

**Initial recommendation — block release. VERIFICATION INCOMPLETE.** A damaged profile file can be replaced on startup. Cancel can leave a changed credential behind. A provider edit can send the previous provider’s credential to a different service. The headline can show a local activity estimate or another account’s balance. These are independent reasons to hold the build. Cross-examination and final verdict are reserved. No peer report or corrected source informed this assessment.

## Initial score · 29/100

Keep these checks and weights for retest. Each check earns 0–5 points. Zero means no demonstrated protection, 1–2 partial implementation, 3–4 demonstrated normal behavior with gaps, 5 verified normal and adverse behavior. Coverage gaps remain open.

| Criterion | Checks and points in order | Score | Basis |
|---|---|---:|---|
| Consent and recovery | Deliberate discovery 0, preview isolation 1, persistence 3, damaged data recovery 0 | 4/20 | Explicit preview and normal round-trip exist. Startup and demo actions bypass consent. |
| Identity and secrets | Source selection 2, credential custody 2, draft isolation 0, authorization recovery 1 | 5/20 | Separate folders, Keychain references and a successful callback path. Identity changes, denial and cancellation break isolation. |
| Quota integrity | Provider parsing 4, verification 0, headline 1, refresh ordering 1 | 6/20 | Positive fixtures across five providers. Success, freshness and request ownership have weak checks. |
| User workflows | Entry 4, comparison 2, error recovery 1, keyboard and assistive access 1 | 8/20 | Clear entry actions in both appearances. Ambiguous meters, generic recovery and gesture-only disclosure. |
| Engineering evidence | Build 3, regression depth 2, workload proof 1, distribution 0 | 6/20 | Release compilation and isolated XCTest log. No adverse lifecycle suite, comparable raw timings or verified distribution artifact. |

## Evidence and limits

I compared all 42 exported files against the Git blobs and all eight evidence PNGs against the scratch renders. All matched. I inspected both appearances of welcome, add, demo and many, the app shell, settings, views, engine, stores, five probes, authentication, packaging and all four XCTest files. I checked the simulated output files and logs. I did not run XCTest, launch the app, access Keychain or contact providers. Reproductions below are **static simulations** unless a render is cited. File references use unique original basenames. Engine denotes `UsageMonitorEngine.swift`.

- `baseline.log:32,74–82` records 13 XCTest passes, 0.028 s elapsed and 13.89 s wall with build. The separate zero-test Swift Testing line adds nothing. Discovery was substituted. In the original, `MultiAccountStoreTests.swift:42–83,103–119` leaves Keychain and executable lookup reachable even with a fake home, and an empty temporary store triggers default discovery. Merging a list into itself misses changed identities. Adding then verifying never counts calls. `OAuthTests.swift:6–32` checks format and one successful callback. The additional callback cases in `callback.log` are absent from the original suite and receive no credit.
- `original-build.log:29–33` records a 19.78 s release build. Its memory figures describe building. `Review.swift:5–35,42–64` times 11 sequential forced batches and hosts static views with inert callbacks. I found 12 matching profile/cache/history IDs, identical 67/12% readings and one sample each. Swapped readings, skipped later batches and write counts could escape detection. The reported 3.628 ms median has no raw series in the reviewed logs. **3.9908 ms** is the provisional 10% ceiling for that exact workload only.

## Confirmed defects

| ID | Reproduction, actual result and cause | Expected behavior and correction |
|---|---|---|
| CB01 P0 | Start with undecodable `accounts.json` and one discoverable account. `ProfileStore.swift:33–48` returns an empty list on failure. Engine:46–51 then replaces the file. Duplicate cached UUIDs also trap at `UsageHistoryStore.swift:32–39` during initialization. | Preserve unreadable bytes, distinguish missing, empty and invalid states, reject duplicate IDs safely and offer recovery before writing. |
| CB02 P0 | Edit an existing manual token, Verify, then Cancel. `AddEditAccountSheet.swift:52,217–235,258–294` and `KeychainHelper.swift:30–53` update the original key before consent. Engine:196–218 writes cache and can update history and the saved identifier. A successful replacement loses the previous secret even if verification fails. | Verify a temporary draft. Commit only on explicit acceptance, check every write, roll back failures and discard late results. |
| CB03 P1 | Start empty or restart after removing the last account. Engine:46–51,65–68,284–291 discovers, saves and schedules polling without selection. Scan also imports everything. `AccountDiscovery.swift:38–59,96` can consult system services. This contradicts the scan-triggered workflow in `README.md:41`. | Require deliberate discovery, preview candidates, then poll only confirmed selections. Preserve an intentionally empty list. |
| CB04 P1 | With a real pin, preview and pin a demo card. Engine:259–268 clears every real pin because the demo UUID matches none. Demo Refresh can invoke a real probe through `PopoverDashboardView.swift:285–296` and Engine:144–159. | Use separate in-memory fixtures, disable live actions and reject demo IDs at the engine boundary. |
| CB05 P1 | Change an existing Codex manual-token profile to Claude without entering a replacement. `AddEditAccountSheet.swift:106–116,288–307` retains the UUID-based key. Engine:173–177 refreshes it. `ClaudeProbe.swift:150–153,182–192` uses that token for Claude. | Bind credentials to provider and account. Require fresh authorization on provider change and invalidate the old cache before polling. |
| CB06 P1 | Remove selected B from an Antigravity file containing A. `AntigravityProbe.swift:75–89` falls back to the first entry. Separately, Muse manual-token selection runs the default CLI at `MuseProbe.swift:32–46,140–153`. Both can report a different account. | Require exact matches, reject unsupported source combinations and stop before transport on mismatch. |
| CB07 P1 | Supply a successful empty JSON object to `CodexProbe.swift:147–152,216–226` or deny remote usage with one recent local session at lines 19–25,231–265. The first verifies empty. The second becomes 8% used and can headline as 92% left. `UsageSnapshot.swift:85–89` and Engine:220–228,308–332 conflate usability with verification. | Separate live quota, activity, unavailable data and authenticated identity. Exclude estimates from quota, history and verification. |
| CB08 P1 | In pinned mode, let A fail while B succeeds. Engine:308–332 silently substitutes B. An old usable cache also qualifies with no age or reset check. `StatusBarController.swift:96–112` displays only the number. | Keep A selected, identify it and show unavailable until fresh. Apply expiry on wake and while open. Enforce one pin on editor saves too. |
| CB09 P1 | Disable and save a profile, or overlap forced refresh with deletion. Engine:96–141,144–177,242–257 polls disabled edits, bypasses the busy guard and accepts late writes after removal. `OAuthManager.swift:391–397` can also save a renewed session after deletion. | Serialize per account across all entry points. Recheck membership, enabled state and revision before every durable effect, including token renewal. |
| CB10 P1 | Complete a callback before the waiter registers. `OAuthManager.swift:113–114` opens first. `LoopbackCallbackServer.swift:105–139,171–196` drops the early result, accepts denial before checking state and has no wait deadline. | Retain one terminal result, validate state first, reject duplicate fields safely, bound waiting and redact denial details. |
| CB11 P1 | Simulate CLI failure with a sensitive marker on stderr. `MuseProbe.swift:56–64` copies it into status, then Engine:129–141 and `UsageHistoryStore.swift:42–49` persist it in JSON. No actual secret exposure was tested. | Map failures to safe messages before presentation or persistence. Test with synthetic markers. |
| CB12 P2 | In both many renders, 33% left has a roughly 67% fill. `PaceBarView.swift:18–24,64–82` switches only text. `AccountCardView.swift:82–85,132–180` gates actions behind a tap gesture. | Align text, fill and pace marker in each mode. Use a labeled, focusable disclosure with expanded state. |
| CB13 P2 | Disable every profile or filter to a provider then remove its last account. `PopoverDashboardView.swift:17–19,42–45,82–83,302–331` calls both states “No AI Accounts Added Yet.” | Reset obsolete filters, distinguish paused accounts and offer Resume. |
| CB14 P2 | A 12-success batch calls full history persistence 12 times on the main actor, by inspection of Engine:127–141 and `UsageHistoryStore.swift:75–105`. Replacing the last timestamp every minute can leave a steady account collecting forever. `SparklineView.swift:67–79` spaces irregular samples equally. | Flush once per batch, retain fixed time buckets and plot by timestamp. |
| CB15 P1 | Simulate signing failure. `Scripts/build-app.sh:67–69` suppresses the ad hoc signing error and prints success. | Fail on signing errors. Verify the exact bundle and keep identity signing and notarization as separate distribution checks. |

## Potential concerns

Measure CLI pipe backpressure and cancellation at `ProviderProbe.swift:123–150`. Check equal Antigravity pool fractions with different resets and the inferred switch from weekly to five hours at `AntigravityProbe.swift:165–174,214–217`. The demo renders partially show Muse in a horizontal scroller. Reachability remains untested.

## P4 options

Offer an explicit last-success time beside retry and a discoverable overflow cue for provider filters.

## Required retest and open gates

1. Retest CB01–CB15 with isolated stores, fake secrets, per-account sentinel readings, a controllable clock and delayed completions. Compare disk and credential state after cancellation, denied writes, migration, deletion and relaunch. Count discovery, process and transport calls from first use through preview exit.
2. Repeat the exact baseline with raw samples and completed-work assertions. Separately test full histories, wake, menu opening, timer, sign-in and manual refresh together. Measure both active fetches and HTTP requests per account. `GrokProbe.swift:23–26` launches two requests in one fetch. Require at most one active request per account and one history flush per batch.
3. Repeat debug, release, full tests and native bundle checks on the same revision. Exercise all five jobs as new and returning users, both appearances and percentage modes, errors, shortcuts, keyboard and VoiceOver. Cold launch, idle CPU, energy, peak runtime memory, older hardware, supported macOS versions, real provider journeys, signing, notarization and independent retests remain unverified.

Each role must reach 95, the weighted score 97 and the chief score 97, alongside every gate. No aggregate is inferred here. A score cannot clear an unresolved data-loss or credential defect.

## Round one challenge

All ten initial reports reviewed. These are source checks at `3dea6f5` and proposed simulations. Scores unchanged. Final verdict reserved.

| Reviewer | Objection and required resolution |
|---|---|
| Sterling · CTO-08 | Persisting removal first still risks a surviving profile if two restored IDs reference one secret (`AccountProfile.swift:14–16`, Engine:242–251). Test shared references and prove exclusive ownership before cleanup. |
| Hayes · PE07 | One task per UUID misses duplicate accounts. Add a tilde path, then scan its absolute equivalent (`AddEditAccountSheet.swift:280–281`, `AccountDiscovery.swift:16,109–116`). Require one enrollment and poll while retaining distinct siblings. |
| Morgan · CISO 10 | Sanitizing new failures leaves legacy errors readable on launch (Engine:54, `AccountCardView.swift:101–106`). Restore a synthetic marked cache offline. Verify redaction before first display and subsequent persistence. |
| Lawson · QA11 | Counting fetches understates concurrency. One Grok fetch starts two requests (`GrokProbe.swift:23–26,132,151`). Hold both endpoints with doubles and measure peak active transport requests per account. Require at most one. |
| Laurent · UX-01 | Correct direction alone leaves zero and unavailable visually identical in icon-only mode (Engine:315–317, `StatusBarController.swift:96–102,139`). Test distinct unavailable, zero and full gauges in both appearances. |
| Chen · PERF-01 | Correct the launch order. Discovery precedes status-item construction, polling follows it (`ShadowTrackerApp.swift:18–23`, Engine:46–55,65–68). Time construction, first usable menu and first request separately. The consent defect stands. |
| Brooks · REL-05 | A poll guard misses late sign-in. Delete during reauthorization, then complete it. `AccountSignInView.swift:324–341` saves a session and adds the missing profile. Require neither to return after restart. |
| Foster · AX-04 | Naming the account remains ambiguous for identical default labels and source summaries (`AddEditAccountSheet.swift:51–55`, `SettingsView.swift:143–154`). Verify unique spoken identification, safe cancellation and focus return with two such rows. |
| Bennett · PRD-10 | Stable 50% usage flips healthy to critical as one reset crosses six hours remaining. The inferred duration switches from weekly to five hours (`AntigravityProbe.swift:178–187,214–217`, `PaceCalculator.swift:22–37`). Test both sides and suppress unsupported pace claims. |
| Mitchell · CX08/13 | Even a wholly failed batch advances “Just now” (Engine:96–102, `PopoverDashboardView.swift:137–140`). Test failed and mixed batches. Separate last attempt from each account’s last successful reading. |

**Gate check.** The overview gives thresholds without role weights. Document weights before aggregation. Keep raw equal-work timing, completed writes, installation and rollback, identity signing and notarization, supported systems, provider journeys, keyboard, VoiceOver and independent retests open until evidenced on the candidate. **VERIFICATION INCOMPLETE.**

## Round 2 · 4e7d451 · 66/100 (+37)

**Recommendation — block release. VERIFICATION INCOMPLETE.** A successful refresh can destroy recoverable history. Restored readings can also put another identity’s quota under the selected name. These findings apply to the specified commit. Later working edits are outside this assessment. I formed it independently of peer Round 2 conclusions. The overview now specifies weights. The chief threshold is 97. I reserve the final tribunal.

### Quality and material changes

The four numbers in each row follow the original checks in order. Log references below are under `Evidence/gate/`.

| Criterion | Checks | Score | Change and evidence |
|---|---|---:|---|
| Consent and recovery | 4, 4, 3, 2 | 13/20 | +9. Explicit import, preview cancellation and a write guard on unreadable profiles. History lacks that guard. Engine:71–95,469–474,554–568 and `debug.log:98–106,120`. |
| Identity and secrets | 3, 3, 4, 3 | 13/20 | +8. Provider lock, pending credentials, rollback, shared references and late sign-in checks. Source aliases survive. `AccountSetupDraft.swift:74–85`, `AccountConnection.swift:92–130`, `debug.log:11–19,45,87,124`. |
| Quota integrity | 4, 3, 3, 3 | 13/20 | +7. Rejects unsupported quota, respects unavailable pins, shares work by ID and sequences Grok requests. Restored identity and duplicate sources remain gaps. Engine:199–213,334–346,534–549 and `debug.log:112–118,178,216–218`. |
| User workflows | 4, 4, 3, 3 | 14/20 | +6. Visible disclosure, consistent meters and separate retry and sign-in paths. See `candidate/many-light.png`, `failure-dark.png`, `debug.log:58` and `ax.log:87,127–134,185–187,208–209`. Inactive Muse guidance is wrong. |
| Engineering evidence | 4, 4, 4, 1 | 13/20 | +7. Adverse tests, durable workload checks and a verified local bundle. Distribution and full runtime costs remain unproved. |

### Assigned verification

**ST-23 — Verified** for local signing failure, high confidence. `Scripts/build-app.sh:2,74–80` requires signing and strict verification before moving the staged bundle or announcing success. `package.log:12–16,20–30,36–45` records the successful package, preservation on repeat and simulated denial with exit 9 and no destination bundle. I independently simulated the script’s final block in memory. Signing exit 9 and verification exit 8 each propagated without a move or success output. The successful control reached both. I also checked shell syntax, linted the packaged plist, matched executable and helper SHA-256 values to lines 36–37 and ran strict signature verification on the resulting bundle. It passed locally with runtime enabled, ad hoc signing, arm64 and no team. Developer ID, timestamp, notarization, stapling and Gatekeeper remain open.

### Newly confirmed candidate defects

These are reproducible source traces except for the executed path simulation. They establish behavior at this revision without dating when each defect began.

| ID | Reproduction, result and cause | Correction and missing test |
|---|---|---|
| **P0 CB16** | Save enabled A and paused B. Leave one malformed sample alongside B’s valid recent history in writable `history_48h.json`. Whole-file decoding fails. Startup records a warning and continues with empty history. A’s first valid poll replaces the file with A alone. Engine:87–91,110–115,271–292 and `UsageHistoryStore.swift:96–110,137–140,166–170`. | Preserve the original and inhibit replacement until recovery. Compare bytes and recover B after refresh and restart. `debug.log:79` exercises cleanup retry, leaving ordinary refresh uncovered. |
| **P1 CB17** | Restore Work’s profile with a known email alongside a fresh Personal cache entry with the same UUID and provider but a different email. The status tooltip pairs Work with Personal’s quota before polling. Only incoming probes receive the identity check. Engine:79–84,236–252,534–541, `ShadowTrackerApp.swift:18–23`, `StatusBarController.swift:97–117`. | Reject incompatible cached identities before display. Delay the first probe and check headline, card and history after mixed-version restore. `debug.log:96` tests a changed live response. |
| **P1 CB18** | Add the same Muse folder under distinct labels via Profile folder and Custom Muse CLI with a blank executable. The source enums differ, yet both resolve to the same executable and `MUSE_HOME`. Batch refresh schedules both IDs. `AccountSetupDraft.swift:62–67,127–145,171–181`, `AccountDiscovery.swift:134–148`, `MuseProbe.swift:31–67`, Engine:183–204. | Compare effective sources during add and restore. Count actual CLI starts with both aliases and a distinct sibling. `debug.log:28,116` covers default folders and same-ID overlap. |
| **P2 CB19** | From the workspace root set `SHADOWTRACKER_DIST=simulation-output`. My nonwriting shell simulation of `Scripts/build-app.sh:4–18,21` resolved the preflight under the workspace and the target under the repository. The directory change reinterprets relative staging, move and cleanup paths. | Resolve the output directory once before staging. Test relative and absolute destinations from another directory, including denial and cleanup. |
| **P2 CB20** | Feed the inactive subscription fixture from `ProviderSafetyTests.swift:65–70` to a saved Muse account. `MuseProbe.swift:151–160` records an inactive subscription. `AccountCardView.swift:119–120` calls it local activity. `debug.log:210` checks only state and windows. | Give inactivity a distinct safe message. Assert rendered and spoken recovery advice. |

### Coverage, regressions and confidence

I reviewed the baseline diff, original objections, register, cross-examination, all 26 candidate images and supplied logs. The same 86 tests passed in each log (`debug.log:226`, `release.log:230`, `address.log:236`, `thread.log:236`). The earlier redaction assertions failed in `round2.log:96–97`. The final suite covers both cache migration and transient failures (`debug.log:62,112`). I did not rerun XCTest. The 40 offscreen checks in `ax.log:209` leave live keyboard, VoiceOver, duplicate spoken labels and focus restoration unproved. Both appearances show correct fill in the supplied Used and Remaining examples. The many-account view now fits two complete cards where three previously fit.

I recomputed the matched CSV summaries and confirmed no core diff from measured `387a063`. Across 288 warm debug cycles, `Evidence/Performance/Bench.swift:23–65` checks the new reading and 25th sample after reopen. Median refresh improved from 7.913 to 1.200 ms at 12 accounts and 83.058 to 2.928 ms at 48. Both pass the refresh budget. Construction and reopen medians rose at both sizes. Median process peak rose from 7.57 to 8.45 MiB and 8.69 to 9.48 MiB. The separate 0.822 ms result in `render.log:1` has weaker per-cycle completion checks. One 12-account flush is evidenced in `debug.log:68`. Draft verification bypasses the running request map (Engine:303–310). Test simultaneous edit, wake and refresh with held transports.

Confidence is high in the cited control flow and local package checks, moderate in simulated workflows. Require independent retests of the defects, mixed-batch timestamps across restart, real provider and Keychain journeys, installation and rollback, supported systems, cold launch, idle energy and live accessibility before reassessment.

## Round 3

**544ba1d versus 4e7d451 · 72/100 (+6) · Recommend blocking release. VERIFICATION INCOMPLETE.** Independent assessment of the committed candidate only. Phase 8 reserved. Scores follow the original four checks per row. Logs below are in `Evidence/verdict/`.

| Criterion | Checks | Score | Evidence and limits |
|---|---|---:|---|
| Consent and recovery | 4, 4, 3, 3 | 14/20 | Preview blocks new scans. CB16 now preserves malformed bytes and paused siblings through recovery. CB21 below blocks upgrade. `windows.log:33–41`, `debug.log:308–316`. |
| Identity and secrets | 3, 4, 4, 4 | 15/20 | Shared references, late sign-in, rotation denial and rollback retry pass with doubles. Restored source aliases remain. `debug.log:23,88–98,138,175,340–348`. |
| Quota integrity | 4, 4, 3, 4 | 15/20 | Bounds, six-hour resets, failed and mixed restart timestamps, Grok sequencing and queued reconnect improve. ID mismatch persists. `debug.log:53–57,211–215,240,287–301`. |
| User workflows | 4, 4, 4, 3 | 15/20 | All 26 final renders inspected. Both units agree with fill. Failure actions differ appropriately. CB20 now explains inactive Muse plans (`QuotaPresentation.swift:4–9`). Two complete cards remain visible in both many-account renders. |
| Engineering evidence | 4, 4, 4, 1 | 13/20 | Stronger workload and packaging checks. Upgrade coverage missed actual data loss. Only local ad hoc distribution evidence. |

### Assigned verification

| ID | Result | Evidence |
|---|---|---|
| ST-23 | Verified | `Scripts/build-app.sh:2,75–81`, `package.log:12–27,36–45`. Denial exited 9 without publication. I verified both bundles’ signatures, plists and executable/helper hashes. My simulated verification failure also stopped before move and success. |
| ST-46 | Partial | The email case passes through held, failed and successful polls (`ReadingRecoveryTests.swift:173–246`, `debug.log:306,316,318`). My offline dashboard and extracted tooltip checks confirmed both cache formats and both headline modes. **P1 residual** — restore Antigravity folder selector A with a same-UUID B snapshot parsed from an ID-only fixture at 9% remaining. In all four combinations the row showed Work with B, history remained and the tooltip read “Work · Gemini Pool · 9% left”. `AntigravityProbe.swift:83–105,208–216` carries IDs, but `UsageRequest.swift:43–47` compares emails only. Bind and test stable selectors before restore at Engine:99–114. |
| ST-52 | Verified | `Scripts/build-app.sh:6–16,22,79–81` resolves the directory before changing location. `relative.log:5–12` and `package.log:38–45` agree with disk inspection. My eight nonwriting simulations from outside the repository covered absolute and relative success, existing output, signing and verification denial. Cleanup targeted the original stage. |

### Regression and remaining objections

**P0 CB21 — upgrade silently erases paused history.** I ran both revisions’ core sources in isolated Swift fixtures with no probes. Seed a paused Codex profile with its 1.3 `account-<UUID>` or `websession-<UUID>` reference, matching email, a cached reading and one 30-minute-old sample. Open and stop. Both cache formats retained one sample at 4e7d451. All four cases at 544ba1d fell from one to zero on disk without warning, including on explicit start and stop. Bound-key and absent-cache controls retained one. Engine:102–117 treats missing provider binding as an identity conflict, then :142–148,257–262,319–330 flush an empty trend. Preserve quarantined history through reconnection and test matching and conflicting identities separately.

**P1 CB18 persists on restore.** New entry and import reject equivalent Muse folders (`debug.log:329`). With saved folder and blank-executable CLI aliases plus a sibling, my fake provider recorded Work twice and sibling once on each of two opens. Engine:207–235 queues by UUID. Apply `AccountDiscovery.swift:134–150` during restore. Actual CLI starts remain unmeasured.

### Coverage and confidence

I matched 134 distinct passing cases across four logs and reran all ten recovery and overlap tests successfully. I verified the benchmark checksums, recomputed medians and rechecked 576 synthetic stores. Full-history refresh improved from 50.619 to 5.582 ms at 12 accounts and 631.638 to 14.687 ms at 48. Construction and reopen slowed by up to 1.761 ms. The four supplied launches measured OS readiness only.

The 40 dashboard, 50 control and 40 routing checks plus a negative control support gauge distinctions, duplicate-row targeting and editor routing. Privacy AXPress returned false twice despite state changes (`controls.log:116–119`). Confidence is high in the reproduced defects. Live focus, keyboard, VoiceOver, usable-menu timing, energy, providers, Keychain, supported systems, installation, rollback and signed, notarized distribution remain mandatory gates.

## Round 4

**Block release · VERIFICATION INCOMPLETE · 17 + 16 + 16 + 15 + 13 = 77/100 (+5).** The upgrade loss and original headline mismatch are fixed in the tested cases. Recovery can still assign one organization’s trend to another. A separate packaging race can report success for the wrong bundle. Phase 8 remains separate.

I compared `544ba1d..2ced119` and the register. Only `CLIShutdownTests.swift` changed after `0216307`. Evidence references below use `Evidence/close` unless qualified. My simulations used isolated synthetic stores, tools and probes. Later working-tree edits are outside this review.

| Criterion | Checks | Score | Change and evidence |
|---|---|---:|---|
| Consent and recovery | 5, 4, 4, 4 | 17/20 | +3 for deliberate selection after partial scans, preserved legacy data and recovery through cache damage. `debug.log:115–121,329–349`. CB23 limits recovery credit. |
| Identity and secrets | 4, 4, 4, 4 | 16/20 | +1 for restored Muse aliases. Queued work invalidation passes after pause and deletion. Credential tests use doubles. `debug.log:119–121,211–217`. |
| Quota integrity | 4, 4, 4, 4 | 16/20 | +1 for rejecting mismatched selectors before the first poll. Retry deadlines pass. History ownership still fails independently. `debug.log:237–251,343–349`. |
| User workflows | 4, 4, 4, 3 | 15/20 | Unchanged. Duplicate labels and chart gaps are clearer, but the wrong trend can appear. Two privacy actions returned false despite state changes. `disclosure.log:68–102`, `controls.log:116–119`. |
| Engineering evidence | 4, 4, 4, 1 | 13/20 | Unchanged. Four suites and matched workload checks strengthen confidence. Contention coverage is missing and distribution remains ad hoc. |

### Recheck of original cases

| ID | Result | Evidence |
|---|---|---|
| ST-23 | Verified | `Scripts/build-app.sh:75–81`, `package.log:12–27,36–45`. I checked strict signatures, plists and executable/helper hashes for both local bundles. Simulated signing and verification failures exited 9 and 8 respectively without publishing. |
| ST-46 | Verified | Engine:121–160, `UsageRequest.swift:73–86`. My 28 first-display cases covered both cache formats, pin and lowest modes, conflicting emails, case-sensitive IDs alone and selector plus email. Twelve matches displayed 9% left and 16 mismatches were suppressed. I checked rows, ordinary history, summary and extracted tooltip logic. CB23 concerns newly tagged recovery samples. |
| ST-52 | Verified | `Scripts/build-app.sh:6–16,22,79–81`, `relative.log:5–12`. I ran the script with stub build/sign tools and real file operations from outside the project. Relative and absolute paths with spaces each passed success, pre-existing output, signing denial and verification denial. All eight cleaned up correctly. |
| ST-54 | Verified | Engine:124–126,144–146,183–194,580–614. Eight simulated upgrades crossed manual/browser legacy references, two formats and matching/conflicting identities. Paused 41% history remained hidden and intact through sibling refreshes and restarts. A refused reconnect preserved it. After accepted reconnect, matching history retained 41→62 and conflicting history retained only 62 across two reopens. |
| ST-47 | Verified | Engine:84–99,544–568, `AccountDiscovery.swift:185–208`. For both default and explicit executable aliases, three saved Muse profiles survived with the duplicate disabled. My fake CLI counted one invocation per distinct home on each of two opens. |

### Additional reproduced defects

**P1 CB23 — recovered charts cross Cockpit organizations.** With a damaged snapshot cache, I recorded 41% and 42% for selector A. I then restored selector B under the same UUID and email with A’s conflicting cache. On two opens the tooltip correctly reported no quota, yet B’s dashboard row received both A samples with charts enabled. The matching control retained both. Different emails and ID-only conflicts yielded none. This exercises the chart inputs and display condition, without launching the UI (`PopoverDashboardView.swift:131`, `AccountCardView.swift:171–182`).

Engine:420–423 tags observations made during cache failure. Engine:148–151,167–170 accepts a matching provider and identifier even after excluding the conflicting cache. `UsageSnapshot.swift:160–166` omits the selector. Bind recovered samples to the exact selector, withhold ambiguous old tags and add this shared-email restore as a regression test across two restarts.

**P2 CB22 — destination created during signing can swallow the new bundle.** I simulated a competing writer by creating the final directory and a sentinel during successful verification. For both relative and absolute outputs, real `mv -n` nested the candidate at `ShadowTracker.app/ShadowTracker.app`. The script exited 0 and announced the outer path. `Scripts/build-app.sh:9–13,75–81` checks only that the staged source disappeared after moving. Publish atomically without replacing an existing destination. Test this interleaving and require failure with the competing directory untouched.

### Evidence quality and remaining gates

I matched 155 distinct passing tests across debug, release, Address Sanitizer and Thread Sanitizer logs and reran 29 focused tests successfully. `qualify/initial.log:198–202` records four failures in one test. The positive fixture now uses a bound key and separate legacy tests remain. The descendant marker failure in `qualify/descendant-failure.log:66` has no proven cause. An explicit handshake replaces the delay while preserving the timeout (`CLIShutdownTests.swift:67–94`). Three recorded retakes and my rerun passed.

I verified `Evidence/Performance/close` checksums, matched the candidate core archive, recomputed medians and checked 1,152 synthetic stores. Against `544ba1d` at 48 accounts × 144 samples, refresh rose from 16.591 to 16.909 ms (+1.9%, within 10%). Construction rose 13.496→15.537 ms (+15.1%), reopen 13.720→14.909 ms (+8.7%) and median peak RSS 15.62→16.73 MiB. The refresh result cannot establish a general speedup.

I inspected ten changed renders and matched 16 others byte-for-byte to Round 3. Offscreen checks and OS launch readiness leave live keyboard, focus, VoiceOver, usable-menu latency, energy and idle behavior open. Real provider and Keychain behavior, supported systems, installation, upgrade and rollback, Developer ID, notarization and Gatekeeper remain external gates.

## Round 5

**Block release · VERIFICATION INCOMPLETE · 16 + 17 + 15 + 15 + 14 = 77/100 (unchanged).** I reviewed `2ced119..9332820` only. The two Round 4 defects I filed are fixed. An imported account can still display someone else’s quota after recovery. Tribunal reserved.

| Criterion | Checks | Score | Change from Round 4 |
|---|---|---:|---|
| Consent and recovery | 5, 4, 3, 4 | 16/20 | −1 for accepting restored data after the observed owner failed to persist. Partial discovery and ordinary file repair passed. |
| Identity and secrets | 4, 4, 5, 4 | 17/20 | +1 for rejected drafts preserving saved quota and credentials with refresh queued before or after rejection. `ProviderRetryTests.swift:221–278` uses doubles. |
| Quota integrity | 4, 4, 3, 4 | 15/20 | −1 for the wrong headline after a valid credits-only reading. Exact Cockpit selector checks passed. |
| User workflows | 4, 4, 4, 3 | 15/20 | Retry timing and editor titles improved. Preview cleanup advice remains wrong. Live assistive access remains unverified. |
| Engineering evidence | 5, 4, 4, 1 | 14/20 | +1 for verified local builds and adverse publication tests. Distribution remains ad hoc. |

### Assigned checks

| ID | Result | Evidence |
|---|---|---|
| ST-57 | Verified | Engine:148–173,430–442. All 40 synthetic combinations passed across two cache formats and both headline modes. Across two restarts only matching owners retained 41→42. Shared-email selector conflicts, case changes, different emails, ID-only conflicts and older tags missing the selector withheld the series. I checked the dashboard row, chart input, headline and extracted tooltip separately. |
| ST-62 | Verified | `Scripts/build-app.sh:75–90` now uses exclusive rename. I reran `Evidence/PackagingRace/run.py` with real publication and simulated build/sign tools. All 16 cases passed versus 10/16 in the prior log. Late directories, files and symlinks stayed intact in both path modes. No nesting, abandoned stage or false success. ST-23 and ST-52 controls passed. Both bundles passed strict signature and plist checks and matched the executable/helper hashes in `finish/package.log:37–38`. |
| ST-46 | Open | The original email/ID cases hold. All 16 ordinary CTO-14 combinations passed with 42% Work, both formats, both headline modes, both repair orders, known or missing email, a paused sibling, two reopens and another poll. The variants below still admit Personal’s 95% under Work. |
| ST-55 | Open | All 16 ordinary Retry Cleanup cases passed across repair order, enabled/paused accounts, prior refresh and unrelated settings errors. All 16 preview variants retained both filename warnings after partial and full repair. Removal and sibling preservation succeeded on disk. |

### Reproduced residuals

**P1 ST-46.** With an unreadable cache and no saved email, I supplied the real Codex parser with a synthetic Work email and a balance of 12. The result passed `hasCurrentUsage()`. Restoring Personal’s cache under the same UUID after stop showed 5% left on both reopens and rejected Work’s next 43% reading. Repair before stop mixed 95→43 in history. Both formats failed. All four saved-email controls passed. Engine:419–442 binds identity only while recording a window, missing valid credits (`QuotaPresentation.swift:12–20`, `CodexProbe.swift:170–199`).

The same split occurred in 16/16 no-email window cases when a stale profile list or malformed cleanup journal blocked saving. The warning appeared, but Engine:440 ignores the failed save and :128–151 later trusts the restored data. Bind every confirmed owner independently of sampling. If saving fails, retain separate ownership evidence and withhold unverified reads across restart. Add both failure paths to `ReadingRecoveryTests.swift:357–384`.

**P2 ST-55.** Enter preview after interrupted removal with both reading files unreadable. Repair each and select Retry Cleanup after each repair. Both filenames remained even after exiting preview. With all accounts paused, forced refresh also left the surviving sibling absent from memory until restart. Settings exposes retry during preview (`SettingsView.swift:18–25,85`). Engine:118–119,449–451,694–702 skips reconciliation while preview is active and :832–839 restores stale state. Reconcile the saved live data separately or defer cleanup explicitly and reload on exit even with no enabled accounts.

### Coverage and gates

I matched 172 distinct passing tests across the four `Evidence/finish` suites and reran 40 focused tests successfully. The candidate’s hosted retry and discovery traces passed 37 and 15 checks. I matched input hashes and used the final traces because `Retry/after.log` uses an earlier card and core. Two privacy actions still returned false despite state changes (`finish/controls.log:116–119`).

I verified `Evidence/Performance/finish` checksums and reproduced the paired medians. Against Round 4 the largest refresh increase was 2.7%, within 10%. At 48 × 144, refresh improved 14.565→14.403 ms. Against the original baseline, construction and reopen still cost 3.416 and 3.874 ms more. These are offline debug measurements.

Live keyboard, VoiceOver and focus, usable-menu latency, idle and energy, real providers and Keychain, supported systems, install/upgrade/rollback, Developer ID, notarization and Gatekeeper remain unverified.

## Round 6

**Block release · VERIFICATION INCOMPLETE · 17 + 17 + 15 + 16 + 14 = 79/100 (+2).** I compared `9332820..efd775d`. Matching history and preview recovery now pass. A new ST-46 failure can save the old folder’s owner against a replacement folder. Phase 8 reserved.

| Criterion | Checks | Score | Change from Round 5 |
|---|---|---:|---|
| Consent and recovery | 5, 4, 4, 4 | 17/20 | +1 for durable recovery when the original connection remains in place, including balance-only observations and failed profile saves. |
| Identity and secrets | 4, 4, 5, 4 | 17/20 | Unchanged. Reconnection preserves case-equivalent emails and rejects conflicting tags. Pending ownership still crosses folders. |
| Quota integrity | 4, 4, 3, 4 | 15/20 | Unchanged. A wrong headline remains reproducible after folder replacement. |
| User workflows | 4, 4, 5, 3 | 16/20 | +1 for accurate partial repair, preview exit and actionable retry states. Keyboard and speech remain untested. |
| Engineering evidence | 5, 4, 4, 1 | 14/20 | Unchanged. Repeat measurements qualify an initial budget miss. Both local bundles remain ad hoc. |

### Assigned checks

| ID | Result | Evidence |
|---|---|---|
| ST-46 | Open | My 240 unchanged-source simulations passed across Codex credits and percentages, Muse percentages, both formats, repair orders and headlines, saved or missing email, damaged profiles or cleanup journal, rename and sibling addition. I checked disk ownership, a paused sibling, chart, extracted tooltip, two reopens and the next poll. Replacing the folder exposed the regression below. |
| ST-55 | Verified | All 16 preview and 16 ordinary cases passed. Both repair orders, paused/active survivors and prior/no polling cleared only the repaired filename, retained unrelated settings warnings and preserved live data across exit and restart. No preview samples reached disk. I corrected a filename-only assertion to check the actual settings save warning present before retry. Engine:163–218,504–507,757–765,898–902. |
| ST-65 | Verified | My 48 cases passed at `efd775d` versus 35 at `9332820`. Manual and browser reconnect through `AccountConnection` with fake storage kept 95→42 and 11→95→42 despite email capitalization. I checked memory, disk, two reopens, denied and stale saves, direct restore, foreign email/provider and exact opaque IDs/selectors. `UsageSnapshot.swift:162–174`, Engine:195–198,661–672. |

### P1 ST-46 · Pending ownership survives a change of connection

Open Work with an unreadable cache and no saved email. Replace its on-disk folder with Personal under the same UUID and provider before Work’s 42% poll saves, or replace it after a damaged cleanup journal forces fallback. Restore the cache and reopen twice. In **16/16** no-email cases across Codex and Muse, both formats and both replacement orders, Personal’s profile acquired Work’s email on disk and its 42% trend. Work’s cache yielded “Personal · Day · 58% left”. Personal’s own 95% cache was suppressed. Both paths rejected Personal’s next 96% poll. All 16 explicit Personal email controls passed. With Personal’s cache and replacement before save, Round 5 accepted the next poll in all four no-email comparisons.

Engine:112–145,472–478 recovers ownership by UUID, provider and optional selector. `ProfileStore.swift:233–246` compares the folder against the newly loaded list, so the original folder is lost across restart. Bind each pending owner to the specific connection that produced it. On mismatch or ambiguous legacy fallback, withhold the old owner, cache and trend until the replacement confirms its identity. Add both replacement orders and retain the rename control in `ReadingRecoveryTests.swift:693–718`.

### Evidence and limits

I rebuilt in isolated scratch and passed 37 focused tests. I matched 182 distinct tests in all four `Evidence/r6` suites, verified hosted input hashes and checked both packages’ strict signatures, plists and executable/helper hashes. Round 5’s ST-23/52/62 results carry only for unchanged packaging logic. The current race log reports 16/16. ST-57 carries for explicit Cockpit selectors, independently rechecked above.

The revised hosted controls, retry and window checks passed 56, 41 and 81 assertions, with three routing negative controls. Two privacy presses returned false despite state changes (`r6/controls.log:119–121`). I verified `Performance/r6` checksums and recomputed the comparisons. Full-history refresh at 12 accounts exceeded the 10% limit initially (+14.68%). Three repeats rose 3.56%, 1.92% and 0.74%. Pooled increases were 3.83% at 12 and 0.62% at 48. These offline debug results leave the initial miss unexplained.

Live keyboard, focus, VoiceOver, usable-menu timing, idle and energy, providers, Keychain, supported systems, installed upgrade and rollback, Developer ID, notarization and Gatekeeper remain external gates.

## Round 7

**Block release · VERIFICATION INCOMPLETE · 15 + 17 + 15 + 16 + 14 = 77/100 (−2).** I compared `efd775d..4c8e2c8`. A rejected reconnection can erase another account’s newer readings. An older recovery record can still cross folders. Both findings use disposable synthetic stores. Phase 8 reserved.

| Criterion | Checks | Score | Change from Round 6 |
|---|---|---:|---|
| Consent and recovery | 5, 4, 2, 4 | 15/20 | −2 for confirmed loss of a sibling’s saved trend despite successful profile conflict detection. |
| Identity and secrets | 4, 4, 5, 4 | 17/20 | Unchanged. New folder records isolate sources. Older pending records remain ambiguous. |
| Quota integrity | 4, 4, 3, 4 | 15/20 | Unchanged. The intervening missing list is fixed, but an incorrect headline survives migration. |
| User workflows | 4, 4, 5, 3 | 16/20 | Unchanged. Hosted checks show age during a wait and direct users to the dashboard. Live accessibility remains open. |
| Engineering evidence | 5, 4, 4, 1 | 14/20 | Unchanged. Paired refresh met budget. The tests miss independent updates to the reading files. |

### Assigned checks

| ID | Result | Evidence |
|---|---|---|
| ST-46 | Open | All 96 missing, damaged, empty and partial account-list cases passed. All 288 folder replacements with absent or different saved email passed, including older tags, both timings, headline modes and cache formats, missing cache, offline first poll, credits, Codex and Muse percentages, and two reopens. Four selective deletions and four selector controls passed. The shared-email migration below still fails. |
| ST-69 | Open | The original metadata correction passed 96 checks across rename, reorder, independent email changes, sibling addition and unchanged controls, including blocked owner writes. Stale pin, edit, move and deletion preserved the repaired list and reopening permitted pinning. The register also requires a rejected save to leave other accounts intact. CB24 fails this condition through a separate code path. |

### Confirmed residuals

**P0 CB24 · Reconnection overwrites another account’s newer history.** Open two engines on a store with a sibling at 11%. In the second, rename that sibling, refresh it to 73% and stop. Confirm 11→73 on disk. In the first, save a verified folder change for Work through `AccountConnection`. The conflict correctly preserved the renamed profile, yet cache and history reverted to 11% on disk and reopen. All four rejected saves and all four accepted saves without the rename lost the newer point across Codex/Muse and both initial cache formats. All 16 pin and metadata-only controls retained it. Round 6 also lost the point, although it accepted the conflicting profile edits.

Engine:736–749 writes both maps before the profile check at :885–889 and rolls back from stale memory. Check the profile and reading revisions before writing. Serialize the commit, merge only the target account and restore the actual precommit data on failure. Test both outcomes with two engines and inspect the sibling immediately and after restart.

**P1 ST-46 · Shared email defeats migration of older pending records.** I generated 16 stores with the actual `efd775d` core and reopened them at `4c8e2c8`. Change Work’s folder to Personal under the same UUID before Work’s 42% poll saves against a damaged cache, then restore Work’s cache. In all four shared, explicitly saved email cases, Personal showed 58% left and 11→42 twice before verification. After Personal reported 96%, its chart still included Work’s 11%. The 12 different or absent email controls withheld the data. Newly fingerprinted shared-email controls passed.

Engine:119–151 compares an already named profile directly. `UsageSnapshot.swift:170–176` accepts a missing source fingerprint when the email matches. Treat a pending folder record without source evidence as unresolved until a fresh check replaces the cache and trend. Preserve the separate legacy token and exact-selector rules.

### Evidence and gates

I reran 30 focused tests successfully and matched 188 distinct passing methods across four `Evidence/r7` suites. I verified hosted input hashes, both local bundles’ strict signatures, plists and logged executable/helper hashes. Prior ST-23/52/62 results carry for unchanged packaging, with 16/16 in the new race log. ST-55 preview repair and ST-65 capitalization retain their earlier scope and passed their focused regressions.

I inspected all five `Retry/ax15` captures. Those comparisons used an earlier core. The candidate’s `r7/retry.log` passed 71/71 and `controls.log` passed 56/56 with two false privacy press returns at lines 119 and 121. I verified `Performance/r7` checksums and recomputed paired medians. Refresh changed −4.0% to +2.0% across workloads. Full-history reopen at 48 accounts rose 6.7%.

Live keyboard, focus, VoiceOver, menu readiness, idle and energy, providers, Keychain, supported systems, installed upgrade and rollback, Developer ID, notarization and Gatekeeper remain unverified.

## Round 8

**Block release · VERIFICATION INCOMPLETE · 16 + 17 + 15 + 16 + 13 = 77/100 (Δ 0).** I reviewed `4c8e2c8..306b2da` and ran isolated synthetic stores against the frozen debug core. The save itself now protects the sibling. A later refresh can still erase its newer reading. Phase 8 reserved.

| Criterion | Checks | Score | Change from Round 7 |
|---|---|---:|---|
| Consent and recovery | 5, 4, 3, 4 | 16/20 | +1 for safe immediate rejection and successful reconnect. Ordinary refresh still loses data. |
| Identity and secrets | 4, 4, 5, 4 | 17/20 | Unchanged. Current source checks pass. Older completed recoveries remain ambiguous. |
| Quota integrity | 4, 4, 3, 4 | 15/20 | Unchanged. A migrated account can still show another folder’s quota. |
| User workflows | 4, 4, 5, 3 | 16/20 | Unchanged. Both corrected balance captures show $7.50, age and retry time together. Live access remains unverified. |
| Engineering evidence | 5, 4, 3, 1 | 13/20 | −1 for the repeated refresh budget miss. |

### Assigned checks

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Open | Codex and Muse, both headline modes and both cache formats. All eight accepted reconnects preserved 11→73 through refresh and two reopens. All eight rejections preserved all three files byte for byte, then lost 73 on refreshing Work in the stale engine. Repeating with source-tagged siblings confirmed both outcomes. |
| ST-69 | Partial | All 80 stale pin, move, delete and edit attempts preserved repaired metadata, including blocked owner writes. Fresh pinning worked. All 16 unchanged controls saved. The linked reading loss below keeps the wider safeguard open. |
| ST-46 | Open | My actual `efd775d` pending migration passed all 16 cases, including four shared emails, and all 16 repeats with an offline first check. Sixteen missing or sibling-only cache cases, eight Cockpit file switches and four matching tagged controls passed. The older completed recovery below still fails. |

**P0 · CB24 follow-up.** Open two engines at 11%. In the second, optionally rename the sibling, refresh it to 73% and stop. Confirm 11→73 on disk. In the first, attempt the reconnect, then refresh Work alone before quitting. After rejection the stale engine still holds 11%. Both files revert to 11% and two reopens confirm the loss. All 32 pin or metadata controls and 16 no-edit controls also lost 73 on refresh. All 64 trials without that refresh retained it.

Engine:779–783 reloads after successful replacement only. The independent trigger is the whole-map write at :589–613. Merge only refreshed accounts against current disk revisions under the store lock, or reject stale writes. Extend `ProfileConflictTests.swift:186–225` to refresh the original engine before stopping it. Include the no-edit control.

**P1 · ST-46 after the pending record clears.** I used `4c8e2c8` to bind Work after a damaged cache and temporarily blocked profile write. I verified the pending entry cleared and 11→42 persisted. Restore just Personal’s profile under the same UUID with a different folder, then open at `306b2da`. Twelve of 16 cases displayed 58% left and Work’s 11% point. After an offline check, eight shared-email responses retained 11→96 and four different-email responses with no saved identifier failed to replace Work. Both outcomes survived two reopens. Four explicitly different saved emails and all 16 equivalent stores written by `306b2da` passed.

Engine:202–210,228–239,285–295 treats an untagged folder cache as a match and lets it authorize untagged samples. Withhold ambiguous old local data until verification. Start a separate series where prior source continuity cannot be established.

### Evidence and limits

I reran 40 focused tests successfully, including simulated credential cleanup and commit rollback. I matched 198 distinct passing tests across the four `Evidence/r8` suites and checked both local bundles’ strict signatures, plists and logged hashes. Hosted controls passed 56/56 with two false privacy press returns. Balance layout and helper guidance each passed 8/8 in the supplied logs.

I verified all 53 `Performance/r8` checksums and reproduced both comparison logs. Across seven paired warm debug trials at 24 samples, refresh rose 8.53% for 12 accounts and **11.86% for 48** (4.455 → 4.983 ms, slower in 34/42 pairs), exceeding the 10% limit at 48.

All unaffected Round 7 conclusions and limits carry forward. Live keyboard, focus, VoiceOver, menu readiness, idle and energy, providers, Keychain, supported systems, installed upgrade and rollback, Developer ID, notarization and Gatekeeper remain unverified.

## Round 9

**Block release · VERIFICATION INCOMPLETE · 16 + 17 + 16 + 16 + 14 = 79/100 (+2).** I compared `306b2da..7e5526a` with isolated synthetic stores. The stale writer no longer erased newer readings in my tests. Repairing a damaged cache can still erase valid history. Phase 8 reserved.

| Criterion | Checks | Score | Change from Round 8 |
|---|---|---:|---|
| Consent and recovery | 5, 4, 4, 3 | 16/20 | +1 for protecting concurrent saves, −1 for confirmed loss during delayed repair. |
| Identity and secrets | 4, 4, 5, 4 | 17/20 | Unchanged. A folder alone cannot distinguish successive account owners. |
| Quota integrity | 4, 4, 4, 4 | 16/20 | +1 for withholding the wrong headline across the older migrations. |
| User workflows | 4, 4, 5, 3 | 16/20 | Unchanged. Hosted controls passed, live access remains open. |
| Engineering evidence | 5, 4, 4, 1 | 14/20 | +1 for meeting the pooled refresh limit with independently checked stores. |

### Assigned checks

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Verified | 256/256 accepted, rejected, metadata, pin and no-edit cases preserved the newer sibling through single refresh, Refresh All with that sibling offline, stop or expiry and two reopens. Another 120/120 passed with held polls, cancellation, due refresh, expiry or source replacement. Both cache formats passed. |
| ST-69 | Verified | All 80 stale edits preserved the repaired list and allowed a fresh pin. All 16 unchanged controls saved. The linked ST-74 cases passed. |
| ST-46 | Open | All 384 Codex/Muse cases written using `efd775d` and `4c8e2c8` passed across pending, completed and ordinary saves, both formats and modes, shared, absent or distinct emails, direct or offline-first refresh and two reopens. A different owner at the same source still inherits history. |
| ST-76 | Open | 160/160 absent, empty, sibling-only, intact or repaired-before-success cases retained the matching series. Repair after success failed in 96/96 missing-row cases below. |
| ST-77 | Verified | For 48 accounts × 24 samples the pooled warm debug median rose 2.42% against Round 7 and fell 8.67% against Round 8. Two of ten Round 7 comparisons exceeded 10%, with 38/60 pairs slower. These are matched, source-tagged fixtures. The earlier untagged miss remains on record. |

### Confirmed residuals

**P0 · ST-76.** Save 55%, damage the cache, then poll the same account successfully at 61%. I confirmed [55, 61] on disk. Remove the damaged cache or replace it with an empty or sibling-only cache and call `retryCleanup()`. All 96 trials immediately rewrote history to [61] and stayed there through two reopens. Restoring the matching cache retained both points in all 32 controls. Both revisions reproduced the loss.

Engine:237–260 checks the newest point for the series source. During recovery :582–585 tags only the new observation when older points are withheld. At :628–638 the engine discards the earlier series. Preserve and validate the preceding series independently before replacing it. Test both repair orders.

**P1 · ST-46 regression.** Keep the UUID and source, change the saved email from Work to Personal and leave the cache absent, empty or sibling-only. All 36 cases exposed Work’s 55% point before and after an offline attempt, then persisted [55, 61] through two reopens. This included 12 automatic-source cases. All 12 intact-cache controls excluded Work. Round 8 excluded Work in all 36 but also lost valid same-owner history.

`AccountProfile.swift:23–31` fingerprints the authentication source alone. Engine:237–252 accepts that match without a cache row. Bind the series to the provider and verified owner as well as the source. Retest both owner changes and unchanged-account recovery together.

### Evidence and limits

I ran 46 focused tests and matched 204 distinct passing methods in all four final `Evidence/r9` suites. The earlier five failed assertions preceded fixture tagging. I verified both local bundles, all 72 performance checksums, the recomputed comparison and the audit of 5,184 stores. The 56 hosted checks retain two false privacy press returns.

All unaffected Round 8 findings and limits carry forward. Live keyboard, focus, VoiceOver, menu readiness, idle and energy, providers, Keychain, supported systems, installed upgrade and rollback, Developer ID, notarization and Gatekeeper remain unverified.

## Round 10

**Block release · VERIFICATION INCOMPLETE · 16 + 17 + 15 + 16 + 14 = 78/100 (−1).** I compared `7e5526a..0579243` and used the frozen debug core with synthetic polls. A repair can still erase an earlier valid point. Phase 8 and the formal tribunal remain reserved.

| Criterion | Checks | Score | Change from Round 9 |
|---|---|---:|---|
| Consent and recovery | 5, 4, 4, 3 | 16/20 | Unchanged. Recovery now passes across intervals but loses earlier history within one interval. |
| Identity and secrets | 4, 4, 5, 4 | 17/20 | Unchanged. Known owners are isolated. Some upgrades skip the first binding. |
| Quota integrity | 4, 4, 3, 4 | 15/20 | −1 for a persistent contradiction between the headline and chart on tied captures. |
| User workflows | 4, 4, 5, 3 | 16/20 | Unchanged. Hosted controls passed. Live access remains unverified. |
| Engineering evidence | 5, 4, 4, 1 | 14/20 | Unchanged. Pooled refresh stayed within budget. Distribution evidence remains local. |

### Assigned checks

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Open | All 120 REL-23 comparisons passed across subsecond, equal, adjacent-second and real-clock observations, including stop and pruning. CX21 passed 76/80. All four equal-time exports after successful sibling reconnect failed. |
| ST-69 | Partial | All 80 stale metadata attempts preserved repairs. All 16 unchanged controls saved. All 30 rejected REL-23 edits protected profile bytes and the latest observation. The wider ST-74 hold remains. |
| ST-46 | Open | All 304 owner, provider, case, source and cache controls passed, including the original 36 failures. All 24 history-only restores from three older writers passed. An unnamed upgrade still mixed two owners. |
| ST-76 | Open | The original 96 delayed failures passed. In a separate comparison across four providers, 384 repairs retained the earlier point when the repair poll entered a new interval. All 384 lost it when the poll replaced the latest point in its existing interval. |

### Reproduced failures

**P0 · ST-76.** Poll 55%, then 59% in a later 20-minute interval. Damage the cache and poll 61% three seconds after 59%. Disk correctly held [55, 61] before repair. Retry, shutdown or quitting before repair left [61] on disk and through two reopens, even with the original cache restored. Removing the cache, emptying it or restoring only a sibling also failed.

Engine:339–344 drops the 59% point carrying the prior series’ evidence. The 61% recovery point proves only itself. At :240–271 the surviving 55% lacks that evidence. Preserve the prior verified identity and source on the newest surviving ordinary point before replacing its interval.

**P1 · ST-46.** Start with unnamed Codex or Muse data from `efd775d` or `4c8e2c8`. The first successful Work poll at 73% replaced the old trend but left the saved owner empty. Remove the cache, then return Personal at 91%. All 32 direct or offline-first cases persisted [73, 91] through two reopens. Intact caches prevented mixing. Clean starts, removal of old history and equivalent `7e5526a` upgrades bound Work.

Engine:260–266 marks ambiguous history as replaced. At :581–586 that flag suppresses binding, then :652–679 clears it. Bind the newly verified owner when replacing the old data and verify that binding survives cache loss.

**P1 · ST-74.** Hold a Claude export at 24% used. Commit 74% for the same capture second in another engine, reconnect the sibling successfully and release the export. Both cache formats and headline modes showed 76% left while the chart ended at 74% used through two reopens. Engine:522–524 admits ties, :589–594 changes only the snapshot and :866–869 prefers disk during a merge. Apply the same tie rule before publishing either value.

### Evidence and limits

I reran 53 focused tests, matched 210 distinct passing methods across four final suites and verified both local bundles. I recomputed the timing report and checked 5,184 stores, including all 62,208 candidate fractions. At 48 accounts × 24 samples, warm debug refresh rose 5.90% against Round 9 and 8.28% against Round 7. One and two of seven trials respectively exceeded 10%.

All unaffected Round 9 coverage and limits carry forward. Live keyboard, focus, VoiceOver, menu readiness, idle and energy, providers, Keychain, supported systems, installed upgrade and rollback, Developer ID, notarization and Gatekeeper remain unverified. Later working-tree edits are outside this review.

## Round 11

**Block release · VERIFICATION INCOMPLETE · 17 + 18 + 15 + 16 + 14 = 80/100 (Round 10 78/100, +2).** I compared `0579243..1f4a040` and replayed the failures against the frozen debug core in isolated synthetic stores. The confirmed history loss cleared. An unavailable export can still split the headline from the chart. Phase 8 reserved.

| Criterion | Checks | Score | Change from Round 10 |
|---|---|---:|---|
| Consent and recovery | 5, 4, 4, 4 | 17/20 | +1 for preserving the earlier interval during repair. |
| Identity and secrets | 5, 4, 5, 4 | 18/20 | +1 for establishing the owner across upgrades and reused Cockpit keys. |
| Quota integrity | 4, 4, 3, 4 | 15/20 | Unchanged. Capture ordering still depends on having a usable snapshot. |
| User workflows | 4, 4, 5, 3 | 16/20 | Unchanged. Both documented recovery routes worked. Live access remains open. |
| Engineering evidence | 5, 4, 4, 1 | 14/20 | Unchanged. Pooled refresh met budget. Distribution remains local. |

### Assigned checks

| ID | Result | Evidence |
|---|---|---|
| ST-76 | Verified | All 384 same-interval failures and 384 later-interval controls retained [55, 61] on disk and across two reopens. I covered four providers, both modes and formats, offline-first and direct polling, four cache repairs, retry and shutdown in either order. |
| ST-46 | Verified | 288 cases from four actual prior writers passed, including the 32 mixed upgrades, 48 history-only restores and same-key Cockpit switches. Another 108 cases from `3dea6f5` and `7e5526a` passed two cache losses with direct, paused and denied-write paths. Work remained bound, Personal was rejected and Work resumed its own series. |
| ST-74 | Open | All 80 original held exports passed, including the four ties. All 120 subsecond and ordering comparisons and 160 expiry controls passed. The interrupted sequence below still fails. |
| ST-69 | Partial | All 80 stale edits preserved repaired profiles, 16 unchanged saves succeeded and 30 rejected ordering checks protected profile bytes. Rejection followed by expiry still permits the linked display failure. |
| ST-78 | Verified | In eight automatic and custom Codex cases I simulated signing back into Work and adding Personal through a separate folder. Duplicate and cross-owner edits were rejected. Both readings and identities stayed separate through two reopens. The revised advice and three-file restore instructions match these controls. |

### P1 · ST-74 after an unavailable reading

Poll Claude exports at 14% then 74% used. Simulate an unreadable export using the same unavailable state as `ClaudeProbe.swift:14–33`, or remove the cache and reopen. Deliver 24% with a capture time equal to or older than the 74% observation. **All 36 interrupted cases** persisted a 24% snapshot alongside [14, 74] through two reopens. Remaining mode showed 76% left instead of 26%. All 16 uninterrupted controls and 12 genuinely newer recoveries agreed. A held response after unavailability and expiry reproduced the split in 48 cases, including 12 rejected reconnects.

Engine:542–546 checks only a usable snapshot. At :611–615 the snapshot changes while the chart rejects the older or tied point. Compare against the latest verified observation for this owner even when the snapshot is unavailable. Preserve the failure state until a consistent reading can be shown. Test interruption, cache loss and resumption together.

### Evidence and limits

I ran 56 focused tests, matched 213 distinct passing methods across the four final suites and verified both local bundles. I recomputed the performance report and checked 2,448 candidate stores across 17 Round 7 and Round 10 comparisons. At 48 accounts, refresh changed −0.46% at 24 samples and +6.96% at 144 against Round 10. The interrupted original comparison with a timestamp mismatch stays separate.

All unaffected Round 10 coverage and limits carry forward. Live keyboard, focus, VoiceOver, menu readiness, idle and energy, providers, Keychain, supported systems, installed upgrade and rollback, Developer ID, notarization and Gatekeeper remain unverified. Later working-tree changes are outside this review.

## Round 12

**Block release · VERIFICATION INCOMPLETE · 80/100 before → 80/100 after.** I reviewed `1f4a040..c5bc2be` and retested the frozen debug core with synthetic probes and isolated stores. Interrupted exports no longer contradict the trend. A newly confirmed reset regression can switch the headline to a less constrained account. Phase 8 remains reserved.

| Criterion | Checks | Score | Change from Round 11 |
|---|---|---:|---|
| Consent and recovery | 5, 4, 4, 4 | 17/20 | Repeated repairs retained the intervening observation. Physical storage failures remain untested. |
| Identity and secrets | 5, 4, 5, 4 | 18/20 | Direct and staged migrations separated owners. Live credential handling remains unverified. |
| Quota integrity | 4, 4, 3, 4 | 15/20 | Replay protection improved. A valid weekly limit can disappear after restart. |
| User workflows | 4, 4, 5, 3 | 16/20 | Account recovery worked. Comparison after reset and live assistive access remain gaps. |
| Engineering evidence | 5, 4, 4, 1 | 14/20 | Four suites agreed. An independent mixed-window test failed and timing depends on the comparator. |

### Assigned checks

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Verified | All 36 interrupted older or tied exports failed on Round 11 and passed here. After an unavailable check or cache loss the candidate withheld 24% used, retained [14, 74] through two reopens and accepted 95% later. All 16 uninterrupted and 12 newer controls passed. |
| ST-69 | Verified | Across 320 held responses, 80 rejected edits preserved all three files at rejection and profile bytes through two reopens. Accepted edits, renames and no-edit controls also kept the chart free of regressions, with and without expiry. No older or tied response supplied a false headline. |
| ST-46 | Verified | I generated 48 direct upgrades with `0579243` and 64 staged through it from `4c8e2c8`. A cached Work email protected the series and rejected Personal under the same Org key. Missing, empty or selector-only caches started a separate series. Both restart checks and a further cache loss preserved ownership. These were development writers. |
| ST-76 | Verified | 216 stale or tied replays and 72 newer controls passed across cache-only and both-file repairs, including 144 two-outage cases. The middle 53 survived between 12 and 92, then 95 replaced 92. Round 11 failed 240 of the same 288 cases. I checked disk and two reopens before and after refresh. |
| ST-78 | Verified | Eight automatic or custom Codex simulations rejected duplicate sources and cross-owner edits. Signing back into Work and adding Personal from another folder kept [55, 36] separate from [91] through two reopens. |

In 24 of the 320 concurrent simulations, a newer capture advanced the chart while a more recent failed check kept the percentage unavailable. Repeating the same export restored it in all 24. This occurred with rejection, rename and no edit. Engine:957–974 reconciles the failure time and sample time separately. The ST-69 decision covers preservation and ordering. Immediate availability after competing writes remains conditional.

### P1 · ST-79 confirmed independently

An export captured two minutes ago has an 80% session that reset one minute ago and a live 32% weekly limit. The first read correctly shows Work at 68% left. **After two reopens, Tightest showed Other at 90% left and Pinned showed nothing.** Rereading the same export did not help. All eight affected two-account simulations reproduced this and all eight unexpired controls passed. In a separate 40-case comparison Round 11 passed all 40. Round 12 failed the 12 where the expired window had dominated at capture. A fresh export recovered all 12.

Engine:689–699 records the highest valid window at read time. At :304–307 and :396–415 it compares that value with the highest at capture time and clears both windows. At :1156–1163 the account then drops out of selection. Preserve the observed window identity or equivalent evidence when checking the same capture. Test resets before and after the initial read, insist on the expected account and percentage after restart, and retain conflicting-tie controls. The optional checks in `SeriesRecoveryTests.swift:152–159` alone allow an empty headline.

### Evidence and limits

I ran 57 focused XCTest methods. I matched the same 218 passing methods across the four archived suites and verified both local app signatures, plists and executable and helper hashes. The separate independent log has one failing method and the hosted dashboard log reports one failure in 40 checks. I recomputed the timing and sensitivity reports and rechecked all 2,880 candidate stores. At 24 samples, pooled refresh rose 1.97% and 0.78% against Round 11 for 12 and 48 accounts respectively. Against Round 7 it rose 13.84% and 13.18%, over 10% even after dropping any single trial. The original timestamp failure remains excluded.

Unaffected Round 11 evidence retains its limits. Live keyboard, focus, VoiceOver, menu readiness, idle and energy, providers, Keychain, supported systems, installed upgrade and rollback, Developer ID, notarization and Gatekeeper remain unverified. After the active build changed I used the preserved debug library with the identical SHA-256 for the two-account check. Later edits are outside this assessment.

## Round 13

**Block release · VERIFICATION INCOMPLETE · 80/100 before → 80/100 after.** I compared `c5bc2be..0f08842` and used the frozen debug core with isolated synthetic data. Valid weekly allowances now survive resets. A tied export after an interruption can still overstate remaining quota. Phase 8 is reserved.

| Criterion | Checks | Score | Evidence |
|---|---|---:|---|
| Consent and recovery | 5, 4, 4, 4 | 17/20 | Two outages preserved intervening history. |
| Identity and secrets | 5, 4, 5, 4 | 18/20 | Both migration paths separated owners. Live custody remains untested. |
| Quota integrity | 4, 4, 3, 4 | 15/20 | Reset fixed. A conflicting tie survived restart. |
| User workflows | 4, 4, 5, 3 | 16/20 | Folder correction worked. A saved Muse warning still misleads. |
| Engineering evidence | 5, 4, 4, 1 | 14/20 | Test inventory matched. One timing budget and the interrupted run remain open. |

| ID | Result | Evidence |
|---|---|---|
| ST-79 | Verified | All 80 single and paired cases passed unchanged refresh, invalidation, recovery and two reopens. Round 12 failed 24. All 12 resets during observation and all 40 hidden dashboard checks passed. |
| ST-74 | Open | 244/256 passed. Twelve tied conflicts persisted in both display modes and both menu styles. Older captures stayed blocked. |
| ST-69 | Partial | All 24 rejected edits protected profile bytes. Of 96 held replies, ten reproduced ST-74, including two rejections after expiry. Twelve newer replies needed a repeat poll. |
| ST-46 | Verified | All 32 direct and staged Org upgrades through `0579243` preserved proven Work ownership or separated unproven history through another cache loss and two reopens. |
| ST-76 | Verified | 144 replay and repair cases retained the expected series through two reopens and fresh polling, including 72 with two outages. |
| ST-80 | Partial | Fresh interruptions recovered correctly. An earlier saved warning survived upgrade. |
| ST-81 | Verified | Missing-export guidance and Edit Connection fit the initial viewport in both appearances and privacy modes. |
| ST-77 | Open | At 48 accounts and 24 samples, pooled refresh rose 14.25% against Round 7, above the 10% limit even omitting any one trial. Against Round 12 it rose 5.90%. |
| ST-82 | Open | Initial binding published 12 and 48 unchanged history maps at those account counts on both revisions. None repeated on ordinary refresh. Each batch saved once. |

### V2 extension

Four independent checks preceded peer review.

1. **Reset and tie · P1.** First read a two-minute-old Claude export with both limits at 32% used and the fast limit already expired. Interrupt with invalid data or cache loss. Keep the capture second and fast value, change weekly to 9%. Eight offscreen inspections showed 91% left while the accessible trend ended at 32% used. Engine:410–416 accepts a match to any expired window. At :701–702 the trend rejects the tie. Record which window supplied the observation and reject unsupported substitutions.
2. **Interrupted plan.** I stopped browser, CLI and custom-folder simulations between the history and cache writes. Direct recovery, genuine inactivity and active controls passed. If `c5bc2be` first reopened and saved its waiting state, all three still reported an inactive subscription in cards and Settings through two restarts. Fresh data cleared it. Convert this prior development state to a retry at Engine:304–307 before `QuotaPresentation.swift:4–9` infers a plan. Public exposure is unknown.
3. **Setup.** All 16 offscreen action checks passed, including corrected folders, Retry and a Codex sign-in control. The separate invalid-export public text frame extended one point below the viewport in both appearances. I did not establish glyph clipping.
4. **Provenance.** I matched X01–X221 in all four passing suites and the interrupted debug run. Its empty marker at `CLIShutdownTests.swift:32` remains unexplained. I passed 69 focused tests and ten unchanged repeats. Six separate instrumented runs recorded TERM, complete marker and child reap without KILL. The earlier six reset assertions belonged to one method. The provenance script stopped after HEAD advanced to `7029ccb`. I independently matched its source, test and manifest trees to `0f08842`, verified the archived library and object, both local bundles and 5,760 performance stores, and recomputed the timings.

Unaffected Round 12 evidence and limitations carry forward. Live keyboard, VoiceOver, providers, Keychain, menu readiness, energy, platform coverage, installed upgrade, rollback and distribution remain unverified. Later source changes are excluded.

## Round 14

**Block release · VERIFICATION INCOMPLETE · 80/100 before → 80/100 after.** I retested `0f08842..86c73a2` in isolated simulations. Muse recovery and first binding improved. Tied exports can still change the displayed balance. Phase 8 remains reserved.

| Criterion | Checks | Score | Evidence |
|---|---|---:|---|
| Consent and recovery | 5, 4, 4, 4 | 17/20 | Interrupted saves recovered. Physical failure remains untested. |
| Identity and secrets | 5, 4, 5, 4 | 18/20 | Binding separated prior history and preserved the paused sibling. |
| Quota integrity | 4, 4, 3, 4 | 15/20 | Conflicting amounts now fail closed on new histories. Reset changes can evade the check. |
| User workflows | 4, 4, 5, 3 | 16/20 | Plan messaging recovered. Comparison remains unreliable on ties. |
| Engineering evidence | 5, 4, 4, 1 | 14/20 | Encoder checks passed. One pooled workload missed budget. |

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Open | 404/420 passed, including the prior amount conflicts. Sixteen interrupted ties with changed reset times persisted through two reopens. Eight of 24 separate upgrade cases failed below. |
| ST-69 | Partial | All 36 rejected edits preserved profile bytes. Across 144 held replies the 96 prior cases cleared the contradiction. Ten added reset cases reproduced ST-74, including two rejections after expiry. |
| ST-79 | Verified | Twelve live clock transitions preserved the weekly reading through unchanged refresh, interruption and two reopens. |
| ST-80 | Verified | All 48 paired card and Settings checks passed, including the waiting state saved by `c5bc2be` after history-only writes, interrupted reactivation, genuine inactivity and fresh recovery. |
| ST-82 | Verified | With 12 and 48 unbound profiles, redundant history notifications fell from 12 and 48 to zero. Each batch saved once. Two reopens preserved new ownership. |
| ST-77 | Partial | At 24 samples against Round 7, 48 accounts passed at +8.06%. Twelve missed at +10.35%, ranging from +9.26% to +12.22% when omitting one trial. Against Round 13 the changes were −7.90% and +2.44% respectively. |

### V2 extension

**P1 · ST-74.** I ran the unmodified Claude helper twice in one second with synthetic 80% session and 32% weekly inputs. Only the session reset differed, two seconds versus 900 seconds away. After the shorter reset, interrupt with an invalid file and swap exports. All 16 offscreen observations switched between 68% and 20% left while the trend stayed fixed. All 16 unchanged controls agreed. Engine:395–397,423–425 compares only IDs and amounts. Include reset times in the stored comparison while permitting natural expiry of identical exports.

**Upgrade.** After a successful reread of an actual Round 13 store, the latest point still lacked individual values. Invalidating or losing the cache allowed weekly 32 → 9 at the same capture second while an expired 32 matched the trend. Engine:427–433,722–723 needs to retain trustworthy window evidence on upgrade or withhold ambiguous ties. A newer capture recovered all eight.

**Provenance.** I ran 65 focused tests, matched all 225 indexed methods across four suites, verified both local bundles, 91 performance hashes and 5,184 stores, and recomputed timing and encoding results. Frozen Git trees were `5da771610c76` (Sources) and `8d6a7d5265b8` (Tests). The live and archived debug libraries matched. Round 13 setup evidence, the unresolved CLI interruption and live access, platform and distribution limits carry forward. No peer reports informed this round.

## Round 15

**Block release · VERIFICATION INCOMPLETE · 80/100 → 81/100.** I reviewed `86c73a2..8cf78de` and retested the frozen debug core in isolated stores. Current exports now distinguish a changed reset from actual expiry. Upgrade evidence, a stale Muse subtitle and the full-history refresh budget remain concerns. Phase 8 is reserved.

| Criterion | Checks | Score | Evidence |
|---|---|---:|---|
| Consent and recovery | 5, 4, 4, 4 | 17/20 | Clean upgrades recovered. Earlier inconsistent stores remain ambiguous. |
| Identity and secrets | 5, 4, 5, 4 | 18/20 | Owner separation held. Live credentials remain untested. |
| Quota integrity | 4, 4, 4, 4 | 16/20 | +1 for blocking reset substitutions while preserving unchanged and newer exports. |
| User workflows | 4, 4, 5, 3 | 16/20 | Retry restored the tier. Live assistive access remains open. |
| Engineering evidence | 5, 4, 4, 1 | 14/20 | Four matching suites. One pooled workload exceeded budget. |

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Partial | 540 current-writer scenarios passed, including all 420 prior cases. Of 160 actual Round 13 and 14 upgrades, 120 passed. See the two exceptions below. |
| ST-69 | Verified | No conflicting percentage in 240 held replies. All 60 rejected edits preserved profile bytes. Thirty-six valid replies stayed unavailable until repeated. Exact and newer controls recovered through two reopens. |
| ST-79 | Verified | All 36 clock crossings, including fractional resets, retained weekly usage through interruption and two reopens. |
| ST-80 | Verified | All 48 paired dashboard and Settings checks distinguished genuine inactivity, reactivation and interrupted writes. |
| ST-83 | Partial | The original disputed Starter subtitle cleared, including old saved warnings. A prior offline state retained it in the separate case below. |
| ST-82 | Verified | No unchanged history notifications in 16 batches at 12 and 48 accounts. Each saved once and retained the paused sibling. |
| ST-77 | Partial | The 24-sample workloads passed. At 48 × 144 against Round 14, +17.16% and +4.24% pooled to +11.74% (14.673 → 16.396 ms). Ten of 12 pairs slowed. |

### V2 extension

1. **Reset and upgrade.** The unmodified helper produced same-second exports. All 16 swapped dashboard observations withheld the balance and all 16 unchanged controls agreed. Engine:312–319 can still promote an existing contradiction. In 24 already-divergent development stores the chart ended at 32% used, yet the upgrade accepted 9% or 80%. Reject impossible peak increases and withhold ambiguous matches. Separately, 16 older caches rounded a fractional reset, so an identical export was withheld after interruption. Newer data recovered all 40. Public exposure is unknown.
2. **Subscription and setup.** Save Starter at 12%, go offline, then interrupt Power at 74% after history writes. Four public browser and CLI observations still named Starter through two reopens. The card dated the reading and withheld current quota. Privacy hid the tier. Engine:437–445 skips errors retaining windows. Withhold superseded tier text while keeping dated usage. Retry and fresh data restored Power.
3. **Accessible recovery.** I reproduced 11/40 failures with independently timestamped samples. The revised fixture pairs the capture time and separately tests refusal of an unpaired reading. All 44 checks passed. Unaffected setup evidence carries forward.
4. **Provenance.** I ran 70 focused tests, matched 230 indexed methods across four suites and checked both local bundles, 87 performance hashes and 5,472 stores. I verified the source and test trees (`fc9554e3cb02`, `e325c66d2eb6`) and archived library. The provisional compile failure earns no credit.

The 97-point chair threshold remains unmet. The earlier CLI interruption and live keyboard, VoiceOver, providers, Keychain, energy, supported systems, installation, rollback and distribution checks remain unresolved.
