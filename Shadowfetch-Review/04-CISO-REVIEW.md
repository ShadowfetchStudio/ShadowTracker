# ShadowTracker 1.3.0 (4) · Initial CISO review

Evelyn Morgan · Phase 2 · 27 December 2026 · Original `3dea6f52e15929b12e6a5cce02ea5dd8dd383955`

## Executive summary

**Block release · 31/100 · VERIFICATION INCOMPLETE.** An empty configuration can enroll local accounts without consent. Verify can overwrite a working credential even if the user cancels. Changing providers can reuse the previous provider’s credential. Fix those boundaries and preserve damaged stores before testing any live integration. The Claude sign-in design also conflicts with published provider restrictions.

## Scores and coverage

Each row retains a 20-point ceiling for retest. Full credit requires the stated control across all applicable paths, including denial, cancellation and restart, with passing evidence. Partial credit reflects the controls observed below.

| Criterion | Score | Evidence and deduction |
|---|---:|---|
| Consent, permissions and minimum access | 5/20 | Folder picker and opt-in login item exist. Startup discovery, preview actions and Terminal automation bypass expected choices. |
| Credential custody and provider isolation | 6/20 | SecureField and Keychain references limit routine plaintext storage. Edits, failed writes and source fallback break isolation. |
| Authentication and transport | 8/20 | Browser authorization, S256, state on success, HTTPS and request timeouts exist. Error handling, verification and provider approval fall short. |
| Minimization, retention, deletion and recovery | 6/20 | Atomic writes, a sample cap and removal code exist. Recovery, late writes and diagnostic retention remain unsafe. |
| Dependencies, declarations and distribution | 6/20 | Auditable SwiftPM graph and release compilation. External CLIs, incomplete disclosures and ad hoc packaging lack release assurance. |

I compared all 42 tracked files in the pristine export byte-for-byte with Git, parsed the build script’s plist in memory, traced the app, engine, five probes, auth and stores, and reviewed tests and supplied logs. `original-build.log` records release compilation. `baseline.log` records 13 passing tests with discovery isolated by the board. I ran neither suite nor app. `OAuthTests.swift:6–32` covers verifier format and a successful callback. Even the original fake-home test can reach host Keychain and executable discovery (`MultiAccountStoreTests.swift:42–72,107–111`, `AccountDiscovery.swift:38,59,96`). Inject both dependencies before rerunning.

## Confirmed defects

These are static findings. Reproduction scenarios are **simulations by code inspection** using synthetic inputs. No actual credential disclosure, user data loss or provider call was observed. Filenames and lines refer to the original revision. Engine means `UsageMonitorEngine.swift`.

### P0 · Data loss or unusable startup

1. **Cancel cannot protect a saved token.** Edit a manual account, enter a replacement, Verify, then Cancel. Draft construction writes to the existing UUID’s Keychain slot before verification. A successful update replaces the old value. Verification also saves snapshots, history and sometimes the identifier. Cancel only dismisses. Keep draft credentials and results in memory, commit once on explicit confirmation and preserve the prior state on failure. `AddEditAccountSheet.swift:52,232–235,258–263,288–294`, `SettingsView.swift:43–55`, Engine 196–218.
2. **Recovery can destroy the original or prevent launch.** Load an undecodable accounts file with one discoverable profile. Decode failure becomes an empty list and discovery overwrites the file on a successful save. Separately, duplicate cached account IDs reach [Swift’s trapping dictionary initializer](https://developer.apple.com/documentation/swift/dictionary/init%28uniquekeyswithvalues%3A%29). Distinguish absent, empty and damaged stores, preserve originals, offer recovery and discard or reconcile duplicate cache rows safely. `ProfileStore.swift:33–48`, Engine 46–55, `UsageHistoryStore.swift:32–39`.

### P1 · Major issues

3. **Selection and pause do not govern all reads.** Launch empty or restart after removing the last local profile. Discovery reads credential sources, saves enabled candidates and starts polling. Scan merges everything. Saving a disabled profile or refreshing a preview card also calls a real probe. Require deliberate discovery, list metadata first, let users select accounts and enforce live membership, enabled state and preview isolation at dispatch. `README.md:19,41–49`, `ShadowTrackerApp.swift:18–23`, Engine 46–52, 96–118, 144–177, 285–291, 300–304, `PopoverDashboardView.swift:268–296`.
4. **Credentials can follow a provider change.** Change a saved Codex manual-token profile to Grok without entering a new token. The editable provider retains the UUID and Keychain reference, so Grok builds authenticated requests with the prior value. Web sessions also lack provider binding. Require a new connection on provider change. Bind and validate provider, account and source before loading, refreshing or sending credentials. `AddEditAccountSheet.swift:106–116,274–294`, `WebSessionPayload.swift:5–13,35–37`, `GrokProbe.swift:23–24,75–83,123–128,142–147`.
5. **Wrong account or false verification.** Select a missing Antigravity key and the first entry can win. Muse manual-token mode invokes the default CLI. A failed Codex request with a sessions directory yields local activity that counts as verified. Reject missing or unsupported selectors, require matching provider evidence for verification and report offline activity separately. `AntigravityProbe.swift:75–90`, `MuseProbe.swift:32–46,140–153`, `CodexProbe.swift:19–25,231–265`, `UsageSnapshot.swift:85–89`, Engine 220–228.
6. **Keychain failures do not stop a connection.** Simulate a denied write. Update falls through to Add on any failure. Sign-in saves the profile before verifying and ignores the secret write result, as does renewal. The queries also omit the macOS prerequisite for [kSecAttrAccessible](https://developer.apple.com/documentation/security/ksecattraccessible). Use the [data protection keychain](https://developer.apple.com/documentation/security/ksecusedataprotectionkeychain) consistently for app-owned items, migrate legacy items with verification, add only on item-not-found and surface failures before committing. `KeychainHelper.swift:9–25,33–65`, `AccountSignInView.swift:324–341`, `OAuthManager.swift:391–399`.
7. **Removal can leave or recreate data.** Delete during a delayed refresh. Completion writes snapshots, samples or a renewed secret without rechecking ownership. Deletion ignores failure and only addresses the current credential source. Invalidate pending work, check the connection generation before every write, reconcile superseded app-owned keys and report retryable deletion failures. Preserve external CLI credentials. Engine 127–159, 173–177, 242–256, 294–296, `OAuthManager.swift:375–397`.
8. **Claude login conflicts with provider rules.** Select Claude browser sign-in. The app requests profile and inference scopes with the CLI client and stores the session. [Anthropic’s authentication policy](https://code.claude.com/docs/en/legal-and-compliance#authentication-and-credential-use) restricts third-party Claude.ai login and credential handling. Disable this flow and direct session reuse unless expressly authorized. Require a supported quota interface. `OAuthManager.swift:49–53,185–220`, `AccountSignInView.swift:26–28,324–328`, `ClaudeProbe.swift:127–149,182–192`.
9. **Sign-in does not consistently stop on failure.** A callback error ends the wait and enters HTML before state validation. Repeated fields reach a uniqueness precondition. The wait lacks a deadline. A failed [random-byte request](https://developer.apple.com/documentation/security/secrandomcopybytes%28_%3A_%3A_%3A%29) still produces a verifier. Stop on generator failure, bound the wait, validate the complete redirect and state before either outcome and return fixed text. [RFC 8252 §§8.9–8.10](https://www.rfc-editor.org/rfc/rfc8252.html#section-8.9), `LoopbackCallbackServer.swift:105–119,141–195,219–230`, `PKCE.swift:15–21`.
10. **Diagnostics escape into UI and storage.** A failed Muse command with a synthetic marker in stderr puts it in the card and snapshot JSON. OAuth response snippets reach the error banner. Use fixed messages and status codes, discard raw bodies and apply [private logging](https://developer.apple.com/documentation/os/generating-log-messages-from-your-code) if diagnostics are added. No explicit application logger found. `MuseProbe.swift:56–64`, `AccountCardView.swift:101–109`, `UsageHistoryStore.swift:42–49`, `OAuthManager.swift:23–26,405–410`, `AccountSignInView.swift:355–360`.
11. **Terminal denial still changes the account.** Select CLI login and simulate denied automation. The script error is ignored and the new source is committed. The generated plist omits Apple’s [required purpose string](https://developer.apple.com/documentation/bundleresources/information-property-list/nsappleeventsusagedescription). Prefer a supported login handoff without shell text. Otherwise supply the purpose and [hardened automation entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.automation.apple-events). Keep the original account until login succeeds. `AccountSignInView.swift:388–424`, `Scripts/build-app.sh:32–67`.
12. **Signing failure reports success.** If ad hoc signing fails, the script suppresses the error and prints “Built”. Separate development packaging from release. Require verified Developer ID, hardened runtime, secure timestamp, [notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution), ticket validation and Gatekeeper acceptance for direct distribution. `Scripts/build-app.sh:67–69`.

### P2 · Moderate issues

13. **Device approval overwrites the clipboard** before Copy is pressed. A `slow_down` reply adds three seconds instead of [the required five](https://www.rfc-editor.org/rfc/rfc8628.html#section-3.5). Copy only on request and apply cumulative five-second increases. `AccountSignInView.swift:246–251,309–313`, `OAuthManager.swift:321–328`.
14. **The 48-hour filter runs only on a new sample.** Pause a profile for three days and reopen. Its old samples reload unchanged. Prune all series at load and periodically, persist the result and define a separate snapshot lifetime. `UsageHistoryStore.swift:52–76,87–105`, `SettingsView.swift:226`.

## Potential concerns and unverified areas

- One [ephemeral session](https://developer.apple.com/documentation/foundation/urlsessionconfiguration/ephemeral) retains in-memory state. Confirm cookie and redirect isolation. Check CLI identity, supported versions, inherited environment, output limits and cancellation. No third-party SwiftPM packages appear in `Package.swift:4–26`. External executables remain separate dependencies (`ProviderProbe.swift:10–16,79–150`). Other providers’ third-party client approvals remain unverified.
- Application Support JSON includes labels, paths, identifiers, usage and billing details. File modes, backup inclusion and restoration are unverified. Document retention and deletion limits, consider [backup exclusion](https://developer.apple.com/documentation/foundation/urlresourcevalues/isexcludedfrombackup) for regenerable caches and preserve recoverable configuration. `AccountProfile.swift:54–65`, `UsageSnapshot.swift:102–113`, `ProfileStore.swift:16–21`, `UsageHistoryStore.swift:16–21`.
- No privacy manifest or sandbox entitlement found. Codex reads file timestamps (`CodexProbe.swift:238–246`). Apple’s [required-reason list](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api) omits native macOS. Absence alone does not establish a violation. Document provider transfers and storage. A Mac App Store route also requires [App Sandbox](https://developer.apple.com/documentation/security/app-sandbox) and [privacy disclosures](https://developer.apple.com/app-store/app-privacy-details/).

## Required retest and decision

Repeat cases 1–14 with disposable stores, fake Keychain, stubbed transport, simulated clocks and CLI doubles. Assert zero unauthorized reads or requests, unchanged originals on cancel or denial, one active refresh per account, no late writes after removal and no diagnostic markers in UI, logs or files. Restore synthetic backups and verify reauthentication. Independently check signed-bundle permissions, login-item denial, supported macOS versions and approved provider journeys before release. All remain pending.

**P4 option.** Offer a per-account privacy summary showing the selected source, destination, last contact and what removal clears.

**Initial recommendation remains blocked.** The board requires at least 95/100 for this role and completion of all release gates.

## Round one challenge

**CTO-04 · Claude authorization.** Fresh sign-in would prevent credential crossover but leaves a separate provider restriction unresolved. At `3dea6f5`, `README.md:12,19,44` promotes local session reuse. `OAuthManager.swift:49–53,185–220` and `AccountSignInView.swift:324–328` exchange and store a Claude.ai session. [Anthropic’s policy](https://code.claude.com/docs/en/legal-and-compliance#authentication-and-credential-use) distinguishes signing into its unmodified CLI from third-party login and session handling. Require documented authorization for this integration or disable those paths, including saved profiles. **Pending test** — use fake credentials and transport to verify that adding, switching to or restoring an unsupported Claude connection causes zero session reads, writes or requests.

## Round 2 · Independent verification of `4e7d451`

**Blocked · 69/100, up 38 from 31 · VERIFICATION INCOMPLETE.** The largest gains come from explicit enrollment, staged credentials and recoverable deletion. A restored connection can still lack evidence of which provider owns its credential.

### Material changes since `3dea6f5`

| Criterion | Before → after | Evidence and remaining deduction |
|---|---:|---|
| Consent, permissions and minimum access | 5 → 15/20 | Selection replaces automatic enrollment. Terminal automation removed. Preview still permits a retained window to scan. |
| Credential custody and provider isolation | 6 → 12/20 | Staged replacement and rollback. Keychain add now requires item-not-found. The [macOS accessibility prerequisite](https://developer.apple.com/documentation/security/ksecattraccessible) and legacy ownership remain unresolved (`KeychainHelper.swift:55–75`). |
| Authentication and transport | 8 → 16/20 | Claude restricted to local status data, redirects and cookie storage disabled, device backoff corrected. Provider approvals and restored-profile request counts pending (`ClaudeProbe.swift:13–35`, `ProviderProbe.swift:15–24`, `OAuthManager.swift:299–301`, `debug.log:13,32,185–189`). |
| Minimization, retention, deletion and recovery | 6 → 15/20 | Durable cleanup retries, legacy diagnostic redaction and paused-history expiry (`ProfileStore.swift:95–152`, `debug.log:62,75–89,100`). Backup restoration untested. |
| Dependencies, declarations and distribution | 6 → 11/20 | Better disclosures and signing failure handling. Optional Python helper, release identity, notarization and channel-specific privacy review remain outstanding (`package.log:16–27,37–45`, simulated denial exited 9 without output). |

### Assigned decisions

- **ST-06 · Verified for enrollment and polling.** Empty startup loads saved state only. Cancel closes the picker. An initially empty selection filters imports and only new enabled profiles poll (`UsageMonitorEngine.swift:64–95,468–475`, `LocalAccountsView.swift:12,36–40,60–69`, `StatusBarController.swift:297–314`). First run, last deletion/reopen and selective import passed (`debug.log:100,106,108`). Explicit discovery parses Cockpit credential fields before selection. Still instrument Cancel and count startup reads independently.
- **ST-07 · Partial.** Preview preserves real pins and stores and drops late refresh results (`UsageMonitorEngine.swift:191–207,554–568`, `debug.log:102,120`, `demo-dark.png`). The window below remains active. Also test pending device approval across entry and exit with a recording transport (`AccountSignInView.swift:145–179,216–219`).
- **ST-08 · Partial.** Saved provider edits are locked and conflicting references rejected (`AddEditAccountSheet.swift:87–102`, `debug.log:34,75,204`). Restore just one previously reassigned profile. Pairwise validation has no second owner to compare. Manual keys lack provider metadata and legacy sessions accept a missing provider (`ProfileStore.swift:52–69`, `ProbeCredentials.swift:11–30`, `GrokProbe.swift:48–55`). Require reconnection for ambiguous bindings. Verify zero cross-provider reads, sends and stale quota with synthetic restores.

### Newly confirmed by source inspection

- **P2 · Rescan during preview.** Finish Find Local Accounts, enable preview in Settings, then press Scan Again in the existing window. Only import checks preview. Discovery can reread Cockpit data and check Keychain presence (`SettingsView.swift:84–88`, `LocalAccountsView.swift:58–82`, `AccountDiscovery.swift:56–67,181–201`). Close or suspend discovery on entry. Assert zero new scans across both windows.
- **P2 · Inherited source mismatch.** With only a synthetic `.codex-/auth.json`, production discovery trims the suffix to empty and assigns automatic lookup, which reads the default folder. Match the exact base directory and test punctuation-only suffixes (`AccountDiscovery.swift:29–33,159–178`, `CodexProbe.swift:32–35`).

### Coverage, regressions and confidence

I reran 19 isolated XCTest cases with `--skip-build`. All passed. Supplied logs show 86 passes each (`Evidence/gate/debug.log:226`, `release.log:230`, `address.log:236`, `thread.log:236`). The earlier error-message expectation passed on retest (`round2.log:96–98`, `retest.log:95`). Offscreen AX and candidate renders show entry actions only (`ax.log:29–43`, `welcome-light.png`). No confirmed security regression in tested paths. In the unchanged core, 12-account mock refresh improved from 7.913 to 1.200 ms while peak RSS rose from 7.57 to 8.45 MiB (`Evidence/Performance/README.md:7–16`). High confidence in tested engine behavior, moderate in integration. No live app, Keychain or provider use. Hold release pending isolation fixes, real platform verification and the 95-point gate.

## Round 3

**Blocked · 79/100, up 10 from `4e7d451` · VERIFICATION INCOMPLETE.** At `544ba1d`, provider ownership checks stop credential reuse. One restore case still attributes old usage to a reassigned profile.

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 18/20 | Preview closes discovery and sign-in. Explicit scans still parse Cockpit credential fields before selection. |
| Credential custody and provider isolation | 16/20 | Provider-specific keys, cancellation and denied renewal covered (`debug.log:88–98,335,340–348`). The macOS Keychain protection prerequisite identified in finding 6 remains unaddressed (`KeychainHelper.swift:72–87`). |
| Authentication and transport | 17/20 | Proof failure stops sign-in. Restored Claude credentials produced no requests. Provider approval and live cancellation pending (`debug.log:199,233,247`). |
| Minimization, retention, deletion and recovery | 16/20 | Journal recovery and legacy error redaction passed (`debug.log:113,126–140`). History-only restore fails below. |
| Dependencies, declarations and distribution | 12/20 | Upgrade guidance and relative packaging improved. Signing denial leaves no bundle. Arm64 build remains ad hoc (`README.md:23,38–41`, `relative.log:9–12`, `package.log:24–27,45`). |

| ID | Decision | Verification |
|---|---|---|
| ST-06 | Verified | Empty startup made zero fixture calls. Selecting one sibling polled only that source. Cancel closes without import (`LocalAccountsView.swift:60–69`, `UsageMonitorEngine.swift:531–537`, `debug.log:151,157,159`). |
| ST-07 | Verified | No new poll or import in preview. Retained discovery closed, pending authorization dismissed and forced rescan skipped. Late replies discarded (`StatusBarController.swift:77–86`, `LocalAccountsView.swift:58,76–87`, `windows.log:33–47`, `debug.log:153,171`). |
| ST-08 | Partial | Credential reuse fixed. Switch and empty replacement rejected. Unbound references stop before lookup and the recording transport counted zero sends (`AccountProfile.swift:93–103`, `ProbeCredentials.swift:17–30`, `debug.log:335`). The old-quota criterion fails below. |
| ST-50 | Verified | With and without a base folder, only selected `.codex-` reached my file-reading probe on import and restart alongside `.codex__` and `.codex-work` (`AccountDiscovery.swift:29–33,179–183`, `CodexProbe.swift:32–35`, `debug.log:51,329`). |

**P1 · Restored history without a snapshot.** I seeded 12% and 67% Codex samples, reused the UUID for Grok with an unbound legacy manual or browser reference, and omitted the snapshot cache. Both readings loaded and remained after authentication was required. Reopening cleared them. With a conflicting snapshot present, zero loaded. Claude reproduced the same pattern. Engine lines 99–117 exclude history only while iterating snapshots. The expanded card consumes these samples directly (`PopoverDashboardView.swift:131`, `AccountCardView.swift:165–180`). Exclude unbound identities before either map loads and repeat both restores. No credential transfer or incorrect current headline observed.

**Coverage and release gates.** I reran 46 isolated tests, all passing, plus temporary synthetic restore and selection checks. I inspected 26 final renders and verified the Windows and performance input hashes. Supplied verdict logs show 134 passes each (`debug:352`, `release:350`, `address:355`, `thread:358`), 40 offscreen AX checks and 50 controls checks with two false privacy AXPress returns (`controls.log:115–119`). Warm refresh improved against baseline while construction and reopen slowed. Require real window and in-flight scan checks, VoiceOver, supported macOS, Keychain migration, backup recovery, approved provider journeys, privacy declarations, distribution signing and notarization before release. No app launch, real account or system Keychain use in my tests.

## Round 4

**Blocked · 18 + 16 + 18 + 17 + 13 = 82/100 (+3) · VERIFICATION INCOMPLETE.** Compared `544ba1d` with `2ced119`. Production sources match `0216307`. All four original cases pass. A separate P1 affects reconnection after a mixed restore.

| ID | Decision | Evidence at `2ced119` |
|---|---|---|
| ST-06 | Verified | My empty start made zero calls. Rescan retained only the selected source. Cancel discarded late results and errors (`LocalAccountsView.swift:68–98`, `windows.log:33–40`, `first-use.log:2–4`). |
| ST-07 | Verified | No added poll or import in my preview. Late scan and refresh results ignored, pending authorization dismissed and new routes blocked (`windows.log:42–58`, `debug.log:153,171`). |
| ST-08 | Verified | Unbound profiles stop before probing. All 16 synthetic Codex UUID reassignments to Grok or Claude hid both 12% and 67% through refresh and two opens. I crossed manual/browser, absent/conflicting snapshot and expiry/removal. Disk retained the hidden series until each intended cleanup (`UsageMonitorEngine.swift:140–147,254–272,332–335,636–644`, `debug.log:331,347,372`). |
| ST-50 | Verified | With the base present and absent, only `.codex-` was imported and polled on import and reopen alongside `.codex__` and `.codex-work` (`AccountDiscovery.swift:74–80,236–243`, `debug.log:366`). |

**New P1 · Reconnection accepts a conflicting trend owner.** In scratch I let the engine record 95% with an unreadable cache 25 minutes before a simulated reconnect. I restored a legacy Codex Work profile and matching snapshot under the same UUID, keeping that tagged history. A verified Work reconnect at 42% put **95% → 42%** into the card’s data and disk for all three provider or email mismatches. Reopening reduced it to 42%. The matching control correctly retained both. Engine lines 580–593 and 611 reinstate the entire series without the owner check at 148–152. Filter tagged samples before saving or displaying them. Test all four combinations immediately and after restart.

| Criterion | Score | Change and limits |
|---|---:|---|
| Consent, permissions and minimum access | 18/20 | Unchanged. A detached scan can finish reading Cockpit fields after dismissal. Its result is discarded. |
| Credential custody and provider isolation | 16/20 | Unchanged. Denial fixtures pass. App-owned queries still omit the macOS data protection selection for the stated accessibility class (`KeychainHelper.swift:72–87`, finding 6). Verify migration and protection on supported systems. |
| Authentication and transport | 18/20 | +1 for persisted retry limits and rejecting unsupported Muse files before launch (`debug.log:243,247`). |
| Minimization, retention, deletion and recovery | 17/20 | +1 for hidden-history expiry and deletion. Recovery identifiers are disclosed. The new P1 limits credit. |
| Dependencies, declarations and distribution | 13/20 | +1 for rollback and backup guidance (`README.md:23,39–42`). Identity signing and notarization remain open (`package.log:24–27,45`). |

I reran **63 isolated tests**, all passing. Supplied `Evidence/close` logs show 155 passes per configuration. Earlier unbound verification and descendant timing fixtures were corrected (`qualify/initial.log:198–202`, `qualify/descendant-failure.log:66`, `close/debug.log:57,184`). I matched the performance archive hash and found no paired refresh regression above 10%. Private renders and AX redaction passed, with two false AXPress returns (`controls.log:116–119`). Live permissions, VoiceOver, provider authorization, backup rollback and distribution remain mandatory gates. No GUI, real services or system Keychain used in my checks.

## Round 5

**Blocked · 19 + 16 + 18 + 17 + 14 = 84/100 (+2) · VERIFICATION INCOMPLETE.** Compared `2ced119` with `9332820`. The original cross-owner disclosure is corrected. A separate matching-owner case loses data.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-56 | Verified | I generated 95% during a cache failure, restored legacy Work and reconnected at 42% through `AccountConnection.save`. Across manual and browser flows, all six provider or email conflicts yielded only 42%. Both exact matches retained 95% → 42%. Card input, disk immediately after save and two reopens agreed (`UsageMonitorEngine.swift:600–616,632–640`, `PopoverDashboardView.swift:131`, `finish/debug.log:372`). |

I repeated the matrix with an untagged 11% point. It survived every accepted save. A denied mock credential write and a concurrent profile change each left the old trend hidden and intact on disk. The latter rolled back the staged key. ST-06, ST-07, ST-08 and ST-50 retain their original verdicts (`finish/discovery.log:88–95`, `windows.log:42–49`, `debug.log:384,403,409`).

**New P0 · A change in email domain capitalization can erase the only historical point.** In both matching controls, changing just the verified address from `work@example.invalid` to `work@EXAMPLE.invalid` accepted the reconnect but permanently dropped 95% from the active store. Only 42% remained through two reopens. With mixed history, 11% survived while 95% disappeared. Sign-in and the snapshot check compare email case-insensitively, but the sample filter compares the entire owner exactly (`AccountConnection.swift:103–108`, `UsageMonitorEngine.swift:148–151,603–615`, `UsageSnapshot.swift:162–168`). Apply consistent email-domain comparison on load and reconnect. Keep opaque IDs, organization selectors and providers exact. Retest both paths and both storage states.

| Criterion | Score | Change and limits |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | +1 for reporting denied sources while preserving explicit selection (`finish/debug.log:115–121`). Detached reads can still finish after cancellation. |
| Credential custody and provider isolation | 16/20 | Unchanged. App-owned writes still omit the [Apple data protection Keychain selection](https://developer.apple.com/documentation/security/ksecattraccessible) needed for the requested accessibility class (`KeychainHelper.swift:72–87`). Require real Keychain protection, migration and denial checks. |
| Authentication and transport | 18/20 | Queued retry and private feedback passed (`finish/debug.log:268–272`, `retry.log:75,90,112–120`). Provider approval remains open. |
| Minimization, retention, deletion and recovery | 17/20 | Conflict filtering improved. Confirmed matching-history loss prevents a gain. |
| Dependencies, declarations and distribution | 14/20 | +1 for exclusive publication under contention (`finish/packaging-race.log:19`). Signing remains ad hoc (`package.log:27–28`). |

I reran 70 isolated tests successfully. Supplied logs show 172 passes in each of four configurations. I verified the core archive hash and paired refresh medians. Real permissions, VoiceOver, provider journeys, backup rollback, privacy declarations, distribution signing and notarization remain open. No real accounts, Keychain, provider traffic or GUI used in my checks.

## Round 6

**Blocked · 19 + 16 + 18 + 18 + 14 = 85/100 (+1) · VERIFICATION INCOMPLETE.** Compared `9332820` with `efd775d`. The P0 history loss is corrected. Restoring a different folder can still attach the wrong account.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-65 | Verified | I exercised 20 manual and browser saves using simulated credentials, with tagged-only and mixed histories. Eight exact or domain-case matches retained 95% → 42%. Twelve email or provider conflicts excluded 95%. The untagged 11% control survived. Denied writes and stale commits preserved the hidden originals. Card data, immediate disk and two reopens agreed. Five additional comparisons preserved exact opaque IDs and selectors (`UsageSnapshot.swift:168–174`, `UsageMonitorEngine.swift:195–198,661–677`, `r6/owner-before.log:38–49`, `r6/debug.log:370,384,388`). |
| ST-46 | Open | Same-source recovery passed. A changed Codex folder with the same UUID inherited the pending owner from the earlier folder. This reproduced with balance-only and percentage responses. |

**P1 · Pending owner follows the wrong folder.** With an unreadable cache and damaged cleanup journal, record Work, then stop. Repair the journal and restore a Personal profile and matching snapshot under the same UUID, with a different folder and no saved email. On reopen the app wrote Work’s email into Personal, omitted Personal’s headline and rejected Personal’s next two polls across restarts. Work’s 41% → 42% reached Personal’s chart input. Without the pending file, the matching headline and both polls passed. The fallback lacks the original source identity. The disk check compares with the newly restored profile (`UsageMonitorEngine.swift:129–147,165–197`, `ProfileStore.swift:233–246`, `PopoverDashboardView.swift:131`). Bind the pending record to the original connection and withhold ambiguous readings until reverified.

**File scope.** My disposable stores contained only UUID, provider, identifier and applicable Cockpit selector in `pending_owners.json`. Normal repair and deletion cleared it. I observed mode 0644 inside the app’s 0700 directory. Protection relies on that directory. Backups may retain identifiers (`ProfileStore.swift:255–264,293–299`, `README.md:39`).

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | Selection and preview checks hold. Detached discovery can still finish after dismissal. |
| Credential custody and provider isolation | 16/20 | ST-46 remains open. App queries still omit [Apple’s data protection Keychain selection](https://developer.apple.com/documentation/security/ksecattraccessible) for the requested class (`KeychainHelper.swift:72–87`). Real protection, migration and denial tests remain mandatory. |
| Authentication and transport | 18/20 | Offscreen retry checks passed 41/41. Live authorization remains unverified. |
| Minimization, retention, deletion and recovery | 18/20 | +1 for matching-history preservation and verified fallback cleanup. |
| Dependencies, declarations and distribution | 14/20 | Backup scope documented. Bundle remains ad hoc (`r6/package.log:24–27`). |

I rebuilt in isolated scratch and passed 77 selected tests. Supplied logs show 182 passes per configuration. ST-06, ST-07, ST-08, ST-50 and ST-56 retain their prior scoped verdicts. Two privacy AXPress warnings remain (`r6/controls.log:119–121`). No live Keychain, provider, GUI, VoiceOver, backup rollback or distribution approval is inferred.

## Round 7

**Blocked · 19 + 16 + 18 + 19 + 14 = 86/100 (+1) · VERIFICATION INCOMPLETE.** Reviewed `efd775d..4c8e2c8` with isolated simulations linked to the debug core matching `r7/windows.log:3`.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-46 | Partial | All 320 Codex/Muse replacements passed across both change timings, headline modes, percentages and balances, named and unnamed rows, current and older pending records, absent or restored caches in both formats. Missing then damaged account lists preserved the pending file. Two offline polls exposed no Work reading. Only Personal’s 35% survived two further reopens. Cockpit still crosses files. |

**P1 · Same Cockpit selector in different files.** With the production Antigravity parser and synthetic replies, cache Work at 97% used with saved identifier and selector `Org`. Make the cache unreadable. Poll Work successfully or offline, switch the same UUID to Personal’s file before polling or after shutdown, then restore Work’s cache. In 4/4 cases Work drove the opening headline. After an offline Personal poll the headline cleared, but the card input retained Work’s email and 97%. In the two offline Work cases, 97% → 35% persisted on disk and through two reopens after Personal succeeded. All four `org` controls excluded Work.

A saved selector skips pending ownership. Cache checks accept that selector alone, and untagged points follow the cache. Separately, simulated pre-fingerprint ownership with the same selector admitted Work’s 41% → 42% even without a cache. Bind restored readings to their original source even for identified profiles. Withhold ambiguous legacy data until verified (`UsageMonitorEngine.swift:122–126,191–203,225–230,506–522`, `UsageSnapshot.swift:170–176`, `AntigravityProbe.swift:45–63`).

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | Prior selection checks stand. Discovery cancellation remains incomplete. |
| Credential custody and provider isolation | 16/20 | Cockpit isolation and prior [Keychain accessibility](https://developer.apple.com/documentation/security/ksecattraccessible) concern remain. |
| Authentication and transport | 18/20 | Unchanged. Live authorization pending. |
| Minimization, retention, deletion and recovery | 19/20 | +1 for guarded recovery and cleanup. All 12 same-source, removal and interrupted-write controls passed. |
| Dependencies, declarations and distribution | 14/20 | Ad hoc signature (`r7/package.log:25–26`). |

New pending files were 0600 inside 0700. UUID, provider, identifier, optional selector and a 32-byte fingerprint remained readable to the owner. No raw path, plan or label appeared. These records can enter backups (`ProfileStore.swift:265–270`, `README.md:39`).

ST-06, ST-07, ST-08, ST-50, ST-56 and ST-65 retain prior scoped verification. Supplied logs show 188 passes per configuration. Live Keychain protection, migration and denial, providers, permissions, VoiceOver, backup rollback and distribution remain unverified. Both privacy AXPress warnings persist (`r7/controls.log:119–121`).

## Round 8

**Blocked · 19 + 17 + 18 + 17 + 14 = 85/100 (−1) · VERIFICATION INCOMPLETE.** Tested `4c8e2c8..306b2da` with synthetic data, the debug core matching `r8/windows.log:3` and two earlier writers built in scratch.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-46 | Partial | 104/104 current-writer checks passed, including Cockpit selector reuse, case controls, both restore timings and headline modes. All 12 actual `efd775d` pending records passed, including shared emails and absent caches. |
| ST-74 | Partial | Rollback and file protection passed 72/72 manual and browser simulations. Eight commits retired only the old key. All 64 rejections preserved the three files byte-for-byte, including individual write denials. Denied removal retried successfully. Two reopens and a fresh poll preserved sibling readings. |

**P1 · Migration without pending ownership.** Write 97% with `efd775d` or `4c8e2c8`. Replace only the profile under the same UUID. With the same selector and an ID-only Work entry or shared email, 16/16 Cockpit restores showed 97% offline and kept 97 → 35 through two reopens across both cache formats. Eight Codex replacements without email rejected Personal’s 35%. Withhold ambiguous legacy readings until source verification (`UsageMonitorEngine.swift:200–209,228–239,285–295`).

**P0 · Same-source loss.** Keep the folder, account and verified fingerprint unchanged. Remove the snapshot cache or save an empty map, poll offline, reopen and refresh. Both Codex and Cockpit discarded 55% from disk, leaving only 61% in 4/4 trials. The prior revision and intact-cache controls kept both. Reconcile matching series before clearing withheld points (`UsageMonitorEngine.swift:241–247,593–602`).

**P0 · Separate stale refresh.** After another engine saved a sibling’s 11 → 73, failed reconnects preserved both points. Refreshing Work in the stale engine left only 11 on disk and reopen in 24/24 cases. Refresh All with the sibling offline repeated all 24. No-edit controls failed on both revisions. Successful reconnect controls passed. Merge current disk state or reject stale poll writes (`UsageMonitorEngine.swift:492–501,603–614,779`).

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | Prior discovery cancellation limit remains. |
| Credential custody and provider isolation | 17/20 | +1 for rollback. Legacy isolation and [Keychain protection](https://developer.apple.com/documentation/security/ksecattraccessible) remain open. |
| Authentication and transport | 18/20 | Unchanged. Live authorization pending. |
| Minimization, retention, deletion and recovery | 17/20 | −2 for confirmed history loss. |
| Dependencies, declarations and distribution | 14/20 | Ad hoc signature (`r8/package.log:25`). |

Reading and pending-owner files were 0600 inside 0700. Profiles and cleanup journals were 0644. No synthetic secret appeared in those stores. Backups may retain identifiers. ST-06, ST-07, ST-08, ST-50, ST-56 and ST-65 retain their scoped results. Supplied logs show 198 passes per configuration. Real Keychain migration, protection and denial, provider access, permissions, VoiceOver, backup rollback and distribution remain unverified. Privacy AXPress warnings persist (`r8/controls.log:119–121`).

## Round 9

**Blocked · 19 + 17 + 18 + 18 + 14 = 86/100 (+1) · VERIFICATION INCOMPLETE.** Compared `306b2da..7e5526a` with isolated simulations linked to the debug core matching `r9/windows.log:3`.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-46 | Partial | 312/312 migration and control cases passed with `efd775d`, `4c8e2c8` and current writers. Unmarked Cockpit and Codex snapshots stayed hidden offline. Fresh readings survived two reopens. |
| ST-74 | Verified | 160/160 trials preserved the newer sibling point through two reopens. I tested single refresh, Refresh All, stop during a held poll and expiry after accepted, rejected and no edits. Manual and browser controls passed 72/72, with 64 byte-identical rejections and eight correct key retirements (`UsageMonitorEngine.swift:593–620,838–863`). |
| ST-76 | Partial | All 60 unchanged-account and rename controls preserved 55 → 61 with intact, absent, empty, sibling-only and delayed caches. The order of repair still matters. |

**P1 · A source can serve different accounts.** Poll Work at 55% with no saved email. Remove only the cache, poll offline, reopen and return Personal’s 61%. Codex automatic and folder connections and Cockpit all persisted 55 → 61 through two restarts with unchanged profile bytes. The prior revision kept only 61. Intact caches rejected the changed identity. Separately, 18 changed-email and 12 changed-provider restores mixed histories when the cache row was missing. The fingerprint covers only `AuthSource`. Require provider and verified account continuity before joining samples (`AccountProfile.swift:21–33`, `UsageMonitorEngine.swift:237–252,530–538`).

**P0 · Matching history lost after delayed repair.** Keep the verified account unchanged. Damage the cache after 55%, poll offline, then record 61% before removing the damaged file. Disk held both matching points. Reopening showed only 61. Refreshing to 62 in the same interval erased 55 from disk in 6/6 trials on each revision. Removing the file before 61 or restoring the original cache preserved 55 on this build. Verify the older series independently of the last recovery point before clearing withheld data (`UsageMonitorEngine.swift:237–260,582–586,628–638`).

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | Discovery cancellation limit remains. |
| Credential custody and provider isolation | 17/20 | Cross-account history and prior [Keychain protection](https://developer.apple.com/documentation/security/ksecattraccessible) concern remain. |
| Authentication and transport | 18/20 | Live authorization pending. |
| Minimization, retention, deletion and recovery | 18/20 | +1 for stale-write protection. |
| Dependencies, declarations and distribution | 14/20 | Ad hoc signature (`r9/package.log:25`). |

Reading and pending-owner files were 0600. Profiles and cleanup journals were 0644 inside 0700. No simulated secret appeared in the stores. ST-06, ST-07, ST-08, ST-50, ST-56 and ST-65 retain their scoped verdicts. Supplied logs show 204 passes per configuration. Keychain migration, protection and denial, providers, OS permissions, VoiceOver, backup rollback and distribution remain unverified. Privacy AXPress warnings persist (`r9/controls.log:119–121`).

## Round 10

**Blocked · 19 + 17 + 18 + 19 + 14 = 87/100 (+1) · VERIFICATION INCOMPLETE.** Compared `7e5526a..0579243` using synthetic data and the frozen core matching `r10/windows.log:3`. Later working edits are outside this verdict.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-46 | Partial | Passed 140 account and cache controls, 208 older-writer cases and 168 history-only restores. Six clean unnamed imports bound Work and rejected Personal. Two paths below still mixed owners. |
| ST-74 | Partial | All 160 stale-write and 72 rollback controls passed. REL-23 passed 192/192 subsecond, tie, ordering, cancellation and pruning trials. CX21 passed 60/64. |
| ST-76 | Verified | All 18 delayed-repair reproductions and 144 expanded cases passed across automatic, folder and Cockpit connections. Retry, quit and reopen kept 55 → 61. The next same-bucket reading yielded 55 → 62 through two reopens. Expiry removed only 55 (`UsageMonitorEngine.swift:237–258,596–608`). |

**P1 · Upgrade skips first identity binding.** Start with an unnamed row from `efd775d` or `4c8e2c8`. The first verified Work reading at 55% replaced the hidden trend but left the identifier empty. Remove the cache, poll offline, then report Personal at 61%. All 24 cases persisted 55 → 61 through two reopens. All 24 intact-cache controls rejected Personal. Record the verified replacement owner before clearing recovery state (`UsageMonitorEngine.swift:260–267,581–587,674–681`).

**P1 · Cockpit selector reuse.** Directory-only discovery saved `Org` as the identifier. Changing its email in the same simulated file joined Work’s 55% to Personal’s 61% in 12/12 trials, including intact caches. All 36 blank, email-bound and matching controls passed. Verify the reported email alongside the selector (`AccountDiscovery.swift:111–117`, `AntigravityProbe.swift:53–63`).

**P1 · Tied Claude exports.** Reconnect a sibling after saving 74%, then release a held 24% export with the identical capture time. All four format and headline combinations persisted 24% while the chart ended at 74% through two reopens. Apply the durable tie rule before replacing the snapshot (`UsageMonitorEngine.swift:519–524,593–594,866–870`).

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | Discovery cancellation limit remains. |
| Credential custody and provider isolation | 17/20 | Mixed ownership and prior [Keychain protection](https://developer.apple.com/documentation/security/ksecattraccessible) concern remain. |
| Authentication and transport | 18/20 | Live authorization pending. |
| Minimization, retention, deletion and recovery | 19/20 | +1 for matching-history recovery. |
| Dependencies, declarations and distribution | 14/20 | Ad hoc signature (`r10/package.log:25`). |

Twelve denied identity saves recovered. Reading and pending-owner files were 0600, profiles and cleanup journals 0644 inside 0700. No simulated secret appeared. ST-06, ST-07, ST-08, ST-50, ST-56 and ST-65 retain their scoped results. Supplied logs show 210 passes per configuration. Live Keychain migration, denial and protection, providers, OS permissions, VoiceOver, backup rollback and distribution remain unverified. Both privacy AXPress warnings persist (`r10/controls.log:119–121`).

## Round 11

**Blocked · 87/100 → 88/100 (+1) · VERIFICATION INCOMPLETE.** Compared `0579243..1f4a040` using isolated simulations and the debug core matching `r11/windows.log:3`. Later working edits are outside this verdict.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-46 | Partial | The 24 previous upgrade failures and 24 intact-cache controls using `efd775d` and `4c8e2c8` now bind Work and reject Personal. All 48 fresh Cockpit trials passed. Profiles saved by Round 10 can still mix accounts. |
| ST-74 | Verified | All 256 timing trials passed, including the four tied Claude exports that previously failed. The saved 74% prevailed over a late 24% at the same instant. Headline, series and disk agreed through two reopens. All 160 stale-write controls passed (`UsageMonitorEngine.swift:539–546`). |
| ST-69 | Verified | In the linked timing checks, 128/128 rename and rejected-edit trials preserved profile bytes, order and current sibling readings. |
| ST-76 | Verified | 288/288 overlapping 20-minute interval repairs passed. Matching accounts kept 11 → 91 then 11 → 92. Changed or unmarked owners retained only the new point. All 96 matching trials failed on `0579243`. The 144 delayed-repair and expiry controls passed (`UsageMonitorEngine.swift:347–364`). |

**P1 · First Cockpit check after upgrade can transfer history.** Use `0579243` discovery with the simulated key `Org` and poll Work at 55%. Upgrade before checking again. Keep the key and file, then report Personal at 61%. All 12 trials saved Personal’s email and 55 → 61 through two reopens, with intact, absent or empty caches. Rechecking Work first prevented mixing. The old series matches the selector, and binding the new email assigns that series to Personal. Compare any verified prior email before binding. Keep selector-only history separate when continuity cannot be established (`UsageMonitorEngine.swift:150–164,250–255,575–581,603–627`). A development build wrote the original profile. Public upgrade exposure is unverified.

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | Prior discovery cancellation limit remains. |
| Credential custody and provider isolation | 18/20 | +1 for first-owner binding. Migration and prior [Keychain protection](https://developer.apple.com/documentation/security/ksecattraccessible) concern remain. |
| Authentication and transport | 18/20 | Live authorization pending. |
| Minimization, retention, deletion and recovery | 19/20 | Overlap fixed. Ownership still limits recovery. |
| Dependencies, declarations and distribution | 14/20 | Ad hoc signature (`r11/package.log:27`). |

All 140 account and cache, 208 older-writer, 168 history-only, 72 rollback and 16 denied owner-save controls passed. Reading and owner files were 0600, profiles and cleanup journals 0644 inside 0700. I found no simulated secrets in the inspected files. The separate-folder advice in `README.md:23` addresses CX24. ST-06, ST-07, ST-08, ST-50, ST-56 and ST-65 retain their Round 10 scope. Supplied logs show 213 passes per configuration. Live Keychain migration, denial and protection, providers, OS permissions, VoiceOver, backup rollback and distribution remain unverified. Privacy AXPress warnings persist (`r11/controls.log:119–121`).

## Round 12

**Blocked · 88/100 → 88/100 · VERIFICATION INCOMPLETE.** Compared `1f4a040..c5bc2be` using isolated simulations and the debug core matching `r12/windows.log:3`. Account isolation improved. A valid Claude reading now disappears after a reset.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-46 | Verified | Reproduced all 12 mixed histories on Round 11 with the `0579243` writer. All 60 migration and control cases passed on Round 12. A cached Work email rejected Personal. With only the Cockpit key, or no cached email on an unbound row, the first verified email started a new series. Repeated switches, offline checks and two reopens kept owners separate. The editor rejected 120 mismatched changes without altering saved files and accepted 60 matching changes. |
| ST-74 | Partial | All 256 timing and 176 interrupted export trials passed, including older, tied and newer captures. Round 11 failed 132 of the 176. The mixed-window case below regressed. |
| ST-69 | Verified | All 128 linked rename and rejected-edit controls preserved profile bytes, ordering and sibling readings. Metadata also survived the replay and outage trials. |
| ST-76 | Verified | 192/192 outage and control trials passed, up from 72/192. A second outage preserved 12 → 33 → 24, then 12 → 33 → 94 through two reopens. All 288 overlap and 144 delayed repair and expiry trials passed. |

**P1 · A valid Claude window disappears.** Capture 87% and 36% together. Let the 87% window reset before the first read. The initial check correctly shows 36% used. Read the same export again or reopen. All 16 cases lost the headline and dashboard reading through two reopens. The cache held no windows while history retained 36%. A newer export restored the display. All 48 controls and all 64 Round 11 cases passed. Recording selects the largest window still active at check time. Reconciliation selects the largest at capture time and treats the difference as a conflicting export. Compare the window originally recorded while retaining the tie check (`UsageMonitorEngine.swift:396–415,600,689–698`, `QuotaPresentation.swift:36–38`).

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | Discovery cancellation limit remains. |
| Credential custody and provider isolation | 19/20 | +1 for verified migration. The earlier Keychain protection concern remains. |
| Authentication and transport | 18/20 | Live authorization pending. |
| Minimization, retention, deletion and recovery | 18/20 | −1 for discarding a current quota on reload. |
| Dependencies, declarations and distribution | 14/20 | Ad hoc signature (`r12/package.log:26`). |

All 72 rollback and 16 denied owner-save controls passed. Unaffected Round 11 results retain their prior scope. Supplied logs show 218 passes per configuration and a separate reset failure (`r12/independent.log`). Privacy AXPress warnings persist (`r12/controls.log:119–121`). Live Keychain migration, denial and protection, providers, OS permissions, VoiceOver, backup rollback and distribution remain unverified.

## Round 13

**Blocked · 88/100 → 89/100 (+1).** Compared `c5bc2be..0f08842` with isolated simulations. The debug core matched `r13/windows.log:3`.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-79 | Verified | REL-32 passed all 16 former failures and 48 controls. After 87% expired, 36% remained available on first read, unchanged refresh and two restarts. Supplied DashboardAX passed 40/40 (`r13/ax.log:209–210`). |
| ST-74 | Partial | 256 timing and 176 interrupted export trials passed. Mixed-window trials improved from 84/120 to 114/120. The tied conflict below persists. |
| ST-46 | Verified | All 60 migration cases passed. Repeated user changes kept histories separate. The editor rejected 120 wrong-owner edits without changing files and accepted 60 matching changes. |
| ST-69 | Verified | All 128 linked checks preserved profile bytes and order. |
| ST-76 | Verified | All 192 outage, 288 overlap and 144 delayed recovery trials passed. |
| ST-80 | Verified | CX28 passed eight older or tied Muse cache conflicts across CLI and browser profiles. Both restarts offered Retry without an inactive-plan claim. |
| ST-81 | Verified | Missing Claude exports pointed to the helper and folder in both modes. Private guidance omitted the path. |

**P1 · Tied Claude readings can still disagree.** First read a 36% weekly limit after a 36% five-hour limit expired. Interrupt with an invalid or missing export, or remove the cache. Replay the same capture second with weekly usage at 35%. Both headline modes saved 35% while history kept 36% through two restarts. All six failures repeated at 75% → 74%. The expired value can match the recorded percentage by coincidence. Record which window supplied the point and compare that window on ties (`UsageMonitorEngine.swift:406–416,701–712`).

### V2 extension

| Additional check | Result |
|---|---|
| Enrollment | 32/32 selections and rescans passed. Only selected mock accounts were polled. Preview imported none. |
| Private guidance | 48/48 public and private Claude and Muse checks passed. I captured compiled card status and subtitle output without rendering. Private titles, search and notices omitted synthetic identifiers. |
| Metadata retention | 18/18 paused-profile cases removed expired points, capped history at 144, scrubbed legacy diagnostics and preserved profiles. Cache and trend files were 0600. |
| Removal | 32/32 immediate or interrupted deletions cleared the target after retry or restart, preserving sibling readings and external exports. |

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | Selection passed. Discovery cancellation limit remains. |
| Credential custody and provider isolation | 19/20 | Owner isolation passed. Keychain protection remains unverified. |
| Authentication and transport | 18/20 | Live authorization pending. |
| Minimization, retention, deletion and recovery | 19/20 | +1 for reset recovery. The tie limits credit. |
| Dependencies, declarations and distribution | 14/20 | Ad hoc signature (`r13/package.log:26`). |

Prior evidence retains its scope. Supplied logs show 221 passes per configuration after a CLI shutdown interruption and 20 passing repeats. Privacy AXPress warnings persist (`r13/controls.log:119–121`). Live Keychain migration and denial, providers, OS permissions, VoiceOver, backup rollback and distribution remain unverified.

## Round 14

**Blocked · 89/100 → 89/100.** Compared `0f08842..86c73a2` using isolated simulations. The debug core matched `r14/windows.log:3`.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-74 | Partial | Both CX29 percentage suites passed 120/120, including the former 36 → 35 and 75 → 74 failures. All 176 interruption controls passed. Changing only a reset time still produced conflicting readings. |
| ST-69 | Verified | All 128 linked checks and 96 helper scenarios preserved profile bytes, sibling rename and order through two reopens. |
| ST-79 | Verified | All 64 reset cases passed. The weekly reading survived an expired fast window, unchanged refresh and two restarts. |
| ST-80 | Verified | 60/60 simulated Muse cases passed. Older or tied inactive results offered Retry. Newer inactive results remained authoritative. A fresh active reading survived two reopens. |
| ST-82 | Verified | 16 first bindings and 24 controls each published one nonempty history update. |

**P1 · A replay can revive an expired limit.** The helper accepted a capture from 65 seconds ago with 87% fast usage reset 30 seconds ago and 36% weekly usage still live. After an invalid or missing export or lost cache, replay the same capture with only the fast reset moved 900 seconds into the future. All 12 interrupted ties saved 87% while history retained 36% through two restarts. The other 84 cases passed. The ID and percentage comparison ignores resets (`UsageMonitorEngine.swift:395–397,423–425`). Reject a tied replay that raises the recorded peak after expiry. Preserve legitimate drops when a limit resets. Narrow the replay assurance in `README.md:41` until verified.

### V2 extension

Enrollment retains Round 13 scope. All 120 private Muse notice checks hid synthetic identifiers without rendering. The README accurately describes trend storage. Only Claude or multiple limits produced maps (24/40 profiles), with IDs and percentages only. Trend files were 0600. All 120 expiry and removal trials cleared the maps. Another 18 retention and 32 removal checks passed, preserving unrelated readings and external exports.

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | Discovery cancellation limit remains. |
| Credential custody and provider isolation | 19/20 | Keychain protection pending. |
| Authentication and transport | 18/20 | Live authorization pending. |
| Minimization, retention, deletion and recovery | 19/20 | Deletion passed. Reset conflicts still limit recovery. |
| Dependencies, declarations and distribution | 14/20 | Ad hoc signature (`r14/package.log:25`). |

Supplied logs show 225 passes per configuration. Earlier live-test limits and privacy AXPress warnings remain (`r14/controls.log:119–121`).

## Round 15

**Blocked for public release · 89/100 → 89/100.** Compared `86c73a2..8cf78de` using isolated simulations. The debug core matched `r15/windows.log:3`.

| ID | Decision | Independent evidence |
|---|---|---|
| ST-74 | Partial | The same 96 helper cases improved from 84 to 96 passes. All 12 current-build clock crossings, 24 interrupted current cases and 48 ordinary upgrades from R13 and R14 passed. Existing R14 conflicts still migrate incorrectly. |
| ST-69 | Verified | All 128 linked trials and 96 helper cases preserved profile bytes, sibling rename and order through two reopens. |
| ST-83 | Verified | 60 fresh and 60 R14 upgrade cases cleared disputed Muse tiers from subtitles and disk while retaining verified, dated readings. Distinct names separated the two after an initially ambiguous test. |
| ST-80 | Verified | In those same cases, genuinely newer inactive results retained their status. Fresh reactivation restored the correct tier and quota through two reopens. |

**P1 · Migration accepts a previously contradicted reset.** Open the 12 actual R14 failures from the 96-case run. R15 copied the disputed reset into history, accepted its replay after another interruption and displayed 87% against a 36% trend through two restarts. A newer capture repaired all 12. The other 84 rows stayed consistent. This requires the R14 development writer. Public exposure is unverified. Require peak compatibility even when the amounts match before saving resets (`UsageMonitorEngine.swift:312–319,424–429`).

In 24 additional upgrades across real reset deadlines, 12 whole-second exports recovered exactly. Both older writers had rounded fractional resets in the other 12. After interruption those waited for a newer export, which recovered all 12.

### V2 extension

Prior enrollment and Claude guidance results retain their scope. All 240 private Muse card checks hid identifiers. Across 40 profiles, only Claude or multi-limit trends stored reset maps (24/40). Files were 0600. All 120 expiry and removal trials, 18 retention and 32 sibling-preserving deletion checks passed. The 48-hour limit in `README.md:41` applies to trend data. The latest snapshot retains separate reset times.

| Criterion | Score | Basis |
|---|---:|---|
| Consent, permissions and minimum access | 19/20 | Discovery cancellation limit remains. |
| Credential custody and provider isolation | 19/20 | Live Keychain protection and denial pending. |
| Authentication and transport | 18/20 | Provider authorization pending. |
| Minimization, retention, deletion and recovery | 19/20 | Correct removal. Legacy contradiction remains. |
| Dependencies, declarations and distribution | 14/20 | Ad hoc signature (`r15/package.log:32`). |

Supplied debug, release and both sanitizer logs each show 230 passes. The first hosted run had 11 failures. The revised fixture passed 44/44. Privacy AXPress warnings, live accessibility, supported OS and distribution gates remain open.
