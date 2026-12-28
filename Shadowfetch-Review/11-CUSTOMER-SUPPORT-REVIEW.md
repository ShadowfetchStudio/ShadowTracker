# 11 · Customer experience and support

Sophia Mitchell · Director of Customer Experience and Support · Phase 2 · Original 3dea6f5 · 27 December 2026

## Executive summary

**34/100 · Block release · VERIFICATION INCOMPLETE.** The welcome screen gives people three clear choices. The most serious support problem is that customers can lose a working connection by trying a replacement and pressing Cancel. An unreadable account list can also be overwritten. Before release, customers need to be able to trust which account is connected, what a percentage means and what happens when they stop tracking.

## Initial score and repeatable criteria

Each outcome is worth five points, in the order shown. Five requires demonstrated completion, partial credit reflects working steps and zero means failure or no evidence. Repeat these checks unchanged on retest.

| Criterion | Outcomes and evidence | Score |
|---|---|---:|
| First connection | Find the entry points 5, choose local accounts 0, preview safely 2, finish setup with an accurate status 2. Welcome is clear, discovery bypasses choice and the default form can save an empty session. | 9/20 |
| Returning users | Compare labeled accounts 4, identify the selected account 1, interpret remaining quota 2, trust the headline after failure 0. Labels and resets help, substitution and inverted fill undermine decisions. | 7/20 |
| Recovery and cancellation | See progress 4, find an appropriate retry 2, cancel without changes 0, recover damaged storage 0. Browser progress and reopening are visible. Saved state is at risk. | 6/20 |
| Settings and removal | Locate preferences 4, pause and resume 1, remove deliberately 0, recover failed changes 0. Tabs organize settings well. Disabling still triggers a request and deletion is immediate. | 5/20 |
| Self-service and billing | Find setup guidance 3, diagnose a failed connection 1, understand provider charges 2, understand history availability 1. README, tooltips and cap details help. About lacks troubleshooting, billing ownership and export guidance. | 7/20 |

## Coverage and evidence

I simulated the journeys below by tracing original Swift sources, README and tests. I inspected all eight supplied baseline PNGs for welcome, add, demo and 12-account views in light and dark. Welcome shows Scan, Add and Preview. Add shows two sign-in buttons alongside Verify and Add. Demo identifies itself and offers Exit Demo. Both multi-account renders show distinct project labels. The fixture suppressed discovery, so welcome does not establish first-launch privacy.

The supplied baseline log records 13 passing tests. I inspected the successful discovery, verification, callback and provider examples in `MultiAccountStoreTests.swift:42–124`, `OAuthTests.swift:16–32` and `ProviderParsingTests.swift:6–100`. I ran no tests or app. The following are code-confirmed paths with simulated reproductions. File references use unique original basenames. No customer incidents are asserted.

## Confirmed defects

| ID | Simulated reproduction and actual result | Cause and required correction |
|---|---|---|
| CX01 · P0 | Start with a writable but malformed accounts file and one discoverable profile. Startup can replace the original file with the scan result, losing recoverable entries. | `ProfileStore.swift:33–49` maps read and decode failures to an empty array. `UsageMonitorEngine.swift:46–52` then saves discoveries. Preserve the bytes, stop writes and offer Retry or restore. |
| CX02 · P0 | Edit a saved manual token, enter a bad replacement, Verify and Cancel. A successful Keychain write already replaced the working token. Verification can also change saved email, history and cache. | `AddEditAccountSheet.swift:52,217–235,258–263,288–294` builds a draft by writing to the existing key. `UsageMonitorEngine.swift:196–218` persists results. Isolate the draft, verify in memory and commit only on explicit save. Retain the previous connection on failure. |
| CX03 · P1 | Launch empty with two local profiles, or remove the last local profile and relaunch. Discovery adds enabled accounts and startup polls them. Scan also imports every new match. | `UsageMonitorEngine.swift:46–52,65–68,109–118,285–291`, `AccountDiscovery.swift:11–44,109–123`, `AccountProfile.swift:73`. Separate discovery from enrollment. Start empty, show selectable results and poll only confirmed choices. |
| CX04 · P1 | Pin a real account, enter Preview, expand a sample and press Pin. The real pin clears because no saved ID matches. Sample Refresh also reaches the ordinary provider probe. | `PopoverDashboardView.swift:268–297`, `UsageMonitorEngine.swift:144–148,259–268,300–305,348–373`. Use separate preview actions and stores. Reject unknown IDs and prevent real requests from sample cards. |
| CX05 · P1 | Select an Antigravity file entry for Work, then remove Work from a file containing Personal. Refresh can request Personal under the Work profile. | `AntigravityProbe.swift:48–49,75–90` falls back to the first record. Require an exact key or show “Work was not found. Choose another account.” Keep shared model pools under their owner. |
| CX06 · P1 | Press Add with the initial Codex defaults and no browser approval. Settings describes a signed-in session while the probe asks for sign-in. Re-Verify can say “Signed In, Verification Pending” even when credentials are absent. | `AddEditAccountSheet.swift:54–61,232–239,276–277`, `AccountProfile.swift:35–36`, `CodexProbe.swift:9–16,60–63`, `AccountSignInView.swift:127–135`. Derive status from the result, offer one Sign In action and preserve an unfinished draft on return. |
| CX07 · P1 | Simulate a Grok billing response of `{}`. The app supplies “SuperGrok” and can show Verified without a meter. Offline Codex with one recent session can contribute “92%” remaining to the menu. | `GrokProbe.swift:171–175,224–235`, `CodexProbe.swift:252–265`, `UsageSnapshot.swift:85–89`, `UsageMonitorEngine.swift:220–230,308–339`. Require provider evidence for plans and live quotas. Show local activity as counts and offer Retry for missing data. |
| CX08 · P1 | In Gauge + Pinned Account, fail Work while Personal is healthy. The unlabeled percentage silently switches to Personal. An old usable cache also qualifies at restart. | `UsageMonitorEngine.swift:54–56,308–332`, `UsageSnapshot.swift:142–144`, `StatusBarController.swift:96–112`. Resolve the pin first, validate freshness and show an unavailable state with the affected account and last success. |
| CX09 · P1 | Select Remaining. Both many-account images show “33% left” over a roughly two-thirds-full bar. Demo shows “14% left” over an almost full bar. | `PaceBarView.swift:18–24,64–82` switches the text alone. Use the same quantity for label, fill and pace marker. Explain the marker in accessible text. |
| CX10 · P1 | Disable the only account and save. The app immediately fetches it once more and shows “No AI Accounts Added Yet.” A customer looking to resume is directed toward setup. | `UsageMonitorEngine.swift:144–148,173–178,300–305`, `PopoverDashboardView.swift:82–84,302–329`. Guard every refresh and late result. Distinguish paused, filtered and genuinely empty lists. Offer Resume in Accounts. |
| CX11 · P1 | Click the Accounts trash icon once. The profile, local history and app-owned credential are targeted immediately. A failed credential delete or profile save goes unreported. | `SettingsView.swift:184–190`, `UsageMonitorEngine.swift:242–257,294–296`. Confirm the named local removal and its scope, state that provider billing continues, handle failures and offer safe retry. |
| CX12 · P2 | Scan a clean machine with no matches. The popover says “All local accounts are already tracked.” Settings discards the result. | `PopoverDashboardView.swift:383–392`, `SettingsView.swift:104–106`, `AccountDiscovery.swift:133–139`. Return separate no-match, duplicate and access-failure outcomes with Add Account or Retry in each entry point. |
| CX13 · P2 | With a valid session, simulate an offline Codex refresh without local fallback. The visible action is Sign In. Account-specific Refresh is hidden behind a header tap. | `CodexProbe.swift:19–34,125–137`, `AccountCardView.swift:82–85,101–118,170–180`. Distinguish network failure from expired credentials. Expose Retry inline and provide a keyboard-operable disclosure. |

## Potential concerns

- A customer could read “$32.00 left” as prepaid credit. The Grok example computes unused monthly cap from $50 less $18 spent (`GrokProbe.swift:200–221`, `AccountCardView.swift:233–244`). Use “$32 remaining under monthly cap.” ShadowTracker monitors usage. The provider manages charges, refunds and cancellation.
- I looked for Help and export in the right-click menu, expanded card and Settings including About (`StatusBarController.swift:193–205`, `AccountCardView.swift:131–180`, `SettingsView.swift:13–26,234–263`). I found tooltips and a trend, no dedicated troubleshooting or export action. A customer seeking a dispute record could share a screenshot exposing account details. Export is outside the stated release requirements.

## P4 options

Add a short Help page covering account identity, retry, pause, removal and provider billing. Include app version and a preview of any redacted support summary. If usage export is added, let customers choose an account and dates, exclude secrets and label coverage gaps. Distinguish sampled history from provider invoices.

## Ten hypothetical one-star reviews

All ten are fictional customer simulations. Each includes its basis and prevention.

| # | Hypothetical ★☆☆☆☆ review | Grounding and prevention |
|---|---|---|
| 1 | “I opened it to look around. Why was my work login already there?” | CX03. Ask which profiles to track before polling. |
| 2 | “I tried the demo and lost the account I’d pinned.” | CX04. Keep preview controls local to the demo. |
| 3 | “I hit Cancel after testing a new token. Now the old one doesn’t work.” | CX02. Save credentials only when confirmed. |
| 4 | “My work account disappeared from the file. The app showed my personal quota under Work.” | CX05. Stop on a missing match and offer reselection. |
| 5 | “It says I’m signed in and asks me to sign in again.” | CX06. Show one consistent connection state. |
| 6 | “Did I just buy SuperGrok? It shows a paid plan with no numbers.” | CX07. Omit unsupported plan names and explain provider billing. |
| 7 | “I thought I had plenty left. The bar was almost full.” | CX09. Match the fill to the selected percentage. |
| 8 | “I paused tracking. Now it wants me to set everything up again.” | CX10. Show paused profiles with Resume. |
| 9 | “I clicked the bin once and my chart vanished. Did that cancel my subscription too?” | CX11. Confirm local deletion and explain continuing provider charges. |
| 10 | “Support asked for my usage. I can’t find Help or export, and my other accounts are in the screenshot.” | Plausible support scenario above. Explain history limits and offer a redacted single-account summary. |

## Required retest and unverified areas

1. Use isolated fake stores and request counters for clean start, two discoveries, denied access, no matches, selecting one, demo actions, exit, last removal and restart. Assert zero unselected requests and unchanged real state during preview.
2. Compare saved bytes, credential references, history and snapshots before and after failed verification, Cancel, Escape, window close, delayed replies, failed writes and malformed storage. Exercise OAuth denial, timeout and retry. Preserve the working connection.
3. Inject missing account keys, empty responses, offline activity, stale cache and two accounts with opposite balances. Check pin identity, state, retry and both percentage modes at 0, 33 and 100 in light and dark. Verify pause, wake and delete during refresh.
4. Walk a new and returning user through Settings, help, history limits and local removal with keyboard and VoiceOver. Ask who bills them, which account is active and how to recover. If export ships, test cancellation and inspect the output for private fields.

Live usability, provider journeys, native permissions and Keychain outcomes, accessibility, distribution and performance remain unverified by this reviewer. Reassess against the same five criteria after corrections and independent retesting.

## Round one challenge

**Product Officer · PRD-06.** Resolving the pin before filtering still leaves two healthy accounts competing for the headline. In a static simulation at `3dea6f5`, pin Work first, then check Pin to Menu Bar in Personal’s editor and save. Both rows show pins. The first wins, so reordering alone can change the displayed quota. Add and Edit bypass the single-pin logic in `togglePin` (`AddEditAccountSheet.swift:121,305–313`, `SettingsView.swift:32–34,47–49,145–151`, `UsageMonitorEngine.swift:165–178,259–281,319–323`). Enforce one pin across all save paths. Retest Add and Edit with distinct balances in pinned mode. Only Personal should remain pinned and supply the headline through reorder and restart.

## Round 2 · Customer experience and support · 4e7d451

**77/100, up 43 points. Block release · VERIFICATION INCOMPLETE.** Customers can now choose profiles, recognize an old reading and undo a mistaken filter. A failed scan can still look empty, and the app can retry while telling the customer to wait.

### Quality against the original four outcomes per criterion

| Criterion | Original → candidate | Points in original order and material change |
|---|---:|---|
| First connection | 9 → 17/20 | 5 + 4 + 5 + 3. One browser action, explicit selection and isolated preview. Live setup and partial scan failures remain unresolved (`add-light.png`, `debug.log:21–23,102–108,120`). |
| Returning users | 7 → 17/20 | 4 + 4 + 5 + 4. Correct fill and one pin. I changed the pin to Work, reordered and reopened. Work alone retained 85% left. On failure the headline disappeared even with Personal available (`UsageMonitorEngine.swift:478–519,534–545`, `debug.log:118`). |
| Recovery and cancellation | 6 → 14/20 | 4 + 3 + 4 + 3. Retry is visible. Staged saves and corrupt-file protection passed injected failures. Window-close races and restoring a backup still need end-to-end checks (`AccountConnection.swift:93–130`, `debug.log:11–19,98,128`). |
| Settings and removal | 5 → 15/20 | 5 + 4 + 4 + 2. Named confirmation defaults to Cancel. Cleanup survives restart. Login recovery remains incomplete (`SettingsView.swift:18–35,49–60`, `debug.log:77–89`, `accounts-dark.png`). |
| Self-service and billing | 7 → 14/20 | 4 + 3 + 3 + 4. Help explains subscriptions and local removal. Trends show the sampled span. Grok still calls unused spending capacity “left.” No usage export was found or required (`help-light.png`, `expanded-dark.png`, `GrokProbe.swift:172–187`, `AccountCardView.swift:191–202`). |

### Independent verification

| ID | Result | Evidence, limits and next test |
|---|---|---|
| ST-33 | **Partial** | Offline, 429 and 500 lead to Retry, 401 to reconnection (`failure-light.png`, `debug.log:112–114,198,208`, `UsageRequest.swift:14–40`, `AccountCardView.swift:110–150`). My offline 429 fixture returned a 120-second Retry-After. Refresh All then Retry completed two requests in 0.014 s. The engine has no deadline check (`UsageMonitorEngine.swift:183–204`). Honor the delay across triggers. Muse still treats every nonzero CLI exit as authentication failure (`MuseProbe.swift:63–83`). Test an offline CLI exit, launch failure, timeout and one spoken result per retry. |
| ST-37 | **Verified** | I exercised six cases in each unit. At 90% used and 95% elapsed the label was “Nearly empty,” at 35/10 “Above pace,” at 50/50 no warning. Unknown reset produced no target or pace claim at 10% or 80% used. 100% showed “Limit reached” (`QuotaPresentation.swift:27–41`, `PaceBarView.swift:54–75`, `demo-dark.png`, `ax.log:71–85`). |
| ST-38 | **Verified** | Welcome, paused and no-match states have separate actions. The supplied offscreen checks reached Manage Accounts and cleared filters (`ax.log:23–55,155–159`). With two providers I removed the filtered one, recovered the surviving row without a filter, paused it, reopened, resumed and reopened again. One request and one surviving row. Filter reset and Resume wiring checked in `PopoverDashboardView.swift:33–49,95–106,216–240`, `SettingsView.swift:167–172`. Native focus traversal remains untested. |
| ST-39 | **Partial** | Both entry points share selection, retry, empty and duplicate states (`StatusBarController.swift:65,289,297–314`, `LocalAccountsView.swift:26–48,56–88`). `debug.log:52–54,108` covers empty and missing roots plus selection. In my directory-only scan one readable Cockpit entry became zero without error after verified read denial. Malformed JSON did the same. Only the top directory throws (`AccountDiscovery.swift:24–26,181–185`). Report incomplete scans and test both entrances with a denied source beside a readable one. |
| ST-40 | **Partial** | Failure and pending approval now offer Open Login Items. Activation refreshes status only while General observes it and leaves a prior error intact (`SettingsView.swift:75–105`). Both General renders show the ordinary off state. Inject registration and removal failures, approval in another tab and external repair. Reconcile and clear resolved errors on return. |

### Newly confirmed defects and regressions

- **CX14 · P2 · Incorrect check time after restart.** With ten-minute-old observations, I ran mixed and wholly failed batches. Both retained the old quota timestamps correctly. Reopening moved “Checked” back 600 seconds before another result arrived. The engine reconstructs the attempt time from observation dates (`UsageMonitorEngine.swift:92,255–269`, `PopoverDashboardView.swift:65–67`). Save the attempt separately or omit it until checked this session.
- **CX15 · P2 · Inactive Muse subscription misreported.** My inactive-plan fixture returned “Signed in, no active Muse Code subscription.” The card now replaces that reason with “Local activity only” and Retry, even for an online account (`MuseProbe.swift:151–161`, `AccountCardView.swift:119–120`, `debug.log:210`). The original card displayed the reason. Preserve a safe inactive-plan message and test the rendered action.

### Coverage and confidence

I compared `3dea6f5` with `4e7d451`, inspected all 22 candidate images, reran 14 targeted offline XCTest cases successfully and ran separate Swift simulations from the pinned core using disposable stores and fake transport. No live app, provider or Keychain access. The supplied logs show two earlier cache-message failures, a passing rerun and 86 passing tests each in debug, release and both sanitizer runs (`round2.log:96–98`, `retest.log:95`, `debug.log:226`, `release.log:230`, `address.log:236`, `thread.log:236`). The 40 offscreen checks passed (`ax.log:209`). Unchanged core measurements show faster refresh with slightly slower reopening and higher peak memory (`Performance/README.md:3–16,23`).

Confidence is high for the exercised logic and moderate for native workflows. Require live keyboard, VoiceOver, permission, provider and supported-system checks before release. Packaging remains ad hoc. Simulated signing denial correctly produced no bundle (`package.log:25–27,45`). Later working edits are outside this assessment.

## Round 3

**85/100, up from 77. Block release · VERIFICATION INCOMPLETE.** I compared `544ba1d` with `4e7d451`. Later working edits are excluded. Discovery can silently skip an account, and Retry ignores a provider’s wait instruction.

| Criterion | Score | Original outcome order and evidence |
|---|---:|---|
| First connection | 18/20 | 5 + 4 + 5 + 4. Opt-in selection, clear browser action and preview isolation. Partial scans look complete (`add-light.png`, `windows.log:33–42`). |
| Returning users | 19/20 | 4 + 5 + 5 + 5. Long names truncate. My PRD-06 edit pinned only the second “Studio” at 85% through reorder and restart. CX14 closed. Mixed and failed batches preserve check time and reading age (`BoardWorkflowTests.swift:58–110`, `debug.log:55–61`). |
| Recovery and cancellation | 15/20 | 4 + 3 + 4 + 4. Interrupted cleanup, damaged history and cancelled saves recovered in fixtures. Real window closure and backup restoration remain untested (`debug.log:306–319,340–348`). |
| Settings and removal | 18/20 | 5 + 5 + 4 + 4. Return and Cancel preserved both accounts. Removal targeted row two and spared a subsequent replacement (`controls.log:120–132`, inline confirmation). |
| Self-service and billing | 15/20 | 4 + 4 + 3 + 4. Help separates removal from cancellation. Trends explain 48 hours. No usage export found or required. Distinguish Grok’s spending cap from prepaid credit (`GrokProbe.swift:163–184`, `AccountCardView.swift:203–214`). |

| ID | Verdict | Independent evidence at the candidate |
|---|---|---|
| ST-33 | Partial | Offline offers Retry and 401 requests sign-in. My simulated 429 with a 120-second Retry-After accepted Refresh All and Retry in 0.010 seconds. Enforce the deadline across triggers. Muse still treats every nonzero CLI exit as authentication failure (`UsageRequest.swift:15,36–37`, `MuseProbe.swift:63–83`). |
| ST-37 | Verified | Seven fixtures in both units. At 90% used and 95% elapsed I got “Nearly empty,” at 35/10 “Well above pace,” at 50/50 no warning. Missing resets gave no pace target (`QuotaPresentation.swift:43–57`). |
| ST-38 | Verified | Welcome, Manage Accounts and Clear Filters have distinct paths. Resume after restart made one request (`ax.log:23–55,158`, `controls.log:90–92`, `debug.log:59`). |
| ST-39 | Partial | Empty and unavailable roots differ. Malformed and denied Cockpit files disappeared silently. My mixed scan found only Codex until I restored access and both appeared. Flag incomplete scans at both entry points (`AccountDiscovery.swift:24–26,188–192`). |
| ST-40 | Verified | With a service double, extracted handlers and toggle showed actual state and guidance on registration failure, removal failure and pending approval. External approval and removal cleared stale errors on refresh, wired to appearance and activation (`SettingsView.swift:76–113`). |
| ST-51 | Verified | I exercised the extracted card branch in both privacy modes. Only inactive Muse showed a missing plan. Active Muse, offline Muse and local Claude did not. Settings says “Inactive plan.” Retry remains generic. Prefer “Choose Account” (`AccountCardView.swift:122–147`, `SettingsView.swift:213`). |

I reran 26 offline tests successfully and inspected all 26 final renders. Supplied logs show 134 passes per configuration, 40 accessibility checks, 50 controls checks and 40 window checks plus a rejected misrouting control. Two privacy AXPress calls returned false despite changed state. Window doubles exclude native focus and sheets. Matched warm refresh improved, while reopening regressed by up to 1.573 ms (`Performance/final/README.md`, original baseline). Ad hoc packaging passed relative-path and signing-denial checks. Still required are native keyboard and VoiceOver checks, real provider, Keychain and Login Items tests, supported OS coverage, distribution signing and notarization.

## Round 4

**18 + 19 + 16 + 18 + 17 = 88/100**, up from 85. **Block release · VERIFICATION INCOMPLETE.** Compared `544ba1d` with `2ced119` (production `0216307`). Later edits excluded.

| Criterion | Score | Original outcome order and rationale |
|---|---:|---|
| First connection | 18/20 | 5 + 4 + 5 + 4. Cockpit recovery preserves consent. A denied sibling folder can still look absent. |
| Returning users | 19/20 | 4 + 5 + 5 + 5. Three colliding pin names now match distinct Settings entries. Long labels truncate (`close/disclosure.log:88–102`, `failure-dark.png`). |
| Recovery and cancellation | 16/20 | 4 + 4 + 4 + 4. CLI advice and 429 enforcement improved. Cancel rejects late scans. Some waits remain invisible (`close/windows.log:33–45,55–58`). |
| Settings and removal | 18/20 | 5 + 5 + 4 + 4. Removal targeted the chosen duplicate. Native modal focus remains untested (`close/controls.log:127–132`). |
| Self-service and billing | 17/20 | 4 + 4 + 4 + 5. Grok identifies the monthly cap and hides expired amounts. Trends identify gaps. Upgrade guidance explains recovery (`AccountCardView.swift:209–217`, `close/debug.log:331,360`, `close/disclosure.log:59–86`, `README.md:23`). |

| ID | Verdict | Original case retested |
|---|---|---|
| ST-33 | Verified | My 429 fixture counted one request across Retry, forced refresh, verification and reopen. Retry worked after expiry. Only 401 prompted sign-in among 401/429/503. Fake Muse distinguished offline, unknown exit, launch failure, timeout, throttling and rejected login (`close/debug.log:239–251`). |
| ST-37 | Verified | In both units, 90/95 showed “Nearly empty,” 35/10 “Well above pace,” 50/50 no warning and missing reset no target. |
| ST-38 | Verified | Manage Accounts, Clear Filters and one refresh on resume after restart passed (`close/ax.log:55,159`, `close/debug.log:48`). |
| ST-39 | Verified | Malformed and denied Cockpit files produced warnings alongside Codex. Repair cleared the warning and kept only Codex selected. |
| ST-40 | Verified | A service double confirmed registration and removal errors cleared after external changes. Live activation and reopening remain unverified (`SettingsView.swift:76–113`). |
| ST-51 | Verified | In both privacy modes, only inactive Muse showed plan guidance. Controls included active Muse, offline Muse and local Claude. Retry remains generic. |

### Additional support findings at 2ced119

- **CX16 · P2.** HTTP 503 with a 120-second Retry-After accepted two simulated requests in 0.0015 seconds. Honor explicit waits on 503 too (`UsageRequest.swift:33–35`).
- **CX17 · P2.** Denying access to `.codex-work` beside readable Cockpit silently dropped Codex. With Cockpit already tracked, the view would claim all profiles were listed. Distinguish denied from absent files (`AccountDiscovery.swift:215–234`, `LocalAccountsView.swift:29–36`).
- **CX18 · P2.** A throttled edit left no snapshot and an idle engine. The card maps this to “Checking usage…”. Private mode hid a saved 429 deadline. Show the wait and disable Retry (`UsageMonitorEngine.swift:325,447–456,483–486`, `AccountCardView.swift:49–53,136–165`).

I inspected 26 renders and reran 45 offline tests successfully. Supplied logs show 155 passes per configuration after the legacy key and descendant fixture corrections. The missing marker remains unexplained (`qualify/descendant-failure.log:66`). Paired 48-account full-history median refresh rose 1.9% and reopening 8.7% (`Performance/close/paired/full/stages.csv`). Two privacy AXPress warnings persist. Mandatory checks still include native keyboard, VoiceOver announcements, live providers, Keychain, Login Items, supported systems, distribution signing and notarization.

## Round 5

**19 + 19 + 17 + 18 + 17 = 90/100**, up from 88. **Block release · VERIFICATION INCOMPLETE.** I compared `2ced119` with frozen `9332820`. Verified applies to the specified cases. Unaffected Round 4 results carry forward.

| Criterion | Score | Original outcome order and change |
|---|---:|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Repairing folder access preserves selection. Browser guidance matches the available action. Live setup remains pending. |
| Returning users | 19/20 | 4 + 5 + 5 + 5. A rejected edit preserves the saved quota. Long names still truncate (`finish/debug.log:270–272`, `finish/screens/failure-dark.png`). |
| Recovery and cancellation | 17/20 | 4 + 5 + 4 + 4. Timed retry now works. File warnings track outstanding repairs in either order (`finish/debug.log:356`). |
| Settings and removal | 18/20 | 5 + 5 + 4 + 4. Targeted removal still passes. Settings can misstate progress (`finish/controls.log:127–132`). |
| Self-service and billing | 17/20 | 4 + 4 + 4 + 5. Help separates removal from subscription cancellation. Backup and Retry Cleanup instructions are clear. Mention Python 3 beside Copy Command for the optional Claude helper and include Continue in Browser in upgrade guidance (`README.md:23,31–33,40–41`, `AddEditAccountSheet.swift:233–264`). |

| ID | Verdict | Evidence |
|---|---|---|
| ST-33 | Verified | CX16. My numeric and HTTP-date 503 fixtures each made one request across manual, forced, automatic, verification and restart paths. The sibling made three. A short wait permitted a second request after expiry. An absent header allowed immediate retry. Malformed text incurred the 120-second fallback (`UsageRequest.swift:33–49`). |
| ST-39 | Verified | CX17. I denied the Codex folder and file separately beside tracked Cockpit. Both warned. Repair offered Codex unchecked and preserved Cockpit selection. Both routes share discovery (`StatusBarController.swift:66,300–323`, `finish/discovery.log:48–95`). |
| ST-60 | Verified | CX18 dashboard. In both privacy modes my extracted card logic showed deadlines for saved 429, empty draft and Grok reset waits. Grok retained 25% used and $7.50 under cap. The supplied offscreen check blocked both early actions and accepted each once after expiry (`finish/retry.log:18–120`). |
| ST-63 | Verified | Across Codex, Grok and Muse, extracted help matched Continue in Browser for empty references and Sign In Again for legacy references. Bound references make no claim about item presence. Window doubles preserved drafts on cancellation (`AddEditAccountSheet.swift:50–60,187–189,254–270`, `finish/windows.log:21–23`). |

**Residuals.** After a throttled edit with no prior reading, my extracted Settings status said “Checking…” while the engine was idle. The expanded no-reading card also exposed “Reading from” with a timestamp in the accessibility tree (`SettingsView.swift:153,208`, `finish/retry.log:18,34,54`). Show the wait in Settings and reserve reading dates for observations. Repeat verification changed a 503 from “temporarily unavailable” to “limiting requests” without another request. Preserve the cause or give neutral timing (`UsageMonitorEngine.swift:495–506,513–515`).

I reran 64 offline tests successfully, including the Python helper, and inspected eight renders. Supplied evidence shows 172 passes per configuration and 16/16 packaging race checks. Paired 48-account full-history refresh improved 1.1%. Two privacy AXPress warnings remain. Native keyboard use, VoiceOver, Login Items activation, Keychain, providers, supported OS coverage, distribution signing and notarization remain unverified.

## Round 6

**19 + 19 + 18 + 19 + 18 = 93/100**, up from 90. **Block release · VERIFICATION INCOMPLETE.** I compared `9332820` with frozen `efd775d`. Round 5 findings on discovery consent, account selection, quota interpretation, subscription cancellation and history export carry forward. No regression surfaced in the assigned cases.

| Criterion | Score | Original outcome order and change |
|---|---:|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Upgrade help now names both browser actions and the Muse folder. Live setup remains pending. |
| Returning users | 19/20 | 4 + 5 + 5 + 5. Failed edits preserve the last observation. Long labels still truncate. |
| Recovery and cancellation | 18/20 | 5 + 5 + 4 + 4. Waits now show progress accurately. Cancelled saves with failed cleanup remain recoverable after restart (`r6/debug.log:434`). |
| Settings and removal | 19/20 | 5 + 5 + 4 + 5. A stale removal callback spared the replacement. Paused readings survived repair and two reopens (`r6/controls.log:130–134`, `r6/debug.log:396–398`). |
| Self-service and billing | 18/20 | 4 + 5 + 4 + 5. Repeat checks no longer misdiagnose outages. Help explains rollback, Retry Cleanup and who controls subscriptions (`README.md:23,37–41`, `SettingsView.swift:21–25,265–269`). |

| ID | Verdict | Evidence |
|---|---|---|
| ST-33 | Verified | In six offline simulations, 429 and 503 gave distinct initial causes. Repeat saved and draft checks said “Checks paused” with the same deadline and no response body. Saved waits survived reopening. Forced and individual refreshes made no early request. The sibling refreshed once and the next attempt returned 37% used after expiry (`UsageRequest.swift:52–69`, `UsageMonitorEngine.swift:551–576`). |
| ST-66 | Verified | I resumed paused accounts after failed edits and forced refresh. In both privacy modes, extracted Settings and card logic showed the wait. After expiry empty accounts said “Retry now” with no reading date. Prior readings kept their date and returned to “Tracking.” Supplied accessibility traces confirm the text and one callback per enabled action (`r6/controls.log:135–146`, `r6/retry.log:18–122`). |

**Remaining friction.** Point “Retry now” to the dashboard. It is static text in Settings. Mention Python 3 beside Claude’s Copy Command (`SettingsView.swift:172–205`, `AddEditAccountSheet.swift:234–265`, `README.md:31`).

I reran 86 targeted tests successfully and inspected ten renders. Supplied logs show 182 passes per configuration. Two privacy AXPress warnings persist despite state changes. Native keyboard and VoiceOver, Login Items, Keychain, providers, supported OS coverage, distribution signing and notarization remain separate release gates.

## Round 7

**19 + 17 + 18 + 16 + 19 = 89/100**, down four from 93. **Block release · VERIFICATION INCOMPLETE.** All three assigned fixes passed. I reproduced a separate data-loss case on both `efd775d` and frozen `4c8e2c8`.

**CX19 · P0 · Rejected edit overwrites history.** Two engines shared one isolated store with no saved emails. Work was pinned at 12% used and Other at 14%. Through `AccountConnection.save`, one engine switched Work to Personal’s folder at 72%, refreshed Other to 74% and stopped. I confirmed Personal showed 28% left. The stale engine attempted another verified folder change. ShadowTracker rejected it and advised reopening. On two reopens before polling, Personal showed **88% left** with Work’s trend. Other lost its newest sample and reverted to 14%. A rejected rename preserved all three files byte for byte.

The app writes both reading files before checking for conflicting account changes, then restores stale memory on rejection (`UsageMonitorEngine.swift:736–750,883–889`). Check for conflicts before writing. Protect all three files together and retest both cases for unchanged bytes. The README advises against multiple copies.

| Criterion | Score | Original outcome order and change |
|---|---:|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Consent and preview carry forward. Live setup pending. |
| Returning users | 17/20 | 4 + 5 + 5 + 3. CX19 preserved the pinned name but misreported quota. |
| Recovery and cancellation | 18/20 | 5 + 5 + 4 + 4. Retry works. Draft cancellation and damaged-file results carry forward. |
| Settings and removal | 16/20 | 5 + 5 + 4 + 2. Pause and removal carry forward. CX19 defeats failed-edit recovery. |
| Self-service and billing | 19/20 | 5 + 5 + 4 + 5. Claude now explains its prerequisite. |

| ID | Verdict | Evidence |
|---|---|---|
| ST-70 | Verified | My 20 offscreen cards covered five ages, both privacy modes and both expansion states. The $7.50 balance showed age only above 2,100 seconds, through expiry. Empty controls omitted reading dates (`r7/retry.log:18–57,123–221`). |
| ST-72 | Verified | With and without prior usage in both modes, “Retry in dashboard” fit and was accessible after expiry. Early presses made no request. Retry checked only the chosen account once and restored Tracking (`SettingsView.swift:172–185,226`). |
| ST-73 | Verified | Both folder choices exposed “Requires Python 3” before Copy Command. Only a press changed my test clipboard. Both commands preserved formatter output and saved only capture time and quotas. Missing helper directed users to the bundle (`AddEditAccountSheet.swift:234–265`). |

**CX20 · P3.** For one collapsed account, the 110-point viewport hid the balance during the wait in both modes. Scrolling 51 points revealed it. Size for the warning and amount (`PopoverDashboardView.swift:149–160`).

**Hypothetical complaints.** Prior results for 1–3 and 5–9 carry forward on their original paths (`r7/windows.log:21–23,43–54`, `r7/controls.log:130–134`). CX19 recreates complaint 4 through another path. For 10, Help covers backups, cleanup and continuing subscriptions. Dashboard privacy and 48-hour history are documented. No usage export surfaced (`README.md:38–41`).

Supplied logs show 188 passes per configuration and two privacy AXPress warnings. Native keyboard, VoiceOver, Login Items, Keychain, providers, supported systems, signing and notarization remain separate gates.

## Round 8

**19 + 18 + 18 + 17 + 19 = 91/100**, up two from 89. **Block release · VERIFICATION INCOMPLETE.** I compared `4c8e2c8` with frozen `306b2da`. The original rejected edit now preserves the files. A pending refresh can still undo that protection.

| Criterion | Score | Original outcome order and change |
|---|---:|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Helper instructions now match availability. Live setup pending. |
| Returning users | 18/20 | 4 + 5 + 5 + 4. Reopening immediately preserved the pinned percentage. A late refresh can still substitute Work’s quota. |
| Recovery and cancellation | 18/20 | 5 + 5 + 4 + 4. The conflict message gives correct reopening instructions. |
| Settings and removal | 17/20 | 5 + 5 + 4 + 3. Both rejected edits and successful replacements preserved sibling readings in the original cases. |
| Self-service and billing | 19/20 | 5 + 5 + 4 + 5. Existing export guidance works without the helper. |

| ID | Verdict | Evidence |
|---|---|---|
| ST-74 | Partial | CX19 passed 16/16 direct cases across two headline modes and current and legacy cache formats. Twelve rejected changes preserved all three files byte for byte. Four successful replacements kept Other’s entire series through two reopens and a subsequent refresh. The overlapping case below still loses data. |
| ST-75 | Verified | CX20 passed 32 full offscreen popovers covering fresh, stale, empty and quota readings, waits on/off, both appearances and privacy modes. My captures and `CreditLayout` show age, deadline and $7.50 together at zero scroll. The 161-point content fits 170 points. Expansion, collapse, scrolling 12 accounts, filtering and clearing passed (`PopoverDashboardView.swift:149–169`). |

**P0 residual · CX19.** Hold Other’s refresh in the older engine. In the second engine replace pinned Work (12% used) with Personal (72%). Reject a third folder in the first engine, then release Other. Both reading files reverted. With `4c8e2c8` seed data, two reopens showed **88% left instead of 28%**. A fresh 91% reading left the wrong trend [12, 91]. With `306b2da` seeds, two reopens withheld the reading but the trend recovered only [91]. Both controls without a late refresh retained [72, 91]. Recheck ownership before flushing and stop stale writers on conflict (`UsageMonitorEngine.swift:490–500,588–613,781–783`).

**Complaint 4.** Removing Work from synthetic Cockpit arrays and dictionaries by ID or email prompted reselection and cleared the headline through restart. The separate conflict path above remains open. All eight helper cases passed. Missing bundles offered the existing usage file without Copy Command (`AddEditAccountSheet.swift:233–271`).

Round 7 consent, preview, cancellation, retry, pause, removal, subscription and export scope carries forward. Supplied logs show 198 passes per configuration and two privacy AXPress warnings. Native keyboard, VoiceOver, Login Items, Keychain, providers, supported systems, signing and notarization remain separate gates.

## Round 9

**19 + 17 + 18 + 19 + 19 = 92/100**, up one from 91. **Block release · VERIFICATION INCOMPLETE.** Comparing `306b2da` with frozen `7e5526a`, I reproduced all six CX19 failures on the earlier build. All eight original cases, including two controls, now preserved all three files, 28% left across two reopens and the subsequent [72, 91] trend.

| Criterion | Score | Original outcome order and change |
|---|---:|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Consent and preview carry forward. Live setup pending. |
| Returning users | 17/20 | 4 + 5 + 4 + 4. A restored chart can combine two accounts. |
| Recovery and cancellation | 18/20 | 5 + 5 + 4 + 4. Conflict advice worked. Draft cancellation carries forward. |
| Settings and removal | 19/20 | 5 + 5 + 4 + 5. Rejected edits preserved newer data. Pause and removal carry forward. |
| Self-service and billing | 19/20 | 5 + 5 + 4 + 5. Helper, billing and export findings carry forward. |

| ID | Verdict | Evidence |
|---|---|---|
| ST-74 | Partial | Sixteen direct save controls, 36 refresh, cancellation, stop and expiry cases across both headline modes, and a 30-second timer passed. A successful reconnect still permits an older sibling observation to replace a newer balance. |
| ST-46 | Partial | All 360 migrations from actual `efd775d` and `4c8e2c8` writers withheld unverified readings through offline checks, including automatic discovery, shared emails, Cockpit selectors and paused profiles. Another 336 source-tagged controls passed. A missing cache still permits the wrong account’s trend. |

**CX21 · P1.** Hold a simulated Claude export at 24% used. Another engine saves 74% for that account. Reconnect its sibling in the first engine, then release the older export. The pin changed from 26% to **76% left** through two reopens. The trend still ended at 74% used. No edit and rename controls kept 26%. Compare observation times before replacing the snapshot (`UsageMonitorEngine.swift:568–575,814–815,838–844`).

**CX22 · P1 · Complaint 4.** Restore Personal over Work with the same row and folder but different email, without the cache. The expanded card and accessibility text showed **12% → 91%** under Personal after two restarts. Automatic and custom folders both failed. Intact caches and the prior build passed. Require provider and account evidence alongside the source before recovering an unpaired chart (`AccountProfile.swift:23–30`, `UsageMonitorEngine.swift:237–252`).

The upgrade instructions match observed refresh and resume behavior. Advise restoring all three files from one backup while closed (`README.md:23,41–42`). Round 8 layout and retry results carry forward. Supplied logs show 204 passes per configuration and two privacy AXPress warnings. Native keyboard, VoiceOver, Login Items, Keychain, providers, supported systems, signing and notarization remain separate gates.

## Round 10

**19 + 17 + 19 + 19 + 18 = 92/100**, unchanged from Round 9. **Block release · VERIFICATION INCOMPLETE.** I compared `7e5526a..0579243` and reran isolated simulations against the frozen debug core. Both original failures reproduced on the earlier build.

| Criterion | Score | Original outcome order and change |
|---|---|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Consent and preview carry forward. Live setup pending. |
| Returning users | 17/20 | 4 + 5 + 4 + 4. Equal timestamps can still change the headline. |
| Recovery and cancellation | 19/20 | 5 + 5 + 4 + 5. Restored account separation earned one point. Draft cancellation and retry carry forward. |
| Settings and removal | 19/20 | 5 + 5 + 4 + 5. Prior layout, pause and removal results stand. |
| Self-service and billing | 18/20 | 5 + 4 + 4 + 5. Incorrect switch guidance cost one point. Helper, billing and export coverage carries forward. |

| ID | Verdict | Evidence |
|---|---|---|
| ST-74 | Partial | CX21 now retains 26% left for older exports and accepts 8% for newer ones, including subsecond differences. Eight CX19 controls, 36 refresh and interruption cases and the timer passed. Ties still fail. |
| ST-46 | Verified | CX22 and complaint 4 passed. Across five writer revisions, 904 polled restore cases and 16 history-only restores passed through two reopens. Offscreen cards and accessibility text showed 12% → 91% only for verified Work. Personal showed 9% left without Work’s trend. Four missing Cockpit selections required reselection. |

**CX23 · P1.** Repeat CX21 with both captures at the same second, the helper’s precision (`claude-statusline.py:74`). Releasing 24% used after a sibling reconnect displaced committed 74% in four consecutive runs. The pin showed **76% left**, Tightest switched to Personal at 58% and history retained 74% used through two reopens. Apply the committed-value tie rule to late successes too (`UsageMonitorEngine.swift:522–524,589–594,866–869`). Test both modes.

**CX24 · P2.** First refresh bound Work in automatic and custom Codex folders. After switching sign-ins, Edit retained Work and adding the same folder failed duplicate validation. Replace the advice in `README.md:23` with “Sign back into Work or add Personal using a separate profile folder.” The latter succeeded (`AccountSetupDraft.swift:145–151,194–197`, `AccountConnection.swift:94–110`). The three-file restore advice is accurate.

Supplied Round 10 logs show 210 passes per configuration and two privacy AXPress warnings. Native keyboard, VoiceOver, Login Items, Keychain, providers, supported systems, signing and notarization remain unverified here.

## Round 11

**19 + 17 + 18 + 19 + 19 = 92/100**, unchanged from 92/100. **Block release · VERIFICATION INCOMPLETE.** I compared `0579243..1f4a040` and reran isolated simulations against the frozen debug core. Offscreen cards and accessibility text confirmed both remaining failures after two reopens.

| Criterion | Score | Original outcome order and change |
|---|---|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Consent and preview carry forward. Live setup pending. |
| Returning users | 17/20 | 4 + 5 + 4 + 4. A failed check can still separate the quota from the chart. |
| Recovery and cancellation | 18/20 | 5 + 5 + 4 + 4. Mixed histories during upgrade cost one point. Draft cancellation and retry carry forward. |
| Settings and removal | 19/20 | 5 + 5 + 4 + 5. Layout, pause and removal carry forward. |
| Self-service and billing | 19/20 | 5 + 5 + 4 + 5. Correct guidance regained one point. Helper, billing and export results stand. |

| ID | Verdict | Evidence |
|---|---|---|
| ST-74 | Partial | CX23 reproduced on `0579243`. The fix kept 26% left in both modes. All 48 export cases preserved the expected cache and trend. Eight CX19 controls, 36 interruption and refresh cases and the timer passed. CX25 remains. |
| ST-46 | Partial | 1,080 restores across six writers, 16 history-only restores, four missing Cockpit selections and 80 direct upgrades with an identified first poll passed. Staged upgrades exposed CX26. |
| CX24 | Verified | Following `README.md:23`, I restored Work and added Personal in a separate folder. Automatic and custom setups kept 88% and 9% left distinct through two reopens. |

**CX25 · P1.** Record 74% used, simulate an unavailable Claude export, then return 24% used at the same second or one second earlier. Both modes showed **76% left** while the trend ended at **74% used**. All four failed. Eight uninterrupted or newer controls passed. Preserve the last successful capture time across failures and withhold conflicting readings (`UsageMonitorEngine.swift:539–546,610–615`).

**CX26 · P1 · Complaint 4.** Upgrade `4c8e2c8` through `0579243`, poll Work at 42%, then switch to Personal before the first `1f4a040` check. In 64/80 cases Work showed Personal’s **9% left** and **42% → 91%**. Reusing Cockpit key Org failed even with Work’s email cached. All 16 selector-only variants also carried forward unproven history. Check cached email alongside the key and start a separate series when ownership cannot be established (`UsageMonitorEngine.swift:575–581,603–627`).

Supplied logs show 213 passes per configuration and two privacy AXPress warnings. Native keyboard, VoiceOver, Login Items, Keychain, providers, supported systems, signing and notarization remain unverified here.

## Round 12

**19 + 18 + 19 + 19 + 18 = 93/100**, up one from 92/100. **Block release · VERIFICATION INCOMPLETE.** I compared `1f4a040..c5bc2be`, reproduced CX25 and CX26 on the earlier build and reran isolated simulations against the refreshed debug core. I checked offscreen cards and accessibility text after two reopens.

| Criterion | Score | Original outcome order and change |
|---|---|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Consent and preview carry forward. Live setup pending. |
| Returning users | 18/20 | 4 + 5 + 4 + 5. Conflicting balances stay hidden. A valid weekly balance can disappear. |
| Recovery and cancellation | 19/20 | 5 + 5 + 4 + 5. Upgrade separation restored. Draft cancellation and retry carry forward. |
| Settings and removal | 19/20 | 5 + 5 + 4 + 5. Layout, pause and removal carry forward. |
| Self-service and billing | 18/20 | 5 + 5 + 3 + 5. False subscription advice cost one point. Helper and export coverage stand. |

| ID | Verdict | Evidence |
|---|---|---|
| ST-74 | Partial | CX25 passed. All four interrupted older or tied exports withheld the balance. Eight controls, repeated interruptions, subsequent fresh readings, 48 export comparisons, 36 refresh and interruption cases and the timer passed. CX27 remains. |
| ST-46 | Verified | CX26 fell from 64/80 mixed histories to zero. Cached Work email blocked Personal even with Cockpit key Org. Without email evidence, Personal started fresh. All 16 selector-only, 80 direct upgrade and 80 same-owner controls passed. |
| ST-78 | Verified | Following `README.md:23`, restoring Work and adding Personal in a separate folder kept 88% and 9% left distinct in automatic and custom setups. |

**CX27 · P1.** First read a two-minute-old Claude export after its 90%-used five-hour window resets. Weekly usage is 38%. Refresh or reopen the identical export and **62% left disappears** in both modes. Four failures, 12 passing controls, all 16 passed previously. Compare the same window when recording and validating a sample. The engine records the current maximum but checks the maximum at capture (`UsageMonitorEngine.swift:406–415,600,689–696`).

**CX28 · P2.** Interrupt a simulated active Muse Power save after history writes and before cache replacement. Browser and CLI cards incorrectly reported **no active subscription** through two reopens. Fresh checks cleared it. Uninterrupted and inactive controls passed. Give conflicting readings a dedicated retry message. Reserve subscription advice for confirmed inactivity (`UsageMonitorEngine.swift:411–414,757–766`, `AccountCardView.swift:178–179`, `QuotaPresentation.swift:4–8`).

Supplied logs show 218 passes per configuration and two privacy AXPress warnings. Native keyboard, VoiceOver, Login Items, Keychain, providers, supported systems, signing and notarization remain unverified here.

## Round 13

**19 + 18 + 19 + 19 + 19 = 94/100**, up from 93/100. **Block release · VERIFICATION INCOMPLETE.** I compared `c5bc2be..0f08842`, reran isolated simulations against the refreshed debug library and inspected offscreen cards and accessibility text.

| Criterion | Score | Original outcome order and change |
|---|---|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Setup guidance passed. Live setup pending. |
| Returning users | 18/20 | 4 + 5 + 5 + 4. Weekly quota recovered. A conflicting tie still changes the headline. |
| Recovery and cancellation | 19/20 | 5 + 5 + 4 + 5. Retry worked. Upgrade and cancellation results carry forward. |
| Settings and removal | 19/20 | 5 + 5 + 4 + 5. Layout, pause and removal carry forward. |
| Self-service and billing | 19/20 | 5 + 5 + 4 + 5. Correct plan advice regained one point. Export limits stand. |

| ID | Verdict | Evidence |
|---|---|---|
| ST-79 | Verified | CX27 fell from four failures to zero across 16 cases. Both modes also switched from 10% to 62% left when the short window expired between checks. |
| ST-74 | Partial | All 48 export comparisons and 12 repeated interruption cases passed. Two of 36 additional two-window cases failed. |
| ST-80 | Verified | Active Muse interruptions offered Retry. Only the inactive control showed plan advice. |
| ST-81 | Verified | Public and private Claude cards both identified the helper and folder. |

**CX29 · P1.** First read after the five-hour reset with both windows at 38% used. Refresh with the file missing. Restore the same capture second with weekly usage changed to 24%. Both menu modes jumped from **62% to 76% left** through two reopens. The chart retained 38%. One-second-older and uninterrupted controls passed. The expired percentage can satisfy the tie check. Retain the sampled window ID and reject conflicting values for that window (`UsageMonitorEngine.swift:410–416,701–702`).

### V2 extension

These four extra checks count within the five criteria.

1. **CX27 passed.** Replacing malformed local data with a valid weekly export retained 62% through unchanged refreshes and two restarts.
2. **CX28 passed.** Stopping browser and CLI fixtures between history and cache writes reproduced the false warning on Round 12. Pressing Retry on Round 13 restored 14% through two restarts.
3. **Inactive control passed.** Explicit inactivity survived two reopens. The uninterrupted active control kept 26%.
4. **Private setup passed.** Edit Connection targeted the correct row. The private accessibility tree omitted name, email and folder path.

**Additional hypothetical one-star reviews**

11. “My weekly quota disappeared when I reopened the app.” Prevent recurrence with the CX27 reset and restart test.
12. “After a crash it told me my paid plan was inactive.” Keep CX28’s retry message separate from confirmed inactivity.

Supplied logs show 40/40 hosted checks and 221 passes per configuration on rerun. One earlier CLI shutdown failure passed 20 repeats. Two privacy AXPress warnings remain. Native keyboard, VoiceOver, Login Items, Keychain, providers, supported systems, signing and notarization remain unverified here.

## Round 14

**19 + 19 + 19 + 19 + 19 = 95/100**, up from 94/100. **Support threshold met · VERIFICATION INCOMPLETE.** I compared `0f08842..86c73a2`, reran the failed cases against both cores and checked the refreshed debug build with isolated fixtures and offscreen accessibility controls.

| Criterion | Score | Original outcome order and change |
|---|---|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Private setup passed. Live connection pending. |
| Returning users | 19/20 | 4 + 5 + 5 + 5. Withholding conflicting weekly balances earned one point. |
| Recovery and cancellation | 19/20 | 5 + 5 + 4 + 5. Retry worked. Draft cancellation carries forward. |
| Settings and removal | 19/20 | 5 + 5 + 4 + 5. Layout, pause and removal carry forward. |
| Self-service and billing | 19/20 | 5 + 5 + 4 + 5. Reactivation guidance passed. Export limits stand. |

| ID | Verdict | Evidence |
|---|---|---|
| ST-74 | Verified | For readings written by the candidate, CX29 fell from 2/36 failures to zero. All 24 missing, invalid or lost-cache cases withheld conflicting exports, recovered 62% left from the original and accepted 54% from a newer capture through two reopens. |
| ST-79 | Verified | All 16 reset cases passed. Both headline modes switched from 10% to 62% left when the short window expired between checks. |
| ST-80 | Verified | Four interrupted reactivations with older or tied inactive responses falsely indicated inactivity on Round 13. Browser and manual fixtures now offered Retry. Newer inactive responses remained authoritative. |

**Prerelease compatibility limit.** Starting CX29 on `0f08842` and replaying on `86c73a2` still gave 76% left against the previous 38% used in both modes. Older samples recorded only the peak (`UsageMonitorEngine.swift:424–433`). A fresh capture resolves the ambiguity. I did not establish this path on released 1.3.

### V2 extension

All four support checks passed again. Weekly recovery retained 62%. Retry restored 14% through two reopens. Inactive controls retained plan advice. Private setup hid the name, email and path and routed Edit Connection correctly. All twelve hypothetical reviews and prevention steps stand.

Supplied logs show 40/40 hosted checks and two privacy AXPress warnings. Native keyboard, VoiceOver, Login Items, Keychain, live providers, supported systems, signing and notarization remain unverified here. Release remains on hold.

## Round 15

**19 + 19 + 19 + 19 + 19 = 95/100**, unchanged from 95/100. **Support threshold met · Release on hold.** I compared `86c73a2..8cf78de` and checked isolated fixtures against the refreshed debug core and offscreen dashboard. Round 14’s prerelease replay limitation cleared. Live verification remains incomplete.

| Criterion | Score | Original outcome order and evidence |
|---|---|---|
| First connection | 19/20 | 5 + 5 + 5 + 4. Private setup passed. Live setup pending. |
| Returning users | 19/20 | 4 + 5 + 5 + 5. Both menu modes handled resets and conflicts correctly. |
| Recovery and cancellation | 19/20 | 5 + 5 + 4 + 5. Retry and reopen passed. Cancellation carries forward. |
| Settings and removal | 19/20 | 5 + 5 + 4 + 5. Layout, pause and removal carry forward. |
| Self-service and billing | 19/20 | 5 + 5 + 4 + 5. Plan advice matched confirmed status. Export limits stand. |

| ID | Verdict | Evidence |
|---|---|---|
| ST-74 | Verified | CX29’s two prerelease failures now wait for a newer export. All 144 cases across three writer revisions passed, including reset-only ties, interruption after upgrade, exact restoration and newer captures through two reopens. |
| ST-79 | Verified | All 16 reset cases passed. With the export unchanged, both modes moved from 10% to 62% left as the clock crossed the reset. Changing only the reset at the same capture time withheld the balance after interruption. |
| ST-83 | Verified | The earlier build retained Starter during a dispute. Six browser and manual fixtures, including two upgraded conflicts, hid the unconfirmed tier. Pressing Retry restored Power and 14% left through two reopens. |
| ST-80 | Verified | Earlier and tied inactive responses prompted retry. Later and genuinely inactive controls kept plan advice. Completed reactivations showed 26% left. |

### V2 extension

Weekly recovery, interrupted Muse saves, inactive controls and private setup passed. Edit Connection targeted the right row without exposing the name, email or path. All twelve hypothetical reviews and prevention steps stand.

Supplied logs show 230 passes per configuration. The first hosted dashboard run failed 11/40 checks. The later run passed 44/44. Two privacy AXPress warnings remain. Native keyboard, VoiceOver, Login Items, Keychain, live providers, supported systems, signing and notarization remain unverified here.
