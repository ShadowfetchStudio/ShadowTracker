# ShadowTracker · Product review

Charlotte Bennett, Product Officer · Phase 2 · 27 December 2026 · Original `3dea6f5` · v1.3.0 (4)

## Executive summary

**39/100. Block release. VERIFICATION INCOMPLETE.** A developer about to start a long job can compare Work and Personal without opening two dashboards. In both demo renders, the two Codex cards show 36% and 78% left in their respective sessions, each with its own reset. That is the clearest reason to return. The same decision becomes unsafe when the menu silently substitutes Personal for Work or derives capacity from local file counts. Cancel and upgrade paths can also destroy saved state.

## Initial score and fixed retest criteria

Each row awards up to 20 for the stated outcome. Zero means no demonstrated benefit, ten means the ordinary path works with material exceptions, and twenty requires success across the listed retests, including failure and recovery. Unknowns earn no credit.

| Customer outcome | Score | Evidence and limitation |
|---|---:|---|
| Decide which account can take the next job | 13/20 | Simultaneous labelled windows and countdowns support comparison. Reversed fill and ambiguous pace weaken the decision. |
| Reach a first trustworthy reading by choice | 7/20 | Welcome offers Scan, Add and Preview. Automatic enrollment, unsupported choices and unsafe cancellation undermine control. |
| Monitor a chosen account and recover | 8/20 | Filters, ordering, cadence and refresh exist. Pins, retry, pause and trend semantics fail under everyday exceptions. |
| Understand whose allowance, plan and spending are shown | 6/20 | Separate pool and cap titles help. Substitution, invented percentages and unconfirmed plan names undermine trust. |
| Choose this product and keep using it through upgrades | 5/20 | Focused MIT utility with local profile support. Competitive advantage remains unmeasured and failed upgrades can replace profiles. |

## Customer value and alternatives

[CodexBar’s own guide](https://github.com/steipete/CodexBar/blob/main/docs/codex.md#codex-provider) documents named accounts, comparison of up to four weekly Codex allowances under specific settings, and cached account cards. Its [README](https://github.com/steipete/CodexBar#features) also describes reset timers, even-use guides and provider incidents. Documentation comparison only. Multi-account support and pacing alone give little reason to switch. Test whether someone with several local profiles can identify the right account, limiting window and reset faster and with fewer mistakes in ShadowTracker. The 12-profile render shows only three full cards at once.

## Confirmed defects in the original

These are **static walkthroughs and simulated inputs**, except where identified as rendered. File names are unique within the original source and test trees. Each case gives the trigger, result, cause and required correction.

| ID | Reproduction, impact and correction | Original evidence |
|---|---|---|
| PRD-01 P0 | Start with one undecodable profile among several and a discoverable local account. The entire list decodes as empty and discovery can overwrite the original file, losing labels and selections. Preserve unreadable bytes, block writes and offer recovery or migration. | `ProfileStore.swift:33–49`, `UsageMonitorEngine.swift:46–52` |
| PRD-02 P0 | Edit a saved manual token, enter a replacement, Verify, then Cancel. A successful draft write replaces the existing secret under the same key before verification. Cancel only closes the window. Stage credentials and test results separately until explicit save. Preserve the prior connection on failure. | `AddEditAccountSheet.swift:52,217–235,258–263,288–294`, `KeychainHelper.swift:30–46`, `StatusBarController.swift:272–275` |
| PRD-03 P1 | Launch empty or remove the last local account and restart. Discovery saves candidates and startup polls enabled profiles before selection. Scan also merges everything immediately. Require deliberate discovery, show candidates and poll only confirmed choices. Keep an intentionally empty list empty. | `README.md:41`, `ShadowTrackerApp.swift:18–23`, `UsageMonitorEngine.swift:46–52,65–68,109–117,285–291` |
| PRD-04 P1 | With a real pin, enter Preview and pin a demo card. Its ID matches no real row, so the loop clears every real pin and saves. Demo Refresh also dispatches a real probe. Isolate preview actions, persistence and data sources. | `PopoverDashboardView.swift:268–296`, `UsageMonitorEngine.swift:144–159,259–268,300–304` |
| PRD-05 P1 | Remove the selected Work key from a two-entry Antigravity file. Lookup falls back to the first entry and can show Personal under Work. Muse manual-token selection similarly routes to the default CLI. Require exact matches and expose only supported sources. | `AntigravityProbe.swift:48–49,75–90`, `MuseProbe.swift:32–46,140–153`, `AddEditAccountSheet.swift:124–129` |
| PRD-06 P1 | In pinned mode fail Work with Personal at 78% left. Filtering drops Work, then the tightest-account fallback displays 78% without identity. Stale cached values also qualify. Default mode ignores a new pin. Resolve pin first, explain the active mode, identify account and window, and suppress stale or unavailable readings. | `AppSettings.swift:54–58`, `UsageMonitorEngine.swift:308–341`, `StatusBarController.swift:96–113` |
| PRD-07 P1 | Fail Codex remote refresh with three recent session files. Multiplying by eight implies 76% left. The card discloses local activity, but the percentage reaches the headline and history because local counts qualify as usable. Show a count only and exclude it from quota, pace and verification. | `CodexProbe.swift:23–25,252–265`, `UsageSnapshot.swift:85–89`, `UsageMonitorEngine.swift:128–141,220–228,308–332` |
| PRD-08 P1 | Supply Grok billing JSON `{}`. The parser supplies “SuperGrok” and success with no windows. Settings calls it verified. Show unknown plan and unavailable usage, distinguish authentication from quota retrieval, and offer Retry. | `GrokProbe.swift:224–235`, `SettingsView.swift:160–165`, `UsageMonitorEngine.swift:220–228` |
| PRD-09 P1 | Disable the only account and save. Update schedules an unconditional individual fetch, then the dashboard says no accounts were added. Stop polling on pause, discard late results and show a paused state with Resume. | `UsageMonitorEngine.swift:144–148,173–178,300–305`, `PopoverDashboardView.swift:82–84,302–309` |
| PRD-10 P2 | In both demo renders “78% left” has about 22% fill. Text follows the preference while fill and tick always show used. Align all three. Also separate low balance from fast pace. At 90% used and 95% elapsed the absolute threshold still triggers “High usage pace.” | `PaceBarView.swift:18–24,64–82`, `PaceCalculator.swift:22–37`, `PopoverDashboardView.swift:219–229`, `README.md:18` |
| PRD-11 P2 | Choose Antigravity in Add. Browser sign-in stays selected but the next window explicitly lacks it. A transient Claude rate error likewise promotes Sign In while Refresh hides behind expansion. Offer supported setup and inline retry, preserving the draft. | `AddEditAccountSheet.swift:111–145`, `AccountSignInView.swift:26–27,61–83`, `ClaudeProbe.swift:54–61`, `AccountCardView.swift:101–116,131–132,170–172` |
| PRD-12 P2 | Feed 145 changing one-minute samples. The last 144 span 143 minutes yet fill a “48-Hour Trend” by index. The maximum can switch from session to weekly. Use time-based buckets, mark gaps and identify the metric and actual span. | `UsageHistoryStore.swift:75–92`, `SparklineView.swift:67–78`, `UsageSnapshot.swift:137–140`, `AccountCardView.swift:137–145` |

## Major product recommendations

1. Lead with “Compare remaining quota and reset times for the accounts you choose.” Make the first success a fresh, attributable reading. Consolidate the two sign-in buttons, Verify and Add into one guided path with a visible way back.
2. Explain that ShadowTracker monitors existing services. Providers control subscriptions, upgrades and charges. Label Antigravity’s Claude + GPT pool as belonging to Antigravity. Distinguish spend-cap headroom, credits and banked resets. Keep purchases, automatic account switching and billing management outside scope.
3. Publish supported connection methods and update instructions. Show version and build in About. Explain what survives replacement, how to recover and when reconnection is required. The README ends installation guidance at initial setup and About omits the build (`README.md:21–37`, `SettingsView.swift:234–260`, `build-app.sh:51–54`).

## Potential concerns and P4 options

**Needs validation.** Codex maps an unqualified balance to USD and Claude assumes hundredths of USD. Verify units per provider before displaying currency. No live contract was checked (`CodexProbe.swift:201–209`, `ClaudeProbe.swift:239–250`, `AccountCardView.swift:233–244`). Test whether users discover the tappable card header and the partly visible Muse filter.

**P4 options.** If comparison trials show excessive scrolling, try a compact account list. Consider a privacy toggle for screen sharing. Defer additional providers until the core decision is reliable.

## Coverage, required tests and unknowns

I inspected the original README, bundle script, shell, views, models, discovery, five probes, engine, persistence, all four test files and all eight supplied light/dark welcome, add, demo and many-account PNGs. The supplied isolated `baseline.log:73–76` records 13 passing tests. Discovery was isolated for the baseline. Positive parser and mock verification tests do not establish live account isolation. I ran no app, build, provider, Keychain or test session.

Repeat PRD-01–12 with disposable stores, injected credentials, request counters and controlled time. Include denied writes, duplicate scans, delayed completion after removal, clean restart and migration from retained builds. Require zero unintended requests, unchanged originals on cancel or failure, and no wrong-account result. For new and returning users, measure completion, time, switches and errors for preview/connect, selective import, compare/pin, failed-refresh recovery and pause/remove against the same alternative. Verify both percentage modes, keyboard and VoiceOver separately. Live provider journeys, user outcomes, upgrade compatibility, platform performance and signed distribution remain unverified. Reconsider only after corrections, independent retest and all board gates.

## Round one challenge

**UX-08 · A paused label alone would leave PRD-09 open.** The P2 copy finding is valid. The same action also starts a P1 unwanted refresh. At `3dea6f5`, saving with Enabled off calls `updateProfile` (`AddEditAccountSheet.swift:120,234–235,311`, `StatusBarController.swift:258–263`). The dashboard hides the account, yet the individual refresh bypasses the batch’s enabled check and can write history (`UsageMonitorEngine.swift:109,144–160,173–177,300–304`). In a mock retest, pause during a delayed fetch. Require zero new requests, no writes from the late result and a visible Resume action after restart. Source trace only.

## Round 2 · Product verification at `4e7d451`

**72/100, up 33. Block release. VERIFICATION INCOMPLETE.** The dashboard makes comparison and recovery easier. Two new simulations still verified readings that cannot support a decision.

| Same customer outcome | Initial → Round 2 | Material change |
|---|---:|---|
| Decide which account can take the next job | 13 → 16/20 | Both `demo` appearances show 78% longer than 36% and name the limiting window. Search helps, though `many` now fits two complete cards instead of three. |
| Reach a first trustworthy reading by choice | 7 → 16/20 | One browser action, deliberate import and isolated drafts (`add`, `debug.log:11–23,102–108`). Claude now requires a Python helper and manual configuration (`README.md:25–31`). |
| Monitor a chosen account and recover | 8 → 15/20 | Retry and Manage Accounts are visible in `failure` and `paused`. Late responses after pause were discarded across restart (`debug.log:83`). Test Settings Resume for exactly one poll. |
| Understand whose allowance, plan and spending are shown | 6 → 12/20 | `expanded` explains shared Antigravity pools. Invalid inputs still pass. Codex balance units remain unconfirmed (`CodexProbe.swift:172–180`). |
| Choose this product and keep using it through upgrades | 5 → 13/20 | Recovery guidance, privacy and v1.3 settings preservation improve continuity (`README.md:33–40`, `debug.log:70,98`). No measured advantage over CodexBar or full upgrade and rollback trial. |

### Assigned verification

| ID | Result | Evidence and limits |
|---|---|---|
| ST-24 | **Verified** | Codex removed session counting entirely. Legacy local windows are cleared and only current windows enter new history (`CodexProbe.swift:9–20`, `UsageHistoryStore.swift:74–82`, `UsageMonitorEngine.swift:271–282`, `debug.log:112,208`). A synthetic local 24% failed verification. Pre-upgrade trend samples lack provenance. |
| ST-25 | **Partial** | Empty inputs fail and Grok drops the plan fallback (`GrokProbe.swift:190–200`, `debug.log:158–166,183,216`). See PRD-13/14. A balance-only Codex response verified with no current window. Label that distinction. |
| ST-26 | **Partial** | Save normalizes pins and an expired pin yields no fallback (`UsageMonitorEngine.swift:478–519,534–549`, `debug.log:118`, `ax.log:132–134`). Test reorder, restart and failure together, including duplicate names below. |
| ST-27 | **Partial** | Expiry, retry and suppression pass model and hosted checks (`QuotaPresentation.swift:5–14`, `debug.log:56,112,189`, `ax.log:200–208`). Wake and timer paths exist (`StatusBarController.swift:84–90,118–125`). After a retained failure, restart reconstructs “Checked” from the old observation (`UsageMonitorEngine.swift:92,258–269`). Persist attempt time or omit it until rechecked. Test both modes through wake. |
| ST-35 | **Partial** | Timestamp positions, crossover and steady use pass (`debug.log:64–66,126`, `expanded`). My 3,001 changing minute samples retained 144 points spanning 47.35 hours. One missed bucket still disappears below. |
| ST-36 | **Verified** | Load rewrites pruned series and independent expiry includes paused profiles (`UsageHistoryStore.swift:96–110`, `UsageMonitorEngine.swift:135–161`, `DashboardTests.swift:105–127`, `debug.log:62`). The 50-hour sample expired, current survived, then advancing 49 hours emptied persisted history. Latest snapshots are separate (`README.md:37`). Repeat with mixed profiles and two restarts. |

### Newly confirmed defects

- **PRD-13 · P1.** In-memory parser → draft verification accepted Codex and Grok `used_percent=-1` and Antigravity `remainingFraction=1.5` as 100% left. Muse CLI `usedPercent=500` verified as empty capacity. Validate ranges before clamping (`UsageSnapshot.swift:45`, `AntigravityProbe.swift:191`).
- **PRD-14 · P1.** Muse CLI `{"fiveHour":{"usedPercent":49,"resetsAt":100},"contributorMode":false}` verified one window with no current quota. A note alone satisfies the credits branch (`MuseProbe.swift:225–238`, `UsageMonitorEngine.swift:334–344`). Require current usage or supported billing evidence.
- **PRD-15 · P2.** Codex and Claude named Work both produce “Work · 5-Hour Session” in the headline. Names are unique only within provider. Include provider on collision (`AccountSetupDraft.swift:116–118`, `PopoverDashboardView.swift:162–174`, `StatusBarController.swift:115–117`). Row simulation and source trace.
- **PRD-16 · P2.** Samples at minutes 19 and 40 from a bucket boundary returned one segment despite an empty middle bucket. Compare bucket indices instead of a 2,400-second threshold (`UsageSnapshot.swift:166–177`, `SparklineView.swift:12–23`).

### Coverage and confidence

I inspected the baseline diff, register, objections and 22 candidate renders. I reran 19 isolated tests with `swift test --skip-build` and ran in-memory Swift simulations. Antigravity at 6.1 and 5.9 hours gave the same “Running low” with no inferred pace. Supplied gate logs show 86 passes per configuration (`debug:226`, `release:230`, `address:236`, `thread:236`), 40 hosted AX checks (`ax:209`) and ad hoc packaging with simulated signing refusal (`package:26–27,45`). I confirmed unchanged core since `387a063` and recalculated 12-account median refresh at 7.913 → 1.200 ms, with peak RSS up 0.88 MiB. High confidence in simulated findings. Live providers, desktop wake, VoiceOver, customer timing and distribution remain unverified.

## Round 3

**82/100 at `544ba1d`, up 10 from `4e7d451`. Block release. VERIFICATION INCOMPLETE.** The pinned account now survives reordering and restart. An expired spending cap can still pass setup.

| Customer outcome | Round 2 → 3 | Reason |
|---|---:|---|
| Decide which account can take the next job | 16 → 18/20 | `demo` and `used` agree at 14% left and 86% used. `many` still fits only two complete cards. |
| Reach a first trustworthy reading by choice | 16 → 16/20 | Separate drafts and preview guards pass simulated routing (`windows.log:13–47`). PRD-17 limits confidence. |
| Monitor a chosen account and recover | 15 → 18/20 | UX-08 / PRD-09 resolved in simulation. Pause rejects late results, restart makes no calls and Resume makes one (`debug.log:59,134,213`, `controls.log:91–92`, `paused`). |
| Understand whose allowance, plan and spending are shown | 12 → 15/20 | Inactive Muse and shared pools are explicit (`SettingsView.swift:213`, `expanded`). Codex balance units remain unconfirmed. |
| Choose this product and keep using it through upgrades | 13 → 15/20 | Reconnection guidance and restored profiles improve continuity (`README.md:23`, `debug.log:312–314,335`). No measured advantage over CodexBar or full upgrade and rollback trial. |

### Assigned retest

| ID | Result | Evidence at candidate |
|---|---|---|
| ST-24 | Verified | Remote-only Codex and current-window history exclude local estimates (`CodexProbe.swift:9–20`, `UsageMonitorEngine.swift:303–314`, `debug.log:113,163,270`). |
| ST-25 | Partial | Empty JSON and PRD-14’s expired Muse plus note fail (`debug.log:278,325`). Derived credits still bypass expiry in PRD-17. |
| ST-26 | Verified | Unique pin, no substitution on failure, reorder, restart and ordinary duplicate Work labels pass (`debug.log:61,169,323`, `ax.log:132–134`, `controls.log:116–119`). PRD-18 affects naming separately. |
| ST-27 | Verified | Failed and mixed checks retain attempt times across restart (`debug.log:55–57,107`). Both modes use `currentWindow` (`UsageMonitorEngine.swift:596–603`). My clock simulation excluded 2,101 seconds old and 61 seconds ahead. |
| ST-35 | Verified | Minutes 19, 40, 61 formed two segments. 3,001 minute samples retained 144 points spanning 47.35 hours (`debug.log:115–117,177,331`, `expanded`). Spoken gap count still absent (`AccountCardView.swift:176–180`). |
| ST-36 | Verified | Paused expiry persisted and unrelated in-range data survived two reopens in separate tests (`debug.log:113,312–314`, `UsageHistoryStore.swift:109–123`). |
| ST-48 | Verified | All four PRD-13 inputs now rejected in my replay. Bounds, mixed windows and draft tests passed (`debug.log:287–301`). |

### Remaining defects reproduced in memory

- **PRD-17 · P1.** Grok `{"monthly_used_cents":250,"monthly_limit_cents":1000,"billing_cycle_end":100}` yielded “Verified · 1 quota window” with zero current windows. The expired cap also creates $7.50 in apparent credit (`GrokProbe.swift:165–184`, `QuotaPresentation.swift:12–17`). Settings would say Tracking (`SettingsView.swift:206–212`). Bind cap amounts to their reset, distinguish independent credit and count only current windows.
- **PRD-18 · P2.** Setup accepted Codex “Work”, Claude “Work” and Codex “Codex · Work”. First and third both became “Codex · Work” outside privacy mode. Check final titles for collisions before generating pin labels and tooltips (`QuotaPresentation.swift:76–94`, `AccountCardView.swift:79`, `StatusBarController.swift:122–123`).

**Coverage.** I reran 40 focused tests successfully, inspected all 26 renders and verified both performance tables. Warm 12-account refresh improved from 10.629 to 2.080 ms at 24 samples. Reopen cost rose 0.209 ms. Supplied verdict logs show 134 passes per configuration, 40 hosted AX checks, 50 control checks with two false privacy AXPress returns, 40 routing checks and a rejected negative control. Packaging was ad hoc only (`package.log:26–27,45`, `relative.log:12`). High confidence in offline results. Live providers, real windows, wake, VoiceOver, supported systems, signing and notarization remain mandatory gates.

## Round 4

**18 + 17 + 18 + 16 + 16 = 85/100** at `2ced119`, up 3 from `544ba1d`. **Block release. VERIFICATION INCOMPLETE.** All seven original cases passed. A separate Grok date parsing defect can still reverse the account decision.

| Customer outcome | Round 3 → 4 | Reason |
|---|---:|---|
| Decide which account can take the next job | 18 → 18/20 | Clearer trend coverage, but PRD-19 can put an expired cap in the headline. |
| Reach a first trustworthy reading by choice | 16 → 17/20 | Mixed scans retain valid selections through repair (`debug.log:115–117`). Live setup remains untested. |
| Monitor a chosen account and recover | 18 → 18/20 | Retry deadlines survive restart (`debug.log:247`). PRD-20 leaves a silent wait. |
| Understand whose allowance, plan and spending are shown | 15 → 16/20 | Distinct names and explicit monthly cap wording (`AccountCardView.swift:212–217`). Codex currency still needs confirmation. |
| Choose this product and keep using it through upgrades | 15 → 16/20 | Matching legacy history returns after reconnection (`debug.log:331`, `README.md:23`). Full rollback and timed comparison against CodexBar remain untested. |

### Original cases

Logs below are in `Evidence/close`. I used disposable profiles and injected probes.

| ID | Result | Evidence |
|---|---|---|
| ST-24 | Verified | Local-only failed verification, no headline, then live fixture restored 53% left (`EngineTests.swift:116–140`, `debug.log:163`). |
| ST-25 | Verified | Empty JSON, note-only Muse and PRD-17 failed verification. My $7.50 cap headroom disappeared exactly at reset. Adding a current weekly pool verified one window with no cap balance (`debug.log:301,356,360`, `QuotaPresentation.swift:12–32`). |
| ST-26 | Verified | No fallback after failure. Reorder and restart passed (`debug.log:50,169`). PRD-18’s three pin actions match Settings (`disclosure.log:88–101`). My four-name suffix test stayed unique in both orders and privacy modes. |
| ST-27 | Verified | Restart and reset tests passed (`debug.log:44–46,96,364`). At +61 and +600 seconds I got “Check your clock” and no current quota. +60 remains inside tolerance. |
| ST-35 | Verified | Sparse, steady and crossover cases passed. Hosted text and accessibility values now disclose interrupted series (`debug.log:104–106,177,368`, `disclosure.log:44–86`). |
| ST-36 | Verified | Paused and withheld histories expire on disk. In-range siblings survive recovery (`debug.log:102,339–341,347`). |
| ST-48 | Verified | Invalid numbers rejected before conversion. Boundary and mixed readings retained (`debug.log:310–324`). |

### Open findings

- **PRD-19 · P1.** My Grok fixture `{"monthly_used_cents":250,"monthly_limit_cents":1000,"reset_at":100}` failed verification as expected. Adding `"billing_cycle_end":null`, −1 or "bad" produced a verified window, $7.50 available, 75% headline and 25% used in persisted history. The parser chooses a field before decoding it. A failed parse becomes an unrestricted date (`GrokProbe.swift:175`, `QuotaPresentation.swift:43–44`). Parse each field separately, honor the valid fallback and reject wholly malformed supplied dates.
- **PRD-20 · P2.** Simulating accepted Grok billing with a 120-second wait on the optional resets request yielded one probe across initial, manual, forced and reopened checks. Status remained OK with no message. The card still offers Refresh (`debug.log:241`, `GrokProbe.swift:25–30`, `UsageMonitorEngine.swift:322–325`, `AccountCardView.swift:125–138,197–198`). Show the next check time in both privacy modes and disable early retry.

**Coverage.** I reran 57 tests successfully and inspected all ten changed renders. The two qualification failures passed after correcting the mock account reference and synchronizing the pipe fixture (`qualify/initial.log:198–202`, `qualify/descendant-failure.log:66`, `debug.log:57,184`). Supplied suites passed 155 each across four configurations. I recalculated `Performance/close/paired/full`. At 48 accounts, construction slowed 2.041 ms and refresh 0.318 ms. High confidence offline. Real wake, service access, keyboard and VoiceOver, supported systems and signed distribution remain open (`controls.log:116–118`, `assistive.log:1`, `package.log:26–27`).

## Round 5

**19 + 18 + 18 + 17 + 16 = 88/100**, up 3 from `2ced119` to frozen `9332820`. **Block release. VERIFICATION INCOMPLETE.** Both original fixes hold. The seven Round 4 verdicts carry forward in their tested scope.

| Customer outcome | Round 4 → 5 | Reason |
|---|---|---|
| Decide which account can take the next job | 18 → 19/20 | An expired cap can no longer displace a current week. Comparing many accounts still requires scrolling. |
| Reach a first trustworthy reading by choice | 17 → 18/20 | Welcome separates manual setup, discovery and sample data. Repair preserves selections. Removed choices cannot silently enroll replacements (`discovery.log:34–58,81–95`, 15/15). |
| Monitor a chosen account and recover | 18 → 18/20 | The dashboard explains the wait. Settings still misreports activity under PRD-21. |
| Understand whose allowance, plan and spending are shown | 16 → 17/20 | Grok suppresses unsupported dollar balances. Codex credit denomination remains unconfirmed. |
| Choose this product and keep using it through upgrades | 16 → 16/20 | Matching legacy history survives reconnection (`debug.log:358–366`). Full rollback and timed comparison with CodexBar remain untested. |

### Original cases

I used disposable profiles and simulated providers. Logs are in `Evidence/finish`.

| ID | Result | Evidence |
|---|---|---|
| ST-59 | Verified | 30/30 pinned and tightest-quota cases passed. Null, −1 and “bad” aliases could no longer hide an expired reset or produce verification, dollars, headline or history for that cap. A valid week retained 88% left and only 12% used in history. Future and omitted dates retained $7.50 and 75% (`debug.log:244–253`). |
| ST-60 | Verified | Both privacy modes exposed dashboard deadlines for primary 429, optional Grok throttling and rejected edits without readings. Saved-account waits blocked early checks through reopening. Optional throttling preserved 88% left. Hosted retry checks improved from 21/37 to 37/37, including one callback after expiry (`../Retry/before.log:111`, `retry.log:18–120`). |

### PRD-21 · P2 · Open

Reject a paused Grok account edit with a 120-second wait, resume and force refresh. With no prior snapshot, the extracted Settings status returned “Checking…” in both privacy modes while the engine was idle. Settings reads saved snapshots and treats absence as activity (`SettingsView.swift:153,172,206–209`). The expanded card also calls the failed attempt “Reading from” (`AccountCardView.swift:223–225`, `retry.log:18,34`). Share the dashboard deadline with Settings, reserve reading dates for actual usage and retest through expiry.

**Coverage.** I reran 60 focused tests and inspected 12 renders. Supplied suites passed 172 each across four configurations. Recalculated warm refresh slowed at most 0.117 ms at 48 accounts (`Evidence/Performance/finish`). Live providers, keyboard and VoiceOver, wake, supported systems and signed, notarized distribution remain unverified.

## Round 6

**19 + 18 + 19 + 18 + 17 = 91/100**, up 3 from `9332820` to `efd775d`. **Block release. VERIFICATION INCOMPLETE.** Both assigned cases passed. ST-24–27, ST-35–36, ST-48 and ST-59 retain their prior offline verdicts for the original fixtures only.

| Customer outcome | Round 5 → 6 | Reason |
|---|---|---|
| Decide which account can take the next job | 19 → 19/20 | The saved 82% left survived rejected edits. Comparing many accounts still takes scrolling. |
| Reach a first trustworthy reading by choice | 18 → 18/20 | Folder repair guidance matches selective import (`README.md:9`, `discovery.log:91–95`). Live setup remains untested. |
| Monitor a chosen account and recover | 18 → 19/20 | Independent retries restored both accounts without blocking a third. |
| Understand whose allowance, plan and spending are shown | 17 → 18/20 | The draft’s 91% used and identity stayed out of saved readings. Preview preserved distinct editor titles (`windows.log:77–89`). Codex currency remains unconfirmed. |
| Choose this product and keep using it through upgrades | 16 → 17/20 | Email capitalization now preserves matching trends while organization keys remain exact. Rollback guidance warns about renewed sign-in (`debug.log:362–386`, `README.md:23`). Full rollback and timed CodexBar comparison remain open. |

### Independent retest

| ID | Result | Evidence |
|---|---|---|
| ST-60 | Verified | In both privacy modes, I let A’s wait expire, then throttled B. With and without a saved reading, A could refresh, B stayed blocked and C refreshed. Both recovered once due. Forced checks and reopen made no extra requests during saved waits. Optional Grok throttling retained 77% left. A 503 recheck gave neutral advice (`debug.log:264–282`, `README.md:37`). |
| ST-66 | Verified | Rejected edit → Resume → forced refresh stayed idle. Settings status and help matched the dashboard deadline. At expiry empty rows offered “Retry now” without a reading date. Saved rows resumed “Tracking” with their original observation time on the card (`controls.log:135–146`, `retry.log:37–65,86–122`). PRD-21 closed. |

I ran 50 focused tests and inspected 17 renders. Offscreen simulations passed 188 crossed-wait and 44 forced-refresh assertions after correcting my harness to read the row’s accessibility value and accept normal source help after recovery. Logs cited above are in `Evidence/r6`. Two privacy AXPress warnings remain (`controls.log:119–122`). Require live provider journeys, keyboard and VoiceOver, wake, supported systems and signed, notarized distribution before release.

## Round 7

**18 + 19 + 19 + 17 + 17 = 90/100**, down 1 from `efd775d` to `4c8e2c8`. **Block release. VERIFICATION INCOMPLETE.** All three assigned fixes passed. A separate saved-account failure reproduced on both revisions.

| Customer outcome | Round 6 → 7 | Reason |
|---|---|---|
| Decide which account can take the next job | 19 → 18/20 | PRD-22 overstated remaining capacity by 80 percentage points in both headline modes. |
| Reach a first trustworthy reading by choice | 18 → 19/20 | New Claude users see the prerequisite before copying. Live setup remains untested. |
| Monitor a chosen account and recover | 19 → 19/20 | The retry destination is clear. Reopening after a conflict can still mislead. |
| Understand whose allowance, plan and spending are shown | 18 → 17/20 | Stale balances now show age, but PRD-22 mixes two accounts’ trends. |
| Choose this product and keep using it through upgrades | 17 → 17/20 | Complete restore passed. Installed rollback and timed CodexBar comparison remain open. |

### Independent offscreen simulations

| ID | Result | Evidence |
|---|---|---|
| ST-70 | Verified | In both privacy modes $7.50 and the deadline remained visible. At 2,099 and 2,100 seconds no warning appeared. At 2,101 and 3,600 the age persisted through expiry. Empty controls showed neither balance nor age (`Evidence/r7/retry.log:122–221`). |
| ST-72 | Verified | With and without prior usage, the Settings row and accessible help switched from deadline to “Retry in dashboard”. Controls fit, early calls stayed blocked and dashboard retry worked in both modes (`controls.log:135–146`). |
| ST-73 | Verified | Add and Edit, default and custom folders, exposed “Requires Python 3” before Copy Command. An inert resource and simulated clipboard verified deliberate copying, path quoting and previous-command advice. Missing resource directed users to the bundle. Profiles stayed unchanged (`AddEditAccountSheet.swift:234–251,264–265`, `README.md:31–33`). |

### PRD-22 · P1 · Rejected edit overwrites a newer account’s readings

Open two engines on Work (11% used). Change its Claude folder and label to Personal (91% used) in one. Attempt a third folder in the stale engine. The rejection preserved Personal’s profile but rewrote cache and history from Work. Reopening showed Personal at **89% left instead of 9%**. Refresh corrected the headline, yet [11, 91] persisted after restart. Restoring only the earlier account list reproduced the mix. No competing edit and matched three-file restores passed.

`UsageMonitorEngine.swift:736–749,884–889` writes readings before conflict detection and rolls back from stale memory. Check ownership before writing, commit related files together and withhold unmatched local readings on restore (`README.md:39`). Require unchanged files after rejection.

ST-60/66 passed 232 repeat assertions. ST-24–27, 35–36, 48 and 59 carry only for their original offline cases. Live providers, keyboard, VoiceOver, wake, supported systems and signed, notarized distribution remain unverified.

## Round 8

**18 + 19 + 18 + 18 + 16 = 89/100**, down 1 from `4c8e2c8` to `306b2da`. **Block release. VERIFICATION INCOMPLETE.** The original rejected edit now preserves all three files. Two separate paths still lose saved history.

| Customer outcome | Round 7 → 8 | Reason |
|---|---|---|
| Decide which account can take the next job | 18 → 18/20 | The balance fits beside its warning. Older data can still overstate capacity by 80 points. |
| Reach a first trustworthy reading by choice | 19 → 19/20 | All 40 simulated Claude Add/Edit assertions passed. Both folder choices explain existing exports when the helper is missing. A mock clipboard confirmed deliberate, correctly quoted copying when present. |
| Monitor a chosen account and recover | 19 → 18/20 | A later poll from a stale session can erase newer samples. |
| Understand whose allowance, plan and spending are shown | 17 → 18/20 | Newly saved Claude readings stay with the correct folder across a list-only restore. |
| Choose this product and keep using it through upgrades | 17 → 16/20 | The older writer still admits mixed history. An intact current series can also lose a point during recovery. |

### Independent retest

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Verified | PRD-22 reconnect itself passed pinned and tightest modes. The stale third-folder save was rejected. Profiles, cache and history remained byte-identical. Personal retained 9% left and [73, 91] used through two reopens. Supplied sibling and rollback tests passed (`Evidence/r8/debug.log:232–250`). |
| ST-46 | Open | With current files, restoring only Personal’s list showed no quota until refresh, then 9% left and only [91]. With an actual Round 7 Work cache and series lacking fingerprints, switching the same ID to Personal still showed 89% left and retained [11, 91] after refresh and two restarts in both modes. Matched restores passed. Withhold unbound Claude readings until verified (`UsageMonitorEngine.swift:228–239,285–295`). |
| ST-75 | Verified | 160 offscreen assertions passed. The 161-point stale balance, age and deadline fit 170 points at zero scroll. Light, dark, both privacy modes, empty and ordinary quota controls, expansion, filtering and eight-account scrolling passed (`PopoverDashboardView.swift:149–169`). |

### Additional recovery findings

- **PRD-23 · P0.** Refresh the old Work engine before quitting, with or without a rejected edit. Its newer export overwrote Personal’s [73, 91] with [11, 27]. Only [91] returned after Personal refreshed and restarted twice. Revalidate the saved connection before committing any poll (`UsageMonitorEngine.swift:447–451,589–613`).
- **PRD-24 · P0.** With one engine and a matching source fingerprint, an absent or empty cache reduced Personal’s [73, 91] to [91] on disk after refresh in both modes. Intact caches retained both points. Preserve matching history through verification (`UsageMonitorEngine.swift:228–247,594–605`).

Unaffected Round 7 offline verdicts carry only for their original fixtures. Live provider, keyboard, VoiceOver, wake, supported systems, installed rollback and signed distribution remain unverified.

## Round 9

**19 + 19 + 19 + 18 + 17 = 92/100**, up 3 from `306b2da` to `7e5526a`. **Block release. VERIFICATION INCOMPLETE.** Both Round 8 history-loss cases passed. Restoring one older file can still mix accounts.

| Customer outcome | Round 8 → 9 | Reason |
|---|---|---|
| Decide which account can take the next job | 18 → 19/20 | Unverified old balances stay hidden. |
| Reach a first trustworthy reading by choice | 19 → 19/20 | Empty engine startup, refresh, six-row Preview, exit and restart triggered no probes or account, cache or history writes. Supplied bundle check agrees (`Evidence/r9/first-use.log:4`). |
| Monitor a chosen account and recover | 18 → 19/20 | Both verified points survived a failed check and recovery. |
| Understand whose allowance, plan and spending are shown | 18 → 18/20 | A correct headline can accompany another account’s trend. Billing currency remains unconfirmed. |
| Choose this product and keep using it through upgrades | 16 → 17/20 | Standard upgrades passed. Partial restores remain unreliable. |

### Independent offline retest

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Verified | PRD-23 passed eight pinned and tightest cases. After Work changed to Personal, stale refresh, expiry and stop with a rejected third folder or no edit preserved all three files byte for byte. Two restarts retained 9% left and [73, 91] used. Supplied held-poll test passed (`Evidence/r9/debug.log:256`). |
| ST-76 | Verified | PRD-24 passed with missing, empty and intact caches in both modes. Missing readings showed no quota. All six offline retries preserved the matching [73, 91] through successful refresh and two reopens. |
| ST-46 | Partial | Four actual Round 7 writer cases hid untagged readings until refresh, then showed only Work at 89% left or Personal at 9%. Six current controls passed, including list-only and matched restores. History-only restore failed in both modes. |

**PRD-25 · P1.** With Personal verified at 9% left, restore only Round 7 Work’s `history_48h.json` under the same account ID. Personal showed Work’s [11], then [11, 91] after refresh and two restarts. `UsageMonitorEngine.swift:237–252` accepts an untagged series when the current snapshot matches. Require independent source evidence for local history. Retest for Personal alone at [91], preserving ST-76.

Unaffected Round 8 offline results carry within their original scope. Timed comparison, live providers, keyboard, VoiceOver, wake, installed rollback, supported systems, signing and notarization remain unverified.

## Round 10

**18 + 19 + 19 + 19 + 18 = 93/100**, up 1 from `7e5526a` to `0579243`. **Block release. VERIFICATION INCOMPLETE.** Restores now separate accounts. Equal-time exports can still give contradictory answers.

| Customer outcome | Round 9 → 10 | Reason |
|---|---|---|
| Decide which account can take the next job | 19 → 18/20 | The headline can disagree with the latest trend by 80 points. |
| Reach a first trustworthy reading by choice | 19 → 19/20 | Empty startup, Preview, exit and restart triggered no probes or account or usage writes. |
| Monitor a chosen account and recover | 19 → 19/20 | Delayed repairs preserved both points. |
| Understand whose allowance, plan and spending are shown | 18 → 19/20 | First successful local check bound the observed owner. Billing currency remains unconfirmed. |
| Choose this product and keep using it through upgrades | 17 → 18/20 | Three writer generations passed history-only recovery. |

### Independent offline retest

| ID | Result | Evidence |
|---|---|---|
| ST-46 | Verified | PRD-25 passed with Round 7, 9 and 10 Work histories in both modes. Personal retained 9% left, then only [91] after refresh and two restarts. Paired restores passed. Ten missing-cache cases separated changed providers and owners, rejected unexpected sign-ins and preserved case-only matches. |
| ST-76 | Verified | Eight damaged-cache cases retained [73, 91] through successful polling, delayed removal or empty replacement before or after stop, and two reopens. Intact, absent and offline controls passed. |
| ST-74 | Partial | Eight stale-session cases preserved all three files. All 18 subsecond batch, stop and expiry cases passed. Older and newer sibling exports passed. Ties failed after sibling reconnect and ordinary refresh. |

**PRD-26 · P1.** Poll one Claude export at 91% used, then 11% with identical `captured_at`. Both modes persisted 89% left alongside 91% used through two restarts. The helper records whole seconds (`claude-statusline.py:74`). Snapshot replacement accepts ties while history requires a later capture (`UsageMonitorEngine.swift:522–524,593–594`). Keep the committed pair on conflicting ties as the batch merge does. Retest equal and adjacent seconds.

Unaffected Round 9 offline coverage carries unchanged. Timed comparison, live providers, keyboard, VoiceOver, wake, installed rollback, supported systems, signing and notarization remain unverified.

## Round 11

**18 + 19 + 18 + 19 + 18 = 92/100**, down 1 from `0579243` to `1f4a040`. **Block release. VERIFICATION INCOMPLETE.** The original tie now passes. During recovery an older export can erase newer usage.

| Customer outcome | Round 10 → 11 | Reason |
|---|---|---|
| Decide which account can take the next job | 18 → 18/20 | Ordinary ties agree. A missing snapshot can still overstate capacity by 80 points. |
| Reach a first trustworthy reading by choice | 19 → 19/20 | Empty start, six-row Preview, exit and restart again left accounts and usage untouched. Supplied bundle check agrees (`Evidence/r11/first-use.log:4`). |
| Monitor a chosen account and recover | 19 → 18/20 | A replay removed a verified interval from disk. |
| Understand whose allowance, plan and spending are shown | 19 → 19/20 | Cockpit key reuse was rejected. Billing currency remains unconfirmed. |
| Choose this product and keep using it through upgrades | 18 → 18/20 | Four writer generations passed history-only restore. |

### Independent offline retest

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Partial | PRD-26 passed all six tied and adjacent-second file checks and 30 timing controls in both modes. Removing the snapshot or inserting an unavailable reading reopened the discrepancy. |
| ST-46 | Verified | Round 7, 9, 10 and 11 Work histories stayed hidden under Personal. Matched restores passed. Twelve Codex, Muse and Cockpit simulations rejected Personal across two cache losses and recovered Work. Separate-folder advice matches this behavior (`README.md:23`). |
| ST-76 | Partial | Twelve repairs with newer captures retained [73, 91], then [73, 94]. Earlier captures could replace newer points. |

- **PRD-27 · P1.** After 91% used, remove the snapshot or simulate an invalid export. Poll 11% at the same second or one earlier. Both modes persisted 89% left beside 91% used through two restarts. Compare against verified history when the current snapshot is unavailable. Withhold conflicting balances (`UsageMonitorEngine.swift:542–546,610–615`).
- **PRD-28 · P0.** Save [73, 80] across a 20-minute boundary, damage the snapshot and replay the original 73. All 12 repair variants retained only [73] after reopening. The merge discards every interval from the incoming bucket onward. Preserve later verified buckets and compare capture times within overlaps (`UsageMonitorEngine.swift:347–364`).

Unaffected Round 10 offline checks carry within their original scope. Timed comparison, live providers, keyboard, VoiceOver, wake, installed rollback, supported systems, signing and notarization remain unverified.

## Round 12

**19 + 19 + 19 + 19 + 19 = 95/100**, up 3 from 92 at `1f4a040` to `c5bc2be`. Product threshold met. **Block release. VERIFICATION INCOMPLETE.** Both Round 11 failures passed independent offline retesting.

| Customer outcome | Round 11 → 12 | Reason |
|---|---|---|
| Decide which account can take the next job | 18 → 19/20 | Conflicting exports now show a wait message and withhold the balance. |
| Reach a first trustworthy reading by choice | 19 → 19/20 | Empty start, Preview, exit and restart triggered no probes or account or usage writes. Supplied bundle check agrees (`Evidence/r12/first-use.log:4`). |
| Monitor a chosen account and recover | 18 → 19/20 | Replays preserved later readings through repeated outages. |
| Understand whose allowance, plan and spending are shown | 19 → 19/20 | Work history stayed separate. Billing currency remains unconfirmed. |
| Choose this product and keep using it through upgrades | 18 → 19/20 | A real Round 10 writer confirmed continuity when the cached email matched. |

### Independent offline retest

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Verified | PRD-27 passed in pinned and tightest modes. After a missing snapshot or invalid export, all eight tied or older conflicts preserved [73, 91] without a quota. A fresh 95% reading restored 5% left through two reopens. All 30 timing controls passed. |
| ST-76 | Verified | PRD-28 retained [73, 80] on disk and through two reopens in 36 replay cases and 12 repairs of both files. All 24 repeated-outage cases kept the middle reading, then advanced to [12, 53, 95]. |
| ST-46 | Verified | In 24 simulated Cockpit upgrades from `0579243`, cached Work email rejected Personal. With only the Org key or no cache, the first confirmed email started a separate trend. Two reopens agreed. History-only restores passed with Round 7 and 9–12 writers. |

Unaffected Round 11 offline evidence carries within its original scope. Timed comparison, live providers, keyboard, VoiceOver, wake, installed rollback, supported systems, signing and notarization remain unverified.

## Round 13

**95/100 → 95/100** from `c5bc2be` to `0f08842`. Product threshold met. **Block release. VERIFICATION INCOMPLETE.** The weekly balance now survives a reset. The V2 checks inform the same five scores.

| Customer outcome | Round 12 → 13 | Reason |
|---|---|---|
| Decide which account can take the next job | 19 → 19/20 | Weekly capacity survives the five-hour reset. |
| Reach a first trustworthy reading by choice | 19 → 19/20 | Failed setup saved nothing. Import required selection. |
| Monitor a chosen account and recover | 19 → 19/20 | All 24 repeated-outage and 48 replay and repair cases passed. |
| Understand whose allowance, plan and spending are shown | 19 → 19/20 | Muse separates retry from plan status. Currency remains unconfirmed. |
| Choose this product and keep using it through upgrades | 19 → 19/20 | Returning users regained weekly quota. Timed comparison remains pending. |

### Independent offline retest

| ID | Result | Evidence |
|---|---|---|
| ST-79 | Verified | REL-32 reproduced on Round 12. With 80% session use expired and 32% weekly use current, both menu modes retained 68% left on first read, unchanged refresh, two restarts and recovery from invalid input. All 40 offscreen dashboard checks passed, including historical session and Retry. |
| ST-74 | Verified | Older and tied conflicts withheld quota through two reopens. Newer exports restored it. All 30 timing controls passed. |
| ST-80 | Verified | CX28 passed across two reopens for simulated Muse browser and CLI accounts. |
| ST-81 | Verified | Public and private Claude cards identified the helper and folder. Both Edit Connection actions reached the expected callback without exposing a path. |

### V2 extension

1. **Setup passed.** Missing Claude export left no profile. Retrying the same draft saved one verified reading.
2. **Discovery passed.** A reused fixture invalidated the first extended run. A clean run passed 17/17. Only selected Blue polled after restart. Gold remained available.
3. **Muse passed.** Interrupted writes offered Retry in both privacy modes. Refresh restored 58% left. Only explicit inactivity triggered subscription advice.
4. **Account choice passed.** Waiting Work showed no pinned balance. Tightest showed Personal’s 68% left or 32% used. Fresh Work at 5% left won both modes.

Unaffected Round 12 evidence retains its scope. Supplied CLI shutdown retry passed (`Evidence/r13/debug.log:57`). Live providers, physical keyboard, VoiceOver, wake, installed rollback, supported systems, signing and notarization remain unverified.

## Round 14

**95/100 → 94/100** from `0f08842` to `86c73a2`. **Block release. VERIFICATION INCOMPLETE.** New histories passed. An upgraded account can overstate weekly capacity by 14 points.

| Customer outcome | Round 13 → 14 | Evidence |
|---|---|---|
| Decide which account can take the next job | 19 → 19/20 | Current records distinguish overlapping limits. |
| Reach a first trustworthy reading by choice | 19 → 19/20 | Failed setup saved nothing. Retrying the draft succeeded. |
| Monitor a chosen account and recover | 19 → 19/20 | A valid weekly balance survived interruption and two reopens. |
| Understand whose allowance, plan and spending are shown | 19 → 19/20 | Reactivation cleared stale inactivity advice. Billing currency remains unverified. |
| Choose this product and keep using it through upgrades | 19 → 18/20 | Rechecking a Round 13 export left its trend without individual window values. |

### Independent offline retest

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Partial | CX29 passed 24/24 current cases. With the Round 13 writer, all 12 older exports were withheld but all 12 conflicting ties were accepted. |
| ST-79 | Verified | Both modes kept 68% weekly capacity after session expiry, unchanged refresh, invalid input recovery and two restarts. |
| ST-80 | Verified | Twelve simulated Muse browser, token and CLI cases passed. Older or tied inactivity offered Retry. Fresh paid usage restored 58% left. Newer inactivity remained explicit through two reopens. |

**PRD-29 · P1.** Save both limits at 38% used in Round 13. Upgrade, refresh unchanged, then interrupt the export or lose the snapshot. With the session expired, changing weekly usage to 24% at the same timestamp showed 76% left through two reopens. Backfill individual limits from the matching snapshot before interruption and withhold conflicting ties (`UsageMonitorEngine.swift:424–435,722–736`).

### V2 extension

Setup, discovery, subscription messaging and account choice were rechecked. All 20 discovery checks passed, including one initial reading for the selected owner. Offscreen public and private cards offered Retry. A waiting pin stayed blank while tightest showed the other account’s 68%.

Unaffected Round 13 coverage retains its limits. Live providers, physical keyboard, VoiceOver, wake, installed rollback, supported systems, signing and notarization remain unverified.

## Round 15

**94/100 → 95/100** from `86c73a2` to `8cf78de`. Product threshold met. **Block release. VERIFICATION INCOMPLETE.** The upgrade no longer overstates weekly capacity in PRD-29.

| Customer outcome | Round 14 → 15 | Evidence |
|---|---|---|
| Decide which account can take the next job | 19 → 19/20 | The pin followed Work across a real reset. Tightest identified Personal. |
| Reach a first trustworthy reading by choice | 19 → 19/20 | Missing export saved nothing. The same draft succeeded after setup. |
| Monitor a chosen account and recover | 19 → 19/20 | Exact readings returned after interruption. Changed reset times triggered a wait. |
| Understand whose allowance, plan and spending are shown | 19 → 19/20 | Disputed Muse tiers disappeared. Billing currency remains unverified. |
| Choose this product and keep using it through upgrades | 18 → 19/20 | All 12 previously failing upgrade ties passed. |

### Independent offline retest

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Verified | Round 14 reproduced PRD-29. All 72 cases using Round 13–15 writers now withheld conflicting readings, restored 62% for an exact match and showed 54% for a newer export through two reopens. All 24 unpaired upgrades waited for newer data. |
| ST-79 | Verified | Unchanged data crossed the actual session reset from 16% session to 68% weekly remaining. All 24 reset checks passed, including fractional changes and two reopens. |
| ST-83 | Verified | Nine Round 14 conflict caches retained Starter. Offscreen cards and saved readings dropped it on upgrade. Three confirmed inactive controls kept it. |
| ST-80 | Verified | Simulated browser, token and CLI accounts offered Retry on conflict. Fresh Power usage restored 58% left. Newer inactivity survived two reopens. |

### V2 extension

Setup, discovery (20/20), public and private Muse messaging and account choice passed. Keep explicit multi-account comparison. Work stayed pinned at 68% while Personal had 45% left. Compare decision time and errors against CodexBar before claiming an advantage.

Earlier evidence retains its scope. Live providers, physical keyboard, VoiceOver, wake, installed rollback, supported systems, signing and notarization remain unverified.
