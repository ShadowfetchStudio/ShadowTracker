# ShadowTracker · Independent QA review

Rebecca Lawson, QA director · Phase 2 · 27 December 2026 · v1.3.0 (4) · `3dea6f5`

## Executive summary

**Blocked · 35/100 · VERIFICATION INCOMPLETE.** The welcome screen offers clear choices and the five parsers have happy-path fixtures. A user can still lose saved credentials by choosing Verify then Cancel, lose a damaged profile file at startup, or see another account's quota. A green verification badge and the menu percentage are unreliable offline. Hold release until the failures below have regression coverage and the mandatory live checks pass.

## Scoring

Keep these five criteria and the workflow matrix for retest. Each criterion awards up to 5 points per check in the order shown. Partial credit reflects demonstrated behavior. Unevidenced checks earn zero.

| Criterion | Four checks | Evidence and score |
|---|---|---|
| First use and account selection | Welcome, consent, selection, preview isolation | Clear routes in both themes. Automatic discovery, immediate merge and live demo actions defeat consent. **5 + 0 + 1 + 1 = 7/20** |
| Account changes | Input validation, identity, cancellation, durable edits | Label guard and separate saved IDs work. Source mismatch, draft writes and ignored failures break recovery. **2 + 2 + 0 + 2 = 6/20** |
| Reading and controlling quota | Provider fixtures, visual agreement, menus and settings, pin and filter consistency | All providers represented. Actual fills conflict with remaining text. Controls are wired but state diverges. **4 + 2 + 3 + 1 = 10/20** |
| Failures and lifecycle | Offline truth, scheduling, interruption, restart recovery | Error banners, HTTP limits, wake and cancellation hooks exist. Results race, stale values survive and bad storage can block launch. **1 + 2 + 1 + 1 = 5/20** |
| Regression and distribution | Core tests, interaction coverage, build evidence, installed lifecycle | Thirteen narrow tests, eight isolated images and two build logs. No installed lifecycle evidence. **3 + 1 + 3 + 0 = 7/20** |

## Evidence and coverage

I compared all 42 exported tracked files byte-for-byte with Git at the stated revision. I traced the app delegate, status menu, dashboard and forms through the engine, stores, sign-in, discovery, five probes, quota models and packaging script. I read all four XCTest files and inspected all eight light/dark PNGs in `Evidence/baseline` (welcome, add, demo and 12 accounts). The images show the visible controls and initial layout only.

Supplied evidence from `scratch/shadowtracker-1615` includes `baseline.log:32,74–81` (13 XCTest passes, 13.89 s wall with build) and `original-build.log:29–30` (release build, 20.64 s wall). The overview records substituted discovery for isolation and a 3.628 ms median for 11 sequential 12-account mock batches. `Review.swift:23–40` checks counts, without checking request overlap or disk writes. I did not run the app, builds, tests, providers or Keychain. Reproductions below are **static walkthroughs with simulated inputs** unless a render is identified. File references use unique original basenames.

## Workflow test matrix

Each row specifies a required retest. “Fail” identifies a source or render contradiction. “Partial” identifies limited positive evidence. Live interaction remains pending throughout.

| Job and starting state | Actions and required outcome | Initial evidence |
|---|---|---|
| Clean launch and last removal | Start with local fixtures present, remove last account, quit and reopen. Expect zero discovery, polling or balances until consent. | Fail QA01. Welcome renders use an isolated home. |
| Scan and select | Scan from welcome, footer, context menu and Settings. Select one of two siblings, rescan, deny access. Expect one distinct profile and actionable feedback. | Fail QA01, QA14. Merge test covers repeated results only. |
| Preview with a real pin | Preview, expand, refresh, pin, exit and restart. Expect unchanged live state and zero provider calls during preview. | Fail QA04 |
| Add, edit and cancel | Exercise each provider and source, Browse, blank fields, Verify, Return, Escape and window close. Expect valid combinations and unchanged saved state on cancel. | Fail QA03, QA05 |
| Sign in and recover | Browser, device code, copy, reopen, CLI, denied permissions, Re-Verify and Cancel during verification. Expect one durable verified result or a retryable draft. | Fail QA06. Successful loopback fixture only. |
| Compare and pin | Two accounts, two windows, both percentage modes, three menu styles, filters, grouping, reorder, trends and pin replacement. Expect matching figures and one pin across restart. | Fail QA07–09, QA13 |
| Refresh and retry | Empty load, cached launch, timeout, offline, 401, 429, empty 200, then recovery. Expect distinct loading, error and fresh states. | Fail QA08, QA10 |
| Pause and remove | Disable, overlap wake, timer, card and menu refresh, delete mid-flight, restart. Expect no paused requests, orphan samples or late writes. | Fail QA11–12 |
| Desktop controls | Left/right click, Refresh, Add, Settings, Quit, shortcuts, keyboard expansion, VoiceOver, login approval and revocation. | Partial wiring. QA13, QA15. Native behavior pending. |
| Install, upgrade and remove | Clean install, upgrade existing data, interrupted update, relaunch at login, remove and reinstall. Verify retention choices, no stale login item and no unrelated deletions. | Build only. QA01–02, QA16. Installed lifecycle pending. |
| Compatibility and locale | macOS 14 and current supported systems, supported architectures, light/dark, long Unicode labels, decimal-comma locale, RTL, time zone and DST changes. | English baseline images only. Other checks pending. |

## Confirmed defects

### P0 · Data loss or unusable startup

- **QA01 · Startup replaces recoverable accounts.** With a malformed or incompatible accounts file and one discoverable profile, decoding returns the same empty array as a clean install. Startup discovers, saves over the file and starts polling. An intentionally empty list also repopulates. Explicit Scan merges all candidates immediately. Distinguish missing, empty and invalid stores, preserve original bytes, offer recovery and require selection before saving or polling. `ProfileStore.swift:33–48`, `UsageMonitorEngine.swift:46–55,65–68,285–291`, `AccountDiscovery.swift:38–59`.
- **QA02 · Duplicate cache entries prevent launch.** Repeat a valid snapshot UUID in the cache and reopen. The unique-key dictionary initializer traps during engine initialization. Validate and deduplicate by newest valid timestamp or quarantine the cache and start without it. `UsageHistoryStore.swift:32–39`, `UsageMonitorEngine.swift:54`.
- **QA03 · Verify changes a saved secret before consent.** Edit a manual token, enter a replacement, Verify, then Cancel. Draft construction writes to the existing key even if verification fails. Verification also writes live snapshots, history and potentially the saved identifier. Stage credentials and results separately, commit only on successful Save and surface storage denial. Cancel must leave all four stores unchanged. `AddEditAccountSheet.swift:217–238,258–294`, `KeychainHelper.swift:30–53`, `UsageMonitorEngine.swift:196–220`.

### P1 · Incorrect results or major workflow failures

- **QA04 · Demo can clear a real pin and fetch live data.** Pin a real account, preview, then pin a demo card. Its synthetic ID matches no saved row, so the pin loop clears every real pin. Card Refresh also bypasses demo mode. Route demo actions to isolated state and reject live operations on synthetic IDs. `PopoverDashboardView.swift:285–296`, `UsageMonitorEngine.swift:144–159,259–268,348–373`.
- **QA05 · Unsupported or missing credentials can select someone else.** A nonblank label enables Add with an empty token. Choose Muse manual token and the default CLI runs. Request a missing Antigravity file key and the first account can supply credentials. Validate required fields and provider capabilities before Add or Verify. Require an exact match or show a selection error. `AddEditAccountSheet.swift:125–129,234–239,282–294`, `MuseProbe.swift:32–46,140–153`, `AntigravityProbe.swift:75–90`.
- **QA05a · Provider edits reuse the original session.** Change an existing browser-connected Codex profile to Claude and save. The web session key still uses the same UUID. Claude loads the prior provider's credentials. Require a new connection on provider change and bind stored sessions to their provider. Test with separate fake credential stores and zero outbound traffic. `AddEditAccountSheet.swift:51–62,106–116,275–278`, `WebSessionPayload.swift:35–37`, `ClaudeProbe.swift:36–50`.
- **QA06 · Sign-in commits prematurely.** Deny Terminal automation or cancel while OAuth usage verification waits. CLI errors are discarded, and both paths can already have saved a changed profile. Re-Verify starts a separate task that Cancel does not own. Hold changes until verified, check save outcomes and cancel all work for the attempt. `AccountSignInView.swift:155–169,324–342,365–385,403–424`.
- **QA07 · Pinned headline can represent another account.** Check Pin in two editors in succession. Both flags persist. Pinned style picks the first usable pin and silently switches to the tightest other account if the pin fails. Enforce one pin on every save and show unavailable when that account lacks fresh data. `AddEditAccountSheet.swift:305–313`, `UsageMonitorEngine.swift:165–178,309–332`.
- **QA08 · Offline activity and stale cache look like live quota.** With one recent local Codex session and failed HTTP, the fallback converts one file to 8% used. The default headline becomes 92% left and verification succeeds. A cached success older than the 35-minute threshold also qualifies. Keep activity separate, expire headline values and require fresh provider evidence. `CodexProbe.swift:19–26,236–265`, `UsageSnapshot.swift:85–89,142–144`, `UsageMonitorEngine.swift:220–228,308–341`.
- **QA09 · Remaining bars show consumption.** Both demo renders show Claude at 14% left with roughly 86% fill. Changing mode alters only text. Apply one direction consistently to percentage, bar, gauge and pace marker, with explicit units. `PaceBarView.swift:18–24,64–82`, `StatusBarController.swift:96–104,139–145`.
- **QA10 · Empty success verifies.** Return HTTP 200 with an empty JSON object for Codex, Claude, Grok or Muse, or empty models for Antigravity. Parsers can return zero windows with OK status. Verify accepts that status alone. Validate meaningful provider payloads and distinguish unavailable quota from successful verification. `CodexProbe.swift:213–226`, `ClaudeProbe.swift:253–262`, `GrokProbe.swift:224–235`, `MuseProbe.swift:127–136`, `AntigravityProbe.swift:178–211`, `UsageMonitorEngine.swift:220–228`.
- **QA11 · Pause and delete lose races.** Save with Enabled off and an unconditional refresh still starts. Force refresh during another request, delete, then release the older response. Results restore removed cache and history entries. Coalesce by account, invalidate work on edit, pause, removal and stop, and recheck identity before applying results. `UsageMonitorEngine.swift:70–73,96–141,144–177,242–257`, `StatusBarController.swift:82–90,208–210`.
- **QA12 · Removal can destroy a credential while retaining the profile.** Make profile storage unwritable and click Trash. The engine deletes the token first and suppresses profile-save failure. Restart can restore a broken profile. Confirm removal, persist reversibly, check cleanup results and expose retry. `SettingsView.swift:184–190`, `UsageMonitorEngine.swift:242–257,294–296`.

### P2 · Moderate

- **QA13 · Hidden actions and false empty state.** Card expansion is tap-only. Filtering to a provider and removing its last visible account leaves the filter selected. The dashboard says no accounts exist even with other accounts present. Use a semantic disclosure control, reset invalid filters and distinguish paused accounts. `AccountCardView.swift:82–85,132–179`, `PopoverDashboardView.swift:13–20,42–45,82–84,302–308`.
- **QA14 · Failed scans report success.** Deny directory access on an otherwise empty fixture. An empty result becomes “All local accounts are already tracked.” Return distinct denied, none found and duplicate outcomes across scan entry points. `AccountDiscovery.swift:132–139`, `PopoverDashboardView.swift:383–389`.
- **QA15 · Login-item failures are silent.** Reject registration. The switch resets without explaining recovery. Reopening reuses the window and its stored state. Reconcile actual service status on activation and show approval or failure guidance. `SettingsView.swift:9,75–87`, `StatusBarController.swift:230–235`.
- **QA16 · Packaging can claim success after signing fails.** A nonzero signing result is suppressed before the success message. Fail the build on signing errors, verify the bundle and distinguish local ad hoc builds from distributable artifacts. `build-app.sh:51–58,67–69`.
- **QA17 · Excess history writes.** Supply 12 successful accounts in one batch. Each record saves the entire history, yielding 12 flushes instead of one. Collect changes and flush once. Assert write counts independently of elapsed time. `UsageMonitorEngine.swift:127–141`, `UsageHistoryStore.swift:68–105`.

## Potential concerns and P4 options

**Potential concerns.** Check real keyboard focus and VoiceOver, especially the scrolling provider strip with Muse partly outside both demo renders. Check sparse trend accuracy because horizontal position uses sample index (`SparklineView.swift:67–77`). English strings, fixed dollar formatting and absent localization resources leave regional presentation unverified (`AccountCardView.swift:233–242`, `PaceCalculator.swift:58–84`).

**P4 options.** Show the tracked time span beside each trend and the installed version and build in About to make support reports reproducible.

## Required evidence before reconsideration

Automate the matrix with disposable stores, credential doubles, delayed probes, fake clocks and explicit request/write counters. The original fake-home and verification tests can still reach host discovery (`MultiAccountStoreTests.swift:42–83,103–119`, `AccountDiscovery.swift:38,96`). Isolate those dependencies first. Repeat the same 11 × 12 benchmark at ≤3.9908 ms median, one active fetch per account and one history flush per batch. Measure cold launch, idle CPU, energy and peak app memory separately.

Keep distribution blocked pending supported-system installation, update, removal, signing identity, notarization, provider journeys, native keyboard and assistive testing, and independent candidate retest. No corrected version was assessed.

## Round one challenge

**SRE REL-05 and REL-04 · A late refresh can recreate a deleted credential.** Checking the profile revision when the engine receives a snapshot is too late. In a static walkthrough of `3dea6f5`, deletion clears the secret (`UsageMonitorEngine.swift:242–251`), but a pending Codex refresh saves inside the probe before returning (`CodexProbe.swift:60–63`, `OAuthManager.swift:385–397`). The save can add the missing item again (`WebSessionPayload.swift:35–47`, `KeychainHelper.swift:44–53`). Serialize credential writes with removal and validate the profile revision at that write. In a fake store, hold refresh until deletion succeeds, then release it and restart. Require zero subsequent secret writes and no restored credential, cache or history. Test pending.

## Round 2 · Independent QA retest of `4e7d451`

**70/100, up from 35. Blocked · VERIFICATION INCOMPLETE.** A refresh after successful cleanup can erase an unrelated paused account’s history. Cancel can also strand a newly staged credential. Both reproduced with isolated fixtures.

### Quality against the original four checks per criterion

| Criterion | Points | Material change and limit |
|---|---|---|
| First use and account selection | 5 + 5 + 4 + 4 = **18/20** | Inert welcome, explicit selection, preview isolation and delayed result rejection. Native scan permission paths pending. |
| Account changes | 4 + 4 + 3 + 3 = **14/20** | Provider locked on edit, fresh credential keys and pre-save validation. Failed rollback still leaves residue. |
| Reading and controlling quota | 4 + 4 + 3 + 4 = **15/20** | Remaining fills agree, stale readings show Retry, pin and filter recovery improved. Live menus and login approvals pending. |
| Failures and lifecycle | 4 + 3 + 3 + 2 = **12/20** | Offline states, coalescing and startup protection improved. Unsupported intervals and post-recovery data loss remain. |
| Regression and distribution | 4 + 3 + 4 + 0 = **11/20** | Broader automation, offscreen interactions and locally verified packaging. Installed lifecycle untested. |

### Assigned verification

Source lines refer to `4e7d451`. Log lines below refer to `Evidence/gate`. Additional results are my executed simulations with disposable stores, a synthetic probe and in-memory credential doubles.

| ID | Result | Evidence and remaining risk |
|---|---|---|
| ST-01 | **Verified** | Missing and empty lists stayed inert. Truncated, mixed valid/unknown-provider and permission-denied files rejected saves on both opens with identical bytes. Restored data reopened without import. `ProfileStore.swift:72–78,95–107`, `UsageMonitorEngine.swift:71–76,495–506`, `debug.log:81,98,106`. |
| ST-02 | **Partial** | No launch trap or profile change in eight legacy and format-2 duplicate fixtures, each reopened twice. Newest won in either order. Tied timestamps kept the first row, so reversing the pair changed usage from 10% to 70%. Isolate contradictory ties or define an order-independent rule. `UsageHistoryStore.swift:47–69`, `debug.log:104` covers distinct dates only. |
| ST-03 | **Partial** | Starts and restarts survived 1e20, 0, −1, 30, 60 and 900 seconds with unrelated preferences intact. Zero and −1 each polled twice within 16 seconds including launch. The extreme value schedules 86,400 seconds. None of those invalid values matches the picker. Normalize to a supported default before binding and scheduling. `UsageMonitorEngine.swift:163–173`, `AppSettings.swift:80–86`, `SettingsView.swift:67–71`, `debug.log:70`. |
| ST-04 | **Partial** | Draft verification no longer writes live results. Cancel during manual replacement preserved the saved key and byte-identical profiles, history and cache. Cleanup denial left an extra key (QA-R2-02). `UsageMonitorEngine.swift:301–310`, `AccountConnection.swift:92–130`, `debug.log:11–23,128`. |
| ST-05 | **Partial** | Durable removal precedes last-reference cleanup. Shared, restored, replaced and external references have regression coverage. Retrying a failed read still permits data loss (QA-R2-01). `ProfileStore.swift:108–151`, `debug.log:75–89,100,124`. Renewal now compares the prior payload under lock and only updates an existing item (`KeychainHelper.swift:79–107`). The delayed usage test does not exercise delayed renewal. |

### Newly confirmed defects

- **QA-R2-01 · P0 · Unrelated history lost after Retry Cleanup.** Seed active A, paused B with a recent 73% sample and C. Commit C’s removal and simulate interruption before cleanup. Deny reads to the history file during engine construction, restore access, then retry. Cleanup cleared its pending flag and B was still on disk. One successful refresh of A erased B’s sample on reopen. Repeating with the snapshot file erased B’s cached reading. Both profiles survived. Failed loads leave empty maps, retry repairs disk alone and the next flush replaces the entire map (`UsageMonitorEngine.swift:80–94,286–296,436–449`). Block writes per unreadable store until reloaded and merged. Extend `EngineCleanupTests.swift:92–115` through retry, polling and a second reopen.
- **QA-R2-02 · P1 · Cancel can strand a secret.** Cancel during an accepted fake credential write and deny rollback removal. One extra key remained with no pending cleanup after restart. Allowing removal left zero extras. Rollback throws without journaling and the canceled editor suppresses that error (`AccountConnection.swift:114–130`, `AddEditAccountSheet.swift:308–324`). Record the staged key before writing, reconcile against durable references and expose retry even after closure.

### Coverage, regressions and decision

I reviewed the baseline diff, all 22 candidate renders and the supplied logs. I reran 34 selected XCTest cases with `swift test --skip-build` (zero failures) and repeated the additional simulations using core sources streamed from Git at `4e7d451` after the working tree changed. No live accounts, Keychain or application launch. The four supplied runs contain the same 86 passing cases (`debug.log:226`, `release.log:230`, `address.log:236`, `thread.log:236`). The earlier error-message regression in `round2.log:96–98` passed on retest (`retest.log:95`, `debug.log:112`). The held Grok test confirms one concurrent request per synthetic account (`ProviderSafetyGrokTests.swift:31–49`, `debug.log:178`).

Both demo themes show 78% longer than 36%. Failure and paused renders distinguish Retry, Edit Connection and Manage Accounts. The offscreen dashboard passed 40 checks (`ax.log:34–55,127–159,185–209`). The local arm64 bundle verified and simulated signing denial exited 9 without a bundle (`package.log:20–30,38–45`).

The 11-refresh median was 0.822 ms with separate single-flush coverage (`render.log:1`, `debug.log:68`). I recomputed matched 12-account medians from `Evidence/Performance/stages.csv` and confirmed unchanged core since `387a063`. Refresh improved from 7.913 to 1.200 ms, while construction increased from 0.551 to 0.627 ms and reopening from 0.594 to 0.661 ms.

**Confidence is high for these isolated reproductions and limited for desktop behavior.** Require both fault tests, held renewal across deletion, native window cancellation, keyboard and VoiceOver, login and provider journeys, locale and supported-system checks, signed installation, upgrade, rollback, removal and notarization before release.

## Round 3

**87/100 · Blocked · VERIFICATION INCOMPLETE.** I compared `544ba1d` with `4e7d451`, reran 58 selected XCTest cases offline with zero failures and repeated the fault simulations using the exact candidate core from Git, disposable files, fake credentials and synthetic probes. The six assigned defects passed within that scope.

| Original criterion | Scores in original order | Evidence and limit |
|---|---|---|
| First use and account selection | 5 + 5 + 4 + 5 = **19/20** | Preview blocks new scans and authorization. Native permission prompts and an in-flight scan remain untested. |
| Account changes | 5 + 4 + 4 + 5 = **18/20** | Invalid drafts fail early. Replacement rollback survives restart. Live identity and sheet closure remain open. |
| Reading and controlling quota | 5 + 4 + 4 + 5 = **18/20** | Pin survives reorder and restart. All 26 final renders reviewed. Both themes pair 14% left with 86% used and distinguish Retry from Edit Connection. Native menu behavior remains open. |
| Failures and lifecycle | 5 + 5 + 4 + 4 = **18/20** | Check time survives offline restart. Recovery preserves readings but leaves a misleading notice. Physical interruption remains open. |
| Regression and distribution | 5 + 4 + 5 + 0 = **14/20** | Four matching XCTest runs, offscreen controls and local packaging. No installed lifecycle credit. |

| ID | Result | Independent verification |
|---|---|---|
| ST-01 | Verified | Missing and empty lists stayed inert. Truncated, mixed incompatible and denied profiles resisted saves on two opens with unchanged bytes. Restoring the valid list recovered the account. `ProfileStore.swift:80–86,165–176`. |
| ST-02 | Verified | Eight legacy and format-2 cases, each opened twice. Both orders isolated conflicting 10% and 70% ties and retained the newer 70% when dates differed. Profile bytes stayed intact. `UsageHistoryStore.swift:63–82`. |
| ST-03 | Verified | Two starts each preserved privacy, trend choice and all five valid intervals. 1e20, zero and −1 each displayed 60 seconds in the settings model and made 1, 1 and 2 cumulative calls at 16, 32 and 62 seconds, matching the 60-second control. `ProfileStore.swift:231–236`, `UsageMonitorEngine.swift:191–201`. |
| ST-04 | Verified | QA-R2-02 resolved. Cancel during replacement left three files byte-identical and the original key intact. Denied rollback stayed pending across restart. Two retries after restoring access left only the original key. `AccountConnection.swift:92–131`, `debug.log:19–31,340–348`. |
| ST-05 | Verified | Eight cleanup tests cover durable removal, interruption, protected references and retries. Late renewal after removal or replacement performed only a read. Late probe completion restored no account or readings. `ProfileStore.swift:178–224`, `CredentialPersistenceTests.swift:112–121`, `debug.log:92,126–140,151`. |
| ST-45 | Verified | QA-R2-01 resolved. Denied, truncated and future-format files retained exact bytes during polling for both stores. After restore, retry and refresh, two reopens retained active A at 28% and paused B at 73% with C absent. Denial also passed with retry before polling. `UsageMonitorEngine.swift:96–121,319–334,497–509`. |

**QA-R3-01 · P2 · Stale recovery advice.** In both denied-read cases, restoring access and choosing Retry Cleanup before polling cleared the pending flag. Even after successful refresh and verified disk recovery the model still instructed the user to restore the file. Retry clears only the generic cleanup message. Clear each resolved storage warning independently and assert unrelated errors survive (`UsageMonitorEngine.swift:85–89,332–334,504–509`, `SettingsView.swift:18–25`).

**Supplied evidence.** `Evidence/verdict` records the same 134 passes in debug, release, Address and Thread Sanitizer runs. Grok peaked at one simulated request per account across competing triggers (`ProviderSafetyGrokTests.swift:31–49`, `debug.log:211–215,240`). Dashboard passed 40 checks, controls 50 and window doubles 40 plus the negative routing control. Privacy changed twice despite false AXPress returns (`controls.log:116–119`). I verified the performance checksums and recomputed the 12-account, 24-sample medians. Refresh improved from 10.629 to 2.080 ms against baseline while construction and reopening rose by 0.272 and 0.209 ms.

The ad hoc arm64 bundle, relative destination, rejected signing and three isolated starts have receipts (`package.log:20–27,45`, `relative.log:12`, `launch.log:2–5`). I launched no app. Require live provider and Keychain journeys, sign-in, login and wake, real windows, keyboard and VoiceOver, locale and supported OS checks, identity signing, notarization, installed upgrade, rollback and removal before release.

## Round 4

**19 + 18 + 17 + 17 + 14 = 85/100 · Blocked · VERIFICATION INCOMPLETE.** I compared `544ba1d` with `2ced119`, confirmed production sources match `0216307` and reran 70 selected XCTest cases offline with zero failures. Additional simulations used the frozen Git sources, temporary stores and synthetic probes. Log references below use `Evidence/close` unless specified.

| Original criterion | Points | Basis |
|---|---|---|
| First use and account selection | 19/20 | Partial scans preserve selection. Late results after cancel or preview are ignored in window doubles (`windows.log:33–58`). Native prompts pending. |
| Account changes | 18/20 | Queued reconnect cancels correctly. Real identity and sheet closure remain untested. |
| Reading and controlling quota | 17/20 | Down one for a wrong restored headline. Distinct pins and gap announcements passed (`disclosure.log:53–102`). |
| Failures and lifecycle | 17/20 | Down one for mixed history across restarts. Single-file advice improved. |
| Regression and distribution | 14/20 | Four matching 155-case passes and verified ad hoc packaging. Installed lifecycle still earns zero. |

| ID | Result | Evidence |
|---|---|---|
| ST-01 | Verified | Two opens each. Missing and empty stayed inert. Truncated, mixed and denied files resisted saves byte-for-byte and recovered on restoration. |
| ST-02 | Verified | Eight fixtures across both cache formats and orders. Ties isolated, newest retained and profile bytes unchanged on two opens. |
| ST-03 | Verified | Sixteen starts. All five supported intervals survived, 1e20, zero and −1 normalized to 60 seconds and unrelated preferences survived. |
| ST-04 | Verified | Changed drafts stayed isolated. Cancellation, denied rollback, restart and queued invalidation passed (`debug.log:179,215–217,377–385`). |
| ST-05 | Verified | Eight cleanup cases plus late renewal and deletion passed (`debug.log:81,126–141,151`). |
| ST-45 | Verified | All 48 denied, malformed or future-format scenarios preserved affected bytes during polling. All 96 reopens retained A’s 11→28%, paused B’s 73% and the expected presence or absence of C. |
| ST-55 | Open | Full recovery cleared file warnings and retained the unrelated settings error in all 48 cases. With C’s removal pending and both files unreadable, restoring either file and pressing Retry Cleanup pruned C from it but still named both files in 12/12 cases. An active poll corrected this. With all accounts paused even Refresh left both warnings. Recheck each readable file despite other pending cleanup (`UsageMonitorEngine.swift:172–180,671–678`). |

**QA-R4-01 · P1 · ST-46 variant reproduced on both revisions.** Scan a synthetic `.codex-work` folder without a saved email. Make the cache unreadable, poll Work at 28% used, stop and restore a 25-minute-old Personal cache at 11% under the same ID. Both reopens showed 89% left and combined Personal’s 11% with Work’s 28%. The next Work poll was rejected. Restoring before stop kept 72% left but still mixed the trend. A saved Work email prevented mixing. Bind recovery to the verified response identity when discovery supplies none, and withhold conflicting readings through restart (`AccountDiscovery.swift:74–85`, `UsageMonitorEngine.swift:128–169,378–389,420–423`).

**Test strength and limits.** The earlier positive fixture now uses a provider-bound key and legacy negative coverage remains (`qualify/initial.log:198–201`, `debug.log:184,331,372`). The missing descendant marker at `qualify/descendant-failure.log:66` remains unexplained. The new release handshake preserves the 400 ms timeout, exit 7, stdout and survival checks. Three supplied repeats and my rerun passed. Add an elapsed-time assertion to catch late success (`CLIShutdownTests.swift:67–94`).

I recomputed paired full-history 48-account medians. Refresh rose from 16.591 to 16.909 ms and construction from 13.496 to 15.537 ms. Hosted checks still report two false privacy presses (`controls.log:116–119`). Require corrected recovery tests, live provider and Keychain journeys, native keyboard and VoiceOver, login and wake, supported OS and locale checks, distribution signing, notarization, installation, upgrade, rollback and removal.

## Round 5

**19 + 18 + 17 + 17 + 14 = 85/100 · Blocked · VERIFICATION INCOMPLETE.** I compared `2ced119` with frozen `9332820` and reran 78 selected XCTest cases offline with zero failures. The original Round 4 reproductions passed. The score holds because two related failure paths still give users the wrong account or recovery advice.

| Original criterion | Points | Evidence and limit |
|---|---|---|
| First use and account selection | 19/20 | All 15 hosted discovery checks passed, including explicit import after rescan. Native permission prompts remain untested. |
| Account changes | 18/20 | Draft isolation and rollback passed again. Live identity and window closure remain unverified. |
| Reading and controlling quota | 17/20 | All 37 hosted retry checks passed. A restored headline can still show another account’s quota. |
| Failures and lifecycle | 17/20 | Both repair orders work outside Preview. Preview still leaves misleading warnings. |
| Regression and distribution | 14/20 | Four matching 172-case runs and 16 packaging contention checks passed. No installed lifecycle credit. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-45 | Verified | Across 96 active or paused simulations, denied, malformed and future-format stores retained their bytes until repair. All 192 reopens preserved B’s 73%, A’s expected readings and C’s removal where requested. |
| ST-46 | Open | QA-R4-01 passed all 16 ordinary percentage cases across both cache formats, repair timings, saved email states and matching or conflicting owners. Balance-only and denied profile saves still reproduced wrong ownership. |
| ST-55 | Open | All 24 two-file repairs with pending removal outside Preview immediately named only the outstanding file. Unrelated settings advice survived. All four additional Preview tests still named both repaired files. |

**ST-46 · P1.** Discover a synthetic Codex Work folder without a saved email and damage its cache. Return a valid Work balance of $8 without a percentage, or return 28% used while denying access to `accounts.json`. Restore access and Personal’s 11% cache after stop. In both formats, two reopens showed 89% left and the next Work poll was rejected. Restoring before stop mixed Personal’s 11% with Work’s 28% on the next poll. Record verified ownership independently of sample creation and quarantine conflicting data if saving the owner fails (`CodexProbe.swift:170–198`, `UsageMonitorEngine.swift:121–160,419–443,748–766`).

**ST-55 · P2.** Enter Preview with both stores damaged, restore either file and retry, then repeat for the other. Disk cleanup succeeded and the pending flag cleared. With all accounts paused, both warnings survived exiting Preview and refreshing. Reconcile live storage separately from preview data and reload on exit even without a poll (`SettingsView.swift:18–26,84–86`, `UsageMonitorEngine.swift:118–119,449–451,694–702,826–840`).

Both residuals also reproduced on `2ced119`. Add these cases before sign-off. Supplied `Evidence/finish` logs retain two false privacy AXPress results (`controls.log:116–119`). I recomputed paired 48-account refresh medians from `Evidence/Performance/finish` at +2.7% with 24 samples and −1.1% with 144. Live provider and Keychain journeys, native keyboard and VoiceOver, login and wake, locale and OS coverage, distribution signing, notarization, installation, upgrade, rollback and removal remain open.

## Round 6

**19 + 18 + 17 + 18 + 14 = 86/100 · Blocked · VERIFICATION INCOMPLETE.** I compared `9332820` with frozen `efd775d`. All 86 selected XCTest cases passed in a separate scratch build, including 23 reading recovery cases. I independently tested the candidate core with disposable stores, synthetic folders and provider replies. ST-01 through ST-05 retain their previous, limited verification.

| Original criterion | Points | Change and evidence |
|---|---|---|
| First use and account selection | 19/20 | Discovery and consent still pass offscreen. Native prompts remain open. |
| Account changes | 18/20 | Rename after reorder passes and conflicting edits are rejected. Window doubles preserve distinct drafts through Preview. |
| Reading and controlling quota | 17/20 | Retry timing and Settings labels improved. Changing the source during recovery still risks displaying another account’s usage. |
| Failures and lifecycle | 18/20 | Up one for independent file recovery during Preview, including paused accounts. |
| Regression and distribution | 14/20 | Matching 182-case debug, release and sanitizer passes. Local ad hoc packaging passed. No installed lifecycle credit. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-45 | Verified | All 192 repair cases preserved damaged bytes until repair. Across 384 reopens, the paused sibling retained 73%, active or paused readings matched expectations and removed accounts stayed absent. |
| ST-55 | Verified | All 96 Preview cases and 96 ordinary controls passed. Both repair orders cleared only the repaired filename, including 48 two-file cases with pending removal. Preview stayed isolated and exiting restored live readings before any further poll. No sample IDs reached disk. `UsageMonitorEngine.swift:163–218,504–520,757–765,895–902`. |
| ST-46 | Open | All 160 same-source trials passed across legacy and versioned caches, both restore orders, saved or missing email, matching or conflicting owners, credits or percentage, profile denial, damage, broken journal and rename. Both headline modes, 320 reopens and the next Work poll passed. A changed folder exposed the regression below. |

**QA-R6-01 · P1 · Pending identity follows a replacement folder.** With Work’s cache unreadable, damage the account file, poll Work and stop. Restore a Personal folder and its cache under the same Codex UUID without a saved email. In all four combinations of cache format and Work response ($8 balance or 28% used), two reopens wrote Work’s email onto Personal and rejected the next Personal poll. Percentage cases showed Work’s trend. Changing the folder before shutdown also produced a 72% left headline for Personal. Explicit Personal email controls passed. The same four post-stop restores on `9332820` accepted Personal.

The pending owner lacks the original folder. On restart the comparison uses the restored profile as its own reference (`UsageSnapshot.swift:162–174`, `UsageMonitorEngine.swift:112–146,472–479`, `ProfileStore.swift:231–246`). Bind pending identities to the original source. On mismatch, withhold its readings and require fresh verification. Retest replacement, rename and reorder separately.

**Limits.** Supplied `Evidence/r6` runs passed 56 controls, 41 retry and 81 routing checks. Two privacy AXPress calls still returned false (`controls.log:119,121`). Live providers and Keychain, native keyboard and VoiceOver, login and wake, OS and locale coverage, signing, notarization, installation, upgrade, rollback and removal remain unverified.

## Round 7

**19 + 17 + 18 + 18 + 14 = 86/100 · Unchanged · Blocked · VERIFICATION INCOMPLETE.** I compared `efd775d..4c8e2c8` and ran isolated simulations against the candidate debug core with disposable stores, synthetic probes and no credential access. ST-01 through ST-05, ST-45 and ST-55 retain their prior scope and limits.

| Original criterion | Points | Change and evidence |
|---|---|---|
| First use and account selection | 19/20 | Supplied discovery and first-use checks remain green. Native consent remains open. |
| Account changes | 17/20 | Down one for lost readings after a rejected folder edit. |
| Reading and controlling quota | 18/20 | Up one for restored balance age during waits. I inspected both appearances at ten minutes and one hour, plus the Claude prerequisite. |
| Failures and lifecycle | 18/20 | Pending ownership survives interrupted restores. A separate stale edit can still poison the next restart. |
| Regression and distribution | 14/20 | Supplied `Evidence/r7` runs passed 188 tests each in debug, release and both sanitizer configurations. No installed lifecycle credit. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-46 | Verified | 48 missing, damaged, empty or partial list trials, 108 folder replacements and six explicit removals passed. I crossed Codex percentages and balances, Muse, both cache formats and headlines. Early and late replacements withheld old data through a failed poll, including 36 older pending records without fingerprints. Personal’s 11% and the paused sibling’s 73% survived two reopens. The two earlier ownership failures in `source-before.log` pass in `source-after.log`. |
| ST-69 | Partial | All 60 stale pin, reorder, delete, rename and pause attempts preserved the repaired account file byte for byte and prompted reopening. Current pin, reorder and rename then worked. Rejected source edits still overwrite readings. |

**QA-R7-01 · P1 · A rejected folder edit restores the wrong readings.** On both revisions I used two engines sharing a fixture and the editor’s `AccountConnection.save` path. Start with Work at 28% used and no saved email. Save Personal at 11% from the second engine, then submit another folder from the stale first engine. All four rejected folder saves per revision kept Personal’s profile but replaced its cache and chart with Work’s 28%. With a returned email, Codex and Muse reopened blank. Without one, both showed **72% left instead of 89%** and rejected Personal’s next poll. Four rename-only controls per revision preserved 11%.

`UsageMonitorEngine.swift:736–748,883–889` clears readings before checking for a conflict and restores stale memory on failure. Check the expected profile under the same lock before touching either store and roll back from current disk contents. Repeat both editor paths and require unchanged files on rejection.

**Limits.** Supplied retry, controls and routing checks passed 71, 56 and 81 assertions. Two privacy AXPress calls still returned false. Live providers, Keychain, keyboard and VoiceOver, login and wake, OS and locale coverage, distribution signing, notarization, install, update, rollback and removal remain unverified.

## Round 8

**19 + 19 + 18 + 18 + 14 = 88/100 · Up 2 · Blocked · VERIFICATION INCOMPLETE.** I reviewed `4c8e2c8..306b2da` and ran isolated simulations linked to the frozen debug core. ST-01 through ST-05, ST-45, ST-55 and unaffected Round 7 checks carry forward within their original limits.

| Original criterion | Points | Change and evidence |
|---|---|---|
| First use and account selection | 19/20 | Supplied discovery and helper checks passed. Native consent remains open. |
| Account changes | 19/20 | Up two for preserving newer readings on acceptance, rejection and rollback. |
| Reading and controlling quota | 18/20 | All eight supplied balance layouts fit. Older caches can still give both headline modes the wrong quota. |
| Failures and lifecycle | 18/20 | Interrupted recovery improved. Upgrading after a list-only restore remains unsafe. |
| Regression and distribution | 14/20 | Supplied `Evidence/r8` logs show 198 passes each in debug, release and both sanitizer runs. No installed lifecycle credit. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-74 | Verified | QA-R7-01 and rename controls passed 16/16 through the editor save path. In 40 additional reconnects, eight accepted saves kept the paused sibling’s exact 16 → 48 → 73 series. Eight conflicts and 24 denials across the three files preserved all three byte for byte. Mock credential rollback, two reopens and later refresh passed. |
| ST-69 | Verified | All 60 stale pin, move, delete, rename and pause attempts preserved the repaired files and prompted reopening. Fresh pin, reorder and rename worked. ST-74’s linked sibling check passed. |
| ST-46 | Partial | Passed 120 interrupted restores including absent and sibling-only caches, 108 pending replacements, six removals and 28 current-writer controls. Shared-email migration with a pending record also passed. Older readings without source evidence still crossed folders. |

**QA-R8-01 · P1 · ST-46 migration.** I generated fixtures with the actual `efd775d` and `4c8e2c8` cores and opened them at `306b2da` in both cache formats. After binding cleared pending ownership, replacing only the list under the same UUID without email exposed Work’s 72% left or $8 and rejected Personal’s next check in 12/12 Codex and Muse trials. In 12 more Claude and Cockpit trials with no email or a shared email and reused selector, the old 28% joined Personal’s 11% through two reopens. Changing selector case excluded Work.

`UsageMonitorEngine.swift:200–209,228–239,285–295,530–536` accepts ambiguous older snapshots and uses them to validate history or infer identity. Withhold those readings and trends until the current source verifies. Retest both older writers alongside unchanged-source controls.

**Limits.** Two privacy AXPress warnings persist. Live providers, Keychain, keyboard and VoiceOver, login and wake, OS and locale coverage, signing, notarization, install, upgrade, rollback and removal remain unverified.

## Round 9

**19 + 19 + 18 + 16 + 14 = 86/100 · Down 2 · Blocked · VERIFICATION INCOMPLETE.** I compared `306b2da..7e5526a` and ran isolated simulations linked to the frozen debug core. Unaffected Round 8 results, including ST-01 through ST-05, ST-45 and ST-55, retain their prior limits.

| Original criterion | Points | Change and evidence |
|---|---|---|
| First use and account selection | 19/20 | No change to discovery or consent. |
| Account changes | 19/20 | All 16 editor cases and 40 reconnect controls passed again, including 24 denied writes and mock credential rollback. |
| Reading and controlling quota | 18/20 | Older snapshots stayed hidden in both headline modes. A separate history restore still mixes accounts. |
| Failures and lifecycle | 16/20 | Down two for confirmed loss when the cache becomes available after a successful poll. |
| Regression and distribution | 14/20 | Supplied `Evidence/r9` runs passed 204 tests each in debug, release and both sanitizer configurations. No installed lifecycle credit. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-74 | Verified | All 396 two-engine trials preserved newer sibling data through two reopens. I crossed Codex and Muse, both formats, accepted and rejected reconnects, metadata edits, independent replacement and no edit. Single refresh, Refresh All, stale checks, held polls, stop and expiry preserved 73 → 19 or correctly expired only 73. |
| ST-69 | Verified | Within those trials 220 stale pin, move, rename, pause and delete attempts left all three files byte-identical at rejection. Later polling or shutdown preserved the newer metadata and readings. |
| ST-46 | Partial | All 144 migration and control cases passed across actual writers `efd775d`, `4c8e2c8`, `306b2da` and `7e5526a`, including QA-R8-01. Restoring history alone still failed below. |
| ST-76 | Partial | Of 140 trials, 100 passed with intact, absent, empty, sibling-only or fully restored caches. The paused sibling retained 73 throughout. All 40 delayed removals or empty replacements lost the active account’s earlier point. |

**QA-R9-01 · P0 · ST-76.** Poll 73%, damage the cache, reopen and poll 91% in a later bucket. Disk still held both. Remove or empty the cache, then retry cleanup or quit. Only 91 remained through two reopens. The new point lacks a series fingerprint, so recovery ignores the earlier proof and clears the withheld prefix (`UsageMonitorEngine.swift:237–260,582–585,629–637`). Preserve independently verified prefixes through repair.

**QA-R9-02 · P1 · ST-46.** Restore only Work’s old history over Personal’s verified cache. Both pre-fingerprint writers mixed 28 → 11 in all 20 trials. Both newer writers excluded Work in all 20 controls. With no cache, changing the saved email at the same source also mixed 73 → 11 in 8/8 trials. Verify series ownership independently of a matching cache or path (`UsageMonitorEngine.swift:237–252`).

**Limits.** Two privacy AXPress warnings persist. Live providers, Keychain, keyboard and VoiceOver, login and wake, OS and locale coverage, signing, notarization, installation, upgrade, rollback and removal remain unverified.

## Round 10

**19 + 19 + 17 + 16 + 14 = 85/100 · Down 1 · Blocked · VERIFICATION INCOMPLETE.** I compared `7e5526a..0579243` and ran isolated simulations linked to the frozen debug core. Unchanged Round 9 coverage, including ST-01 through ST-05, ST-45, ST-55 and reconnect rollback, retains its earlier limits.

| Original criterion | Points | Evidence |
|---|---|---|
| First use and account selection | 19/20 | Ordinary first checks bound the reported identity. Migration has an exception below. |
| Account changes | 19/20 | Stale edits preserved profile bytes, order and ownership. |
| Reading and controlling quota | 17/20 | Down one for a confirmed menu and chart disagreement across restarts. |
| Failures and lifecycle | 16/20 | The original delayed repair passes. A same-interval update can still erase verified history. |
| Regression and distribution | 14/20 | Supplied `Evidence/r10` runs passed 210 tests each in debug, release and both sanitizer configurations. Installed lifecycle remains open. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-74 | Partial | All 240 pending-poll cases passed, including real clock, subsecond, exact ties, adjacent seconds, shutdown and expiry. Claude exports passed 48 older/newer controls but failed 10 of 24 ties. |
| ST-69 | Partial | All 150 stale metadata attempts and 30 rejected reconnects in the pending-poll matrix preserved files at rejection and metadata after restart. The linked Claude tie also failed after rejection followed by expiry. |
| ST-46 | Partial | All 50 history-only restores across five writers and 88 owner, provider, folder and matching controls passed. The first successful migration check can still leave a profile unnamed. |
| ST-76 | Partial | All 400 original and expanded repairs passed, including QA-R9-01, paused siblings, two reopens and expiry. The additional same-interval cases below failed. |

**QA-R10-01 · P0 · ST-76.** Poll 73 then 81 in separate intervals. Damage the cache and poll 91 in 81’s interval. Disk held [73, 91]. Repair with the original, empty, missing or sibling-only cache. After another check at 92, all 256 damaged cases retained only [92]. All 64 intact controls kept [73, 92]. The merge drops 81 and the only ownership evidence for 73. Preserve that evidence when replacing the newest point (`UsageMonitorEngine.swift:237–269,339–344`).

**QA-R10-02 · P1 · ST-46.** On unnamed upgrades from `efd775d` and `4c8e2c8`, poll Work at 73, remove the cache, then poll Personal at 91. All 12 trials persisted [73, 91] through two reopens. Twelve newer controls rejected Personal. Bind the newly verified owner before clearing withheld history (`UsageMonitorEngine.swift:581–587,674–679`).

**QA-R10-03 · P1 · ST-74.** Hold a 24% Claude export, commit 74% at the identical capture time, reconnect its sibling and release. Both menus showed 76% left while the chart ended at 74% used through two reopens. Prefer the committed observation on ties in both paths (`UsageMonitorEngine.swift:522–524,593–594,866–870`).

**Limits.** Two privacy AXPress warnings persist. Live providers, Keychain, keyboard and VoiceOver, login and wake, OS and locale coverage, signing, notarization, install, upgrade, rollback and removal remain unverified.

## Round 11

**85 → 87/100 · Up 2 · Blocked · VERIFICATION INCOMPLETE.** I compared `0579243..1f4a040` and ran isolated simulations against the frozen debug core. Unchanged Round 10 coverage, including history-only restores, rollback, ST-01 through ST-05, ST-45 and ST-55, retains its prior limits.

| Original criterion | Points | Evidence |
|---|---|---|
| First use and account selection | 19/20 | The revised switch guidance worked in six simulated Codex, Muse and Cockpit flows. Returning to Work and adding Personal separately preserved both histories. |
| Account changes | 19/20 | Stale edits protected the saved profiles. A later poll still risks a misleading quota. |
| Reading and controlling quota | 17/20 | The original tie now passes. Retry after an offline check can still split the menu and chart. |
| Failures and lifecycle | 18/20 | Up two for verified recovery of earlier points and first-owner binding after upgrade. |
| Regression and distribution | 14/20 | Supplied `Evidence/r11` logs passed 213 tests each in debug, release and both sanitizer runs. Installed lifecycle remains open. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-74 | Partial | All 240 pending-poll trials and 72 original Claude export trials passed, including QA-R10-03. Further checks found the retry failure below. |
| ST-69 | Partial | All 150 stale metadata edits and 30 rejected reconnects preserved files at rejection and profile order and ownership through restart. The linked reading failure recurred after 12 further rejected reconnects. |
| ST-46 | Verified | QA-R10-02 passed. All 120 trials across six actual writers bound Work, rejected Personal after cache loss and accepted Work again, including reused Cockpit keys and offline restarts. All 104 source, owner, provider and repeat-loss checks passed. |
| ST-76 | Verified | QA-R10-01 passed all 352 trials, including the 256 earlier failures, 64 intact controls and 32 two-file repairs. Updating 81 → 91 → 92 within one interval kept [73, 92] through two reopens. The paused sibling survived until expiry. |

**QA-R11-01 · P1 · ST-74.** Save a Claude export at 74% used. Fail the next check or remove or empty the cache. Return a 24% export captured at the same second or one second earlier. In 44/44 such trials both menu modes showed **76% left** while the chart ended at **74% used** through two reopens. This included 12 rejected sibling edits. All 40 intact-cache or newer-export controls agreed.

`UsageMonitorEngine.swift:539–546,591–615` compares capture times only against a usable snapshot. History still rejects the conflicting point. Check the latest verified observation before replacing either value. If only history remains, withhold a conflicting headline until a newer export arrives.

**Limits.** Two privacy AXPress warnings persist. Live providers, Keychain, native keyboard and VoiceOver, login and wake, OS and locale coverage, distribution signing, notarization, install, upgrade, rollback and removal remain unverified.

## Round 12

**87 → 88/100 · Up 1 · Blocked · VERIFICATION INCOMPLETE.** I compared `1f4a040..c5bc2be` and ran isolated simulations against the frozen debug core. Unaffected Round 11 evidence, including ST-01 through ST-05, ST-45, ST-55, account switching and rollback, retains its original limits.

| Original criterion | Points | Evidence |
|---|---|---|
| First use and account selection | 19/20 | Older Cockpit profiles now distinguish a saved email from an organization key. |
| Account changes | 19/20 | Rejected edits protected profile data. The linked quota check remains partial. |
| Reading and controlling quota | 18/20 | Up one for resolving all 44 prior retry failures. A valid second window can disappear on restart. |
| Failures and lifecycle | 18/20 | Replays and repeated outages preserved the trend through two reopens and a fresh poll. |
| Regression and distribution | 14/20 | Supplied `Evidence/r12` logs passed 218 tests each in debug, release and both sanitizer runs. The separate mixed-window test failed in `independent.log`. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-74 | Partial | All 84 QA-R11-01 trials passed. The same harness reproduced 44 failures on `1f4a040`. All 240 pending-poll checks passed, including ties, shutdown and expiry. See QA-R12-01. |
| ST-69 | Partial | All 150 stale metadata edits and 30 rejected reconnects preserved files at rejection and profile order and ownership on restart. The separate display regression also affected four rejected sibling edits. |
| ST-46 | Verified | All 60 upgrades from the actual `0579243` writer passed. With a cached Work email, Personal was rejected. With only Org or no email evidence, the first verified email started a separate trend. Repeat cache loss, offline checks and return to the bound account passed. |
| ST-76 | Verified | All 192 replay trials passed in both repair orders and cache-only recovery. All 96 repeated outages kept the middle observation, including shutdown before repair. I shifted the first synthetic point back one interval to exercise three intervals. |

**QA-R12-01 · P1 · ST-74.** First read a Claude export after its 80%-used window resets while another remains at 32% used. The initial **68% left** disappeared in both menu modes through two reopens and repeat polls. A newer export restored it. All 12 affected trials passed on `1f4a040` and failed on `c5bc2be`. All 36 lower-expiry, tied or unexpired controls passed.

`UsageMonitorEngine.swift:302–309,396–415,689–698` records the maximum at poll time but compares it against the maximum at capture time. Compare the same window at the same instant before suppressing a reading.

**Limits.** Two privacy AXPress warnings persist. Live providers, Keychain, native keyboard and VoiceOver, login and wake, OS and locale coverage, distribution signing, notarization, installation, upgrade, rollback and removal remain unverified.

## Round 13

**88 → 89/100 · Up 1 · Blocked · VERIFICATION INCOMPLETE.** Reviewed `c5bc2be..0f08842` and simulated against debug core `02246580fcc3`. Unaffected Round 12 results retain their original limits, including the 240 pending-poll cases.

**QA-R13-01 · P1 · ST-74.** Read a Claude export captured 120 seconds ago with both windows at 74% used. The fast window expired 60 seconds ago, so weekly supplies **26% left**. After a malformed export or missing or empty cache, change only weekly usage to 24% at the same timestamp. Both menus showed **76% left** through two restarts and refreshes. History stayed at 74% used.

All nine ties failed across unchanged, reconnected and rejected sibling edits. The 27 intact-cache ties and ±1 second controls passed. New 35% usage restored 65% left. Six direct file reproductions also failed.

`UsageMonitorEngine.swift:406–416,607–612,701–702` mistakes an equal expired percentage for proof of the original window. Store window identity and reset with the sample. Keep a proven weekly reading or withhold ambiguous ties.

| Original criterion | Points | Evidence |
|---|---|---|
| First use and account selection | 19/20 | Helper guidance and edit callbacks passed in both privacy states. |
| Account changes | 19/20 | Rejected edits preserved account files and order. |
| Reading and controlling quota | 18/20 | The original reset failure cleared. QA-R13-01 remains. |
| Failures and lifecycle | 19/20 | Up one for verified pause, recovery and Muse retry behavior. |
| Regression and distribution | 14/20 | Supplied `Evidence/r13` logs show 221 passes each in debug retry, release and both sanitizers. Dashboard AX passed 40/40. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-79 | Verified | REL-32 and QA-R12-01 passed all 12 former failures and 36 controls. First read, unchanged refresh and two reopens agreed across both cache formats. |
| ST-74 | Partial | All 84 original retries and 84 repeats with an expired 80% window passed. Matching expired and historical percentages exposed QA-R13-01. |
| ST-69 | Partial | Four prior rejected-edit failures cleared. Three new rejected-edit cases preserved files byte-for-byte at rejection but later displayed the conflicting quota. |
| ST-80 | Verified | CX28 retained 91% history over a 55% cache through two reopens. Neither Muse card claimed an inactive plan. |
| ST-81 | Verified | Both cards said “Check the Claude Code helper and folder.” Edit Connection fired once per press. |

### V2 extension

Six passes with pinned and lowest modes, used and remaining percentages, and offscreen accessibility checks.

| Additional workflow | Observed result |
|---|---|
| First read after reset, corrupt then restore twice | 68% left → blank → 68% left each time. Trend stayed at 32% used. |
| Pause across a timed reset and reopen | 20% left → hidden → 68% left on resume. The earlier 80% peak survived. |
| Public Muse CLI interruption | “Usage readings disagree.” Retry fetched 42% used once. Relaunch showed 58% left. |
| Private Muse web fixture interruption | “Couldn’t refresh.” Retry restored 58% left without revealing the label. |
| Public Claude setup without an export | Adding the fixture after Edit Connection restored 68% left on card and menu. |
| Private Claude export removed after success | No headline, path or account label. Restoring the file returned 68% left after restart. |

**Limits.** `CLIShutdownTests.swift:32` failed once after 5.779 seconds. All 20 supplied retries and my 12 isolated checks passed (mine took 0.222–0.433 seconds). Cause unknown. Two privacy AXPress warnings remain. Live providers, Keychain, native keyboard and VoiceOver, login and wake, OS and locale variants, signing, notarization, installation, upgrade, rollback and removal remain unverified.

## Round 14

**89 → 89/100 · Blocked · VERIFICATION INCOMPLETE.** Reviewed `0f08842..86c73a2` and ran isolated simulations against debug core `6f6555c41f27`. Unaffected Round 13 evidence and limits carry forward.

**QA-R14-01 · P1 · ST-74.** Read a two-minute-old Claude export with 80% fast usage, reset one minute ago, and 32% weekly usage. After an invalid or absent export or missing or empty cache, change only the fast reset to one hour ahead. Both menus switched from **68% to 20% left** while history stayed at 32% used. All 24 interrupted ties failed across both directions and three sibling edit outcomes. All 66 intact-tie and ±1 second controls passed. Eight direct file tests stayed wrong after restoring the original and reopening twice. A newer capture recovered.

`UsageMonitorEngine.swift:393–397,423–432,628–632` compares IDs and usage without reset times, then prefers the conflicting cached result. Store and compare reset instants as well. Let time advance against unchanged deadlines.

**Upgrade limitation.** Removing only `windowUsage` to simulate older history reproduced QA-R13-01 in four interrupted ties. The other 11 controls passed. When only a peak survives, withhold ambiguous replacement readings until a newer capture arrives.

| Original criterion | Points | Evidence |
|---|---|---|
| First use and account selection | 19/20 | Both helper edit actions passed. |
| Account changes | 19/20 | Stale edits preserved files and account order. |
| Reading and controlling quota | 18/20 | Percentage ties improved. Reset conflicts remain. |
| Failures and lifecycle | 19/20 | Reactivation and timed pause recovered. |
| Regression and distribution | 14/20 | Supplied `Evidence/r14` logs show 225 passes each in debug, release and both sanitizer runs. Installed lifecycle remains unverified. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-74 | Partial | All 105 percentage checks passed with new history, including nine prior failures and overlapping active windows. Reset ties remain open. |
| ST-69 | Partial | Three earlier rejected-edit failures cleared. Eight reset conflicts followed rejected edits. Files were byte-identical at rejection. |
| ST-79 | Verified | Eight genuine reset cases preserved weekly usage through interruptions, repeat refresh and two reopens. |
| ST-80 | Verified | All 18 Muse simulations passed across CLI, web and manual fixtures. Older or tied inactive status gave a retryable error. Newer inactive status remained authoritative. |

### V2 extension

All six workflows passed again. After corruption or a timed pause, both menu modes recovered 68% left. Eight offscreen Muse Retry presses each fetched once and restored 58% left through two reopens. Both Claude cards retained helper and folder guidance. Each Edit Connection callback fired once. Restored files showed 68% left.

Two privacy AXPress warnings persist. Live providers, Keychain, native accessibility, login and wake, OS and locale coverage and distribution remain unverified.

## Round 15

**89 → 90/100 · Up 1 · Blocked · VERIFICATION INCOMPLETE.** Reviewed `86c73a2..8cf78de`. I tested debug core `a4d77308ddee` with isolated data written by compiled `0f08842` and `86c73a2`. Unaffected Round 14 evidence retains its limits.

**QA-R15-01 · P1 · ST-74/79.** Upgrade a paired Claude cache with fast usage 80%, weekly 32% and a fast reset at second T + 0.875. At T + 0.21–0.36, all four upgraded runs showed **68% left** before and after refresh. The unchanged export and both new-format controls still showed **20% left**. All six agreed after reset.

In a separate 60-case comparison, 16 upgraded histories with a .625-second reset withheld the byte-identical export after file or cache interruption through two reopens. All recovered with a one-second-newer capture. The other 44 controls passed.

Older writers dropped reset fractions (`86c73a2` `UsageHistoryStore.swift:47–48,64–70`). `UsageMonitorEngine.swift:312–319,459–461,661–665` promotes rounded deadlines to exact evidence and prefers the cache on ties. Preserve legacy precision explicitly. Avoid switching early during the uncertain second and require a newer capture when deadlines genuinely conflict.

| Original criterion | Points | Evidence |
|---|---|---|
| First use and account selection | 19/20 | Both helper actions passed. |
| Account changes | 19/20 | Rejected edits preserved files and order. |
| Reading and controlling quota | 19/20 | Up one for clearing all 24 previous reset failures. Fractional upgrades remain partial. |
| Failures and lifecycle | 19/20 | Repeated migrations and Muse recovery passed outside the precision issue. |
| Regression and distribution | 14/20 | Supplied `Evidence/r15` logs show 230 passes each in debug, release and both sanitizers. Dashboard AX initially failed 11/40. Separating paired and unpaired timestamps yielded 44/44. |

| ID | Result | Independent evidence |
|---|---|---|
| ST-74 | Partial | 90 reset comparisons and eight direct file cases passed. Two upgrade cycles on the same 100 profiles passed whole-second exact, changed, older and newer controls, including missing evidence. |
| ST-69 | Verified | All 30 rejected sibling edits preserved three files byte-for-byte at rejection. Eight prior failures cleared through two reopens. |
| ST-79 | Partial | Eight interruption and pause checks passed. See QA-R15-01 for legacy clock crossings. |
| ST-80 | Verified | Across 36 Muse cases, older and tied inactive states offered Retry. Six genuinely newer inactive controls retained their status. |
| ST-83 | Verified | All 30 conflicts cleared Starter from cache and subtitle, including 12 previously saved errors. Fresh Pro Plus persisted through two reopens. |

### V2 extension

All six workflows passed in pinned and lowest modes. File repair and resuming across reset restored 68% left. Public and private Muse cards each invoked Retry once per case and recovered 58% left. Both Claude helper cards invoked Edit Connection once and showed 68% left after repair.

Two privacy AXPress warnings persist. The 95-point role minimum, live providers, Keychain, native accessibility, login and wake, OS and locale coverage, signing, notarization and installed lifecycle remain open.
