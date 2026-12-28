# 09 · Accessibility review

Amelia Foster · Accessibility director · Phase 2 · Original `3dea6f5` · 27 December 2026

## Executive summary

**40/100 · Block release · VERIFICATION INCOMPLETE.** The first-use choices and native account form give users a clear starting point. The dashboard then hides important actions behind a tap gesture, displays faint warnings and gives conflicting indications of quota remaining. An accidental removal can also discard the wrong account’s history without a recovery step. Keyboard and VoiceOver completion remain unverified.

## Initial score and repeatable criteria

Each row has four checks in order, worth five points each. Zero means no supporting evidence or a missing path, three means a usable but incomplete implementation, five requires demonstrated completion. Retain these checks and the same fixtures for retest.

| Criterion | Evidence and points per check | /20 |
|---|---|---:|
| Keyboard and focus | Native form and cancel/default actions 4, dashboard shortcuts 3, account disclosure 0, key-window handling and focus return 2 | 9 |
| VoiceOver and structure | Labeled fields and tabs 4, status item meaning 1, account grouping and action context 2, filter selection and disclosure state 0 | 7 |
| Quota interpretation without color | Explicit left/used text 4, matching bar and target 1, pace and freshness 1, trend equivalent 0 | 6 |
| Legibility and motor access | Default layout 4, small-text contrast 1, target size and spacing 3, resilience to larger text and long labels 2 | 10 |
| Cognitive access and feedback | First-use guidance 4, error recovery 2, progress and safe cancellation 2, reduced-motion evidence 0 | 8 |

## Evidence and coverage

I byte-compared all 34 exported source and test files against the commit. I reviewed the AppKit shell, all seven SwiftUI views, provider theme, relevant engine, model and probe paths, test inventory and pace and verification assertions. The supplied `baseline.log` records 13 passing core tests. None exercises the UI. I did not run XCTest or launch the app.

I inspected all eight `Evidence/baseline` PNGs in light and dark appearances. These are **simulations** from `Review.swift:23–63` with isolated discovery and hosted views. Welcome (372×306) has three named choices. Add (500×520) shows grouped fields and a complete footer. Demo (372×603) partly shows the final filter. Many (372×576) shows three full cards and part of a fourth among 12. Off-screen reachability requires interaction.

## Confirmed defects

Reproductions below are source traces or render observations. They make no claim about actual speech or key events. Line references use original Swift filenames under `Sources`.

### P1 · Major issues

- **AX-01 · Account disclosure.** Start on any collapsed card. The only expansion trigger is an `HStack.onTapGesture`, with no disclosure indicator, focusable control or expanded value. Trend, credits and per-account actions appear only after expansion. Use a named native disclosure with keyboard activation, exposed state and a stable return point when collapsed. Keep the child actions independently reachable. `AccountCardView.swift:32–85,131–182`, `PopoverDashboardView.swift:268–296`.
- **AX-02 · Conflicting quota cues.** In both Many renders, “33% left” accompanies a two-thirds fill and “88% left” a short fill. Only the text switches modes. A 1.5-point marker explains used pace through hover help. Make the fill and marker use the selected unit together, and give each window a single readable and spoken summary including reset and target. `PaceBarView.swift:18–29,48–86`, `AppSettings.swift:54–57`.
- **AX-03 · Warning contrast.** I measured the strongest glyph pixels against adjacent backgrounds after converting sampled colors from the embedded ICC profile to sRGB. In `many-light.png`, first “33% left” and reset are about **2.04:1** (#FE8D28 on #F0F0F0). The provider heading measures **1.86:1** light and **2.65:1** dark. Demo “14% left” measures **3.14:1** light and **4.01:1** dark. These are render estimates. System orange/red and tertiary styles carry essential 10–11.5 pt text. Use stronger adaptive text and reserve accents for redundant cues. Retest against a 4.5:1 small-text target. `PaceBarView.swift:48–61,90–95`, `PopoverDashboardView.swift:137–140,245–254`.
- **AX-04 · Unsafe removal.** In Settings with two similar profiles, activating either trash symbol directly invokes deletion. Generic help omits the account. This removes history and requests credential deletion for some sources, without confirmation or undo. Name the account in the action and confirm the exact scope with a safe default, cancel and predictable focus return. `SettingsView.swift:184–191`, `UsageMonitorEngine.swift:242–257`.

### P2 · Moderate issues

- **AX-05 · Missing nonvisual data.** Inspect the orange Work warning, an OK snapshot older than 35 minutes, then the expanded demo trend. Color carries the warning and stale dot. The critical banner covers only critical accounts. Populated trends draw paths with no data equivalent. Add visible pace and stale text, accessible age and a trend summary such as “18% to 64% used over 40 hours” for Work. `AccountCardView.swift:78–80,137–167,210–222`, `UsageSnapshot.swift:142–144`, `SparklineView.swift:14–56`, `UsageMonitorEngine.swift:454–468`.
- **AX-06 · Ambiguous controls.** Switch to icon-only, choose a provider, then inspect a pinned Settings row. The custom gauge loses its title and has only generic help. The filter changes styling without a selected trait. The unpin action still says “Pin to Menu Bar” in help. Supply a stable app label and meaningful quota value, native selection semantics, provider headings and account-specific action names reflecting state. `StatusBarController.swift:96–113`, `PopoverDashboardView.swift:191–215,245–256`, `SettingsView.swift:171–177`.
- **AX-07 · Wrong recovery action.** Simulate Claude rate limiting. The message asks the user to refresh, but the card offers Sign In for every unusable state. Expose Retry beside transient failures and reserve Sign In for authentication failures. Announce the result once. `ClaudeProbe.swift:54–60`, `AccountCardView.swift:101–119,170–179`.
- **AX-08 · Misleading empty and scan states.** Disable the last profile. The dashboard says none were added because it checks the filtered list. Scan an empty fixture and zero additions become “already tracked” for 3.5 seconds. Distinguish paused, filtered, empty and unchanged results. Offer Manage Accounts or Clear Filter and retain discoverable feedback. `UsageMonitorEngine.swift:285–292,300–305`, `PopoverDashboardView.swift:82–85,302–333,383–392`.

## Potential concerns and P4 options

- **Pending live checks.** The 24 pt header targets have explicit hit shapes. Mini Sign In and plain footer controls need hit testing. Fixed windows and two-line verification text risk clipping. Filter and card animations have no explicit Reduce Motion branch. System behavior, focus order, window return after browser sign-in and automatic announcements are unknown. `PopoverDashboardView.swift:143–162,170–184,277–284,341–380`, `AddEditAccountSheet.swift:190–198,244`, `AccountSignInView.swift:104–179`, `StatusBarController.swift:39–42,253–308`.
- **P4.** Consider a visible overflow cue for filters and an optional keyboard shortcut for the next account after basic traversal works.

## Required tests before reconsideration

1. On macOS 14 and the current supported OS, complete preview and exit, mock account selection, comparison and pinning, failed refresh and retry, then pause and removal with keyboard alone. Check both traversal directions, visible focus, Space, Return, Escape, shortcuts, reorder, scrolling through all 12 accounts and focus after refresh or dismissal.
2. Repeat separately with VoiceOver and inspect the accessibility tree. Verify menu bar modes, headings, unique controls, selected and expanded states, quota units, trend, errors, cancellation and focus restoration. Include simulated device authorization and denial. Confirm no secret is announced and background polling does not interrupt reading.
3. Add automated UI assertions for AX-01–08. Repeat compact renders with long labels, larger text, grayscale, increased contrast and reduced transparency. Check Reduce Motion, Switch Control and Voice Control on a live desktop. Record outcomes before awarding further credit.

## Round one challenge

**UX-01 · The proposed unit fix leaves zero and unavailable indistinguishable.** At `3dea6f5`, no usable snapshot returns zero with no label (`UsageMonitorEngine.swift:308–317`). Icon-only hides the title, and the gauge draws at least 4% even for zero (`StatusBarController.swift:96–112,138–152`). Converting the fallback to remaining could imply a full allowance. Keep unavailable distinct through rendering and accessibility. Test no data, genuine 0% and 100% in both units and icon-only mode. Require a distinct unavailable symbol, no active arc at displayed zero and matching VoiceOver descriptions. Source trace only, live checks pending.

## Round 2 · Candidate `4e7d451`

**72/100 (+32) · Block release · VERIFICATION INCOMPLETE.** The dashboard now exposes actionable controls and coherent quota values. Both assigned P1s remain partial under the register’s interaction requirements. A new window-routing error can put the wrong account in front of the user.

### Score change

Four marks per row follow the original order and five-point anchors.

| Criterion | Marks | Initial → now | Basis |
|---|---|---|---|
| Keyboard and focus | 4/4/4/2 | 9 → 14 | Direct window shortcuts and disclosure presses passed. Focus after collapse and window changes remains uncertain. |
| VoiceOver and structure | 4/3/3/4 | 7 → 14 | Named gauge, picker and disclosure values. Repeated Edit and Sign In buttons still lack account names in the dashboard tree (`ax.log:101–115`). |
| Quota interpretation without color | 5/4/4/4 | 6 → 17 | Both units exposed. Expired readings, resets, targets and trend endpoints have text (`ax.log:103–108,187,200–203`). Severity gap below. |
| Legibility and motor access | 4/4/3/2 | 10 → 13 | Using the original ICC method on both Many renders, first 33% label measures about 7.15:1 light and 13.67:1 dark, reset 4.76:1 and 10.78:1. The dark weekly tick against green measures only 1.89:1. Header buttons lost explicit 24 pt frames. Actual hit areas remain unmeasured. |
| Cognitive access and feedback | 4/4/3/3 | 8 → 14 | Failure renders show Retry versus Edit Connection. Paused and filter recovery passed (`ax.log:45–55,155–159`). Named removal defaults to Cancel (`SettingsView.swift:49–61`). Motion guards cover expansion, scroll and popover (`PopoverDashboardView.swift:113,133`, `StatusBarController.swift:214`). |

### Independent verification

- **ST-28 · Partial.** In both `many` renders the first 331 px track has about 109 px filled (33%) and a tick 132 px from the left (40%). Weekly measures 291 px (88%) and 142 px (43%). `QuotaPresentation.swift:27–35` and `PaceBarView.swift:38–48,69–75` share the selected unit. `DashboardTests.swift:22–38` exercises both modes and endpoints (`debug.log:58`, `release.log:62`). The AX tree includes target and reset in Remaining and checks 38% used (`ax.log:71–76,187`). My zero objection is addressed in code by a dash for missing and no fill at zero (`StatusBarController.swift:97–131,157–180`). Missing evidence includes Used renders, the full 0/33/100 matrix, actual icon-only gauge and spoken values in both appearances.
- **ST-29 · Partial.** The chevron button exposes state and Pin is separate (`AccountCardView.swift:55–95`, both `many` renders). Offscreen AXPress expanded Alpine, invoked its Edit callback, collapsed and toggled Pin (`ax.log:87,101–113,127–134`). The harness records callbacks and directly invokes actions (`DashboardAX.swift:74–81,101–114`). It never tabs through the actions or checks focus return. The expanded PNG uses preview, which omits live actions (`Review.swift:86–92`).

### Newly confirmed defects · Source traces

- **AX-09 · P1 regression.** In Settings edit A, leave that window open, return to Settings and choose Edit B. The new nonmodal route simply raises A without checking the requested identity or explaining the conflict (`SettingsView.swift:173`, `StatusBarController.swift:266–279,285–289,317–331`). The baseline used a sheet. Preserve A’s draft, identify it and offer an explicit switch to B. Test with two similar names, checking the focused account and save destination. No wrong-account write was executed.
- **AX-10 · P2.** At 60% elapsed, 72% and 72.1% used yield warning and critical icons respectively, yet both accessible values say “72% used, Above pace” with identical target and reset. The combined element ignores the distinguishing symbol (`PaceCalculator.swift:29–37`, `QuotaPresentation.swift:36–48`, `PaceBarView.swift:54–75`). Include severity in text and the accessible value. Test both sides of the threshold.

### Coverage and confidence

I checked the original-to-candidate diff, all 22 candidate PNGs and all seven logged AX input hashes. Supplied logs record 40/40 offscreen assertions (`ax.log:209`) and 86 passing tests per configuration (`debug.log:226`, `release.log:230`, `address.log:236`, `thread.log:236`). The ad hoc build and simulated signing denial (`package.log:24–27,45`) and unchanged-core benchmarks (`Performance/README.md:5–16`) provide no desktop interaction evidence. I did not launch the app or rerun those suites.

Confidence is high for sampled pixels and hosted semantics, limited for live operation. Repeat the five jobs separately by keyboard and VoiceOver on supported systems, including duplicate rows, all card actions, error announcements, safe cancellation and focus restoration. Check larger type, contrast settings, reduced motion and motor access before sign-off.

## Round 3

**78/100 (+6) · Block release · VERIFICATION INCOMPLETE.** Compared `544ba1d` with `4e7d451`. The three root defects are resolved within the tested scope. Desktop acceptance remains open.

| Criterion | Original check order | /20 | Evidence and limits |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Shortcuts, disclosure and draft isolation work in harnesses. Tab order and focus return remain unobserved. |
| VoiceOver and structure | 4/4/4/4 | 16 | Named row actions, state and gauge values improved. “More” relies on title and help for context. See AX-11. |
| Quota interpretation without color | 5/5/4/4 | 18 | I checked both units at 0, 33, 67, 72, 72.1 and 100% used in the Swift models. At 60% elapsed, 72 and 72.1 now distinguish “Above pace” from “Well above pace” (AX-10). Trend text omits chart gaps (`AccountCardView.swift:168–180`). |
| Legibility and motor access | 4/4/4/2 | 14 | In final Many renders, weekly tick against its new outline measures about 7.23:1 light and 13.98:1 dark, Settings 6.92:1 and 13.18:1 by the original ICC method. Refresh and Add regain 24 pt minimums. Long names still truncate. |
| Cognitive access and feedback | 4/4/4/3 | 15 | Failure views distinguish Retry from Edit Connection. Inline removal identified row 2, preserved both on Return or Cancel and rejected stale removal (`controls.log:120–132`). Motion guards remain untested live. |

### Assigned verification

| ID | Result | Evidence |
|---|---|---|
| ST-28 | Verified | In both appearances I measured 119/331 px left versus 212/331 px used in Demo and Used, with ticks at 46% and 54%. Many shows 33% left and a 40% target. The detached gauge distinguishes missing dash, zero dot and full arc in both units, including icon-only (UX-01, `controls.log:19–48`, `ax.log:71–76,187`). |
| ST-29 | Verified | Visible chevron, named disclosure button with state and separate Pin (`AccountCardView.swift:59–80`). Offscreen AXPress expanded Alpine, exposed named actions, invoked Edit, collapsed and toggled Pin (`ax.log:87–134`). |
| ST-49 | Verified | Editors are keyed by profile ID (`StatusBarController.swift:323–339`). Extracted routing with test doubles preserved A, B and Add drafts separately. B’s save callback closed only B. Mutating B’s lookup to A failed the check (`windows.log:6–47`). No real save occurred. |

**AX-11 · P2 · Ambiguous action names.** I reproduced three UUIDs yielding two titles in `DashboardAccount.rows`. Give Codex and Claude the label “Work” and another Codex profile “Codex · Work”. Only raw labels are checked, so two rows become “Codex · Work” and both expose “Edit Codex · Work” (`QuotaPresentation.swift:76–94`, `AccountCardView.swift:195`). Disambiguate final titles with stable suffixes and test action and editor names together.

**Coverage and mandatory gates.** I reviewed all 26 final simulations, changed sources and tests, package and relative-path logs, and warm engine results. Supplied verdicts record 134 tests per configuration, 40 dashboard checks, 50 controls and 40 routing checks. Both privacy AXPress calls returned false despite state changes (`controls.log:115–119`). I ran isolated model checks only. Repeat the five jobs separately by keyboard and VoiceOver, including real menu values, privacy, error speech, modal Escape, draft save destination and focus return. Check endpoint renders, larger text, contrast settings, hit areas and Reduce Motion before sign-off.

## Round 4

**15 + 16 + 19 + 14 + 15 = 79/100 (+1) · Block release · VERIFICATION INCOMPLETE.** Compared `544ba1d..2ced119`. Only the CLI shutdown fixture changed after `0216307`. The following verdicts cover the original cases. Log references use `Evidence/close`.

| Criterion | Original check order | /20 | Reason |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Routing and direct actions hold. No new traversal or focus evidence. |
| VoiceOver and structure | 4/4/4/4 | 16 | Static names improved. Reordering still confuses open editors. Both Settings privacy presses returned false despite changing state (`controls.log:116–119`). |
| Quota interpretation without color | 5/5/4/5 | 19 | +1 for matching graph breaks, text and accessible values across three histories. |
| Legibility and motor access | 4/4/4/2 | 14 | Many warning and reset text still measure about 7.15:1 and 4.76:1 light, 13.67:1 and 10.78:1 dark. Failure names truncate. Larger text and hit areas remain untested. |
| Cognitive access and feedback | 4/4/4/3 | 15 | Rescan preserves selection and ignores late results (`windows.log:34–40`). Private retry guidance remains incomplete. |

| ID | Result | Evidence |
|---|---|---|
| ST-28 | Verified | Both appearances match 36% left and 64% used at 119 and 212 of 331 px, with complementary 46% and 54% ticks. I rechecked model endpoints and 33% in both units. Detached gauges distinguish unavailable, zero and full (`controls.log:19–48`). |
| ST-29 | Verified | Offscreen disclosure exposed state and named controls. Edit, collapse, Pin and Unpin responded (`ax.log:87–135`). |
| ST-49 | Verified | Separate UUIDs preserved drafts and isolated B’s save callback. The wrong-route mutation failed (`windows.log:6–32,52–56`). |
| ST-43 | Verified | Zero, one and two gaps match the segment counts I recomputed. Dates, percentages, warning, target and stale status are exposed (`disclosure.log:41–86`, `ax.log:71–76,201–204`). |
| ST-44 | Verified | AX-11’s three Pin commands and pinned Settings values are distinct (`disclosure.log:88–102`). I checked title uniqueness through filtering and grouping in both privacy modes. See AX-12. |
| ST-53 | Verified | With trends off, private Muse has a static heading. Public Muse expands to its note (`disclosure.log:21–40`). |

**AX-12 · P2 · Open editors can acquire identical titles.** In an isolated Swift simulation using production routing and reorder methods with window and storage doubles, open A in AX-11’s fixture, move C first, then edit C. Both windows say “Edit Account · Codex · Work” or, privately, “Edit Account · Codex 1”. Reopening A retains the stale title. UUID routing remains correct. Suffixes follow order and titles are set once (`QuotaPresentation.swift:91–121`, `StatusBarController.swift:72–86,274,323–339`). Refresh all editor titles by ID on profile or privacy changes. Retest without losing drafts.

**AX-13 · P2 · Private Retry silently waits.** Source trace for a 120-second rate limit. Privacy replaces the deadline with “Couldn’t refresh.” Retry stays enabled but dispatch stops until expiry (`AccountCardView.swift:136–165`, `UsageMonitorEngine.swift:314–325,447–456`, `debug.log:247`). Show a privacy-safe retry time, expose it to VoiceOver and disable the action until available.

**Coverage.** I inspected all 26 renders, verified harness inputs and reviewed both qualification failures. The corrected account reference and synchronized CLI fixture passed (`debug.log:57,184`). Supplied results show 155 tests per configuration and 40 dashboard, 50 controls, 24 disclosure and 49 routing checks. Warm refresh and isolated launch logs give no focus timing. `assistive.log` records no process trust. Repeat all five jobs separately by keyboard and VoiceOver, including actual menu speech, save destination, error feedback, Escape and focus return. Test display accommodations, motor access and Reduce Motion on supported systems.

## Round 5

**15 + 16 + 19 + 14 + 16 = 80/100 (+1) · Block release · VERIFICATION INCOMPLETE.** Compared `2ced119..9332820`. Log references use `Evidence/finish`.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Direct actions and callbacks passed. Physical traversal and focus return remain open. |
| VoiceOver and structure | 4/4/4/4 | 16 | Deadlines reach the accessibility tree. Ambiguous editor titles persist. |
| Quota interpretation without color | 5/5/4/5 | 19 | Targets, trend gaps and warnings hold. See AX-14 on reading time. |
| Legibility and motor access | 4/4/4/2 | 14 | Compared all 26 render pairs. Sixteen were byte-identical. The ten changed captures show time or chart updates. None depicts a timed wait. |
| Cognitive access and feedback | 5/4/4/3 | 16 | +1 for first-use guidance. Seven simulated scans distinguished partial, empty and denied results, preserved choices and imported only the selected account (`discovery.log:16–95`). |

| ID | Result | Evidence |
|---|---|---|
| ST-60 | Verified | Dashboard wait controls passed 37/37 hosted checks, up from 21/37 initially and 27/37 with the intermediate timer. Both buttons rejected early presses and responded once each after expiry (`retry.log:18–120`). I simulated all three cases in both privacy modes using extracted Swift logic. Deadlines appeared for 429, current Grok billing at 23% used and an edit without a snapshot. Engine tests cover restart, expiry and siblings (`debug.log:260–278`). |
| ST-61 | Open | Original reorder and paused cases passed (`windows.log:55–71`). I reproduced a collision with the same three accounts and two dirty editors using the production observer, title and routing methods with storage and window doubles. Open A and C, enter Preview, enable privacy, then exit Preview. Both titles remain “Edit Account · Codex” until an editor is raised. Drafts and UUIDs stay separate. |

**ST-61 cause.** Preview substitutes sample profiles for title lookup. Exit alone triggers no title refresh (`UsageMonitorEngine.swift:784–785,811–813`, `StatusBarController.swift:89–92,328–343`). I also reproduced a literal active name “Work · Paused · Row 3” matching paused Work in row 3. Resolve final titles across open drafts using saved profiles independently of Preview. Test actual saves after reordering. Changed sort order fails the original-profile equality guard and disables Save (`AddEditAccountSheet.swift:32–36,167–169`).

**AX-14 · P2 · False reading time.** The no-reading fixture exposes “Reading from” before and after expiry (`retry.log:18,34,54`). I reproduced this with a draft-only wait. Settings simultaneously says “Checking…” while idle (`AccountCardView.swift:223–225`, `SettingsView.swift:153,206–208`). Use the wait deadline in both views and reserve reading times for actual observations.

**Limits.** Supplied suites passed 172 tests per configuration. Packaging and warm engine results give no assistive timing. Process trust was false and two Settings privacy presses returned false despite changing state. Require separate physical keyboard and VoiceOver runs of all five jobs, including title changes, deadline speech, focus restoration and save destination. Display, motor and motion checks remain open.

## Round 6

**15 + 17 + 19 + 14 + 17 = 82/100 (+2) · Block release · VERIFICATION INCOMPLETE.** Compared `9332820..efd775d`. Verdicts cover the registered cases and Round 5 reproductions. Logs refer to `Evidence/r6`.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Routed actions hold. Physical traversal and focus return remain untested. |
| VoiceOver and structure | 4/4/5/4 | 17 | +1 for distinct editor names across Preview, privacy changes and reorder. |
| Quota interpretation without color | 5/5/4/5 | 19 | Unit, target, severity and trend results carry forward. AX-15 limits freshness credit. |
| Legibility and motor access | 4/4/4/2 | 14 | Compared 26 pairs with Round 5. Sixteen were identical. Ten changed in time or chart content. All six supplemental light renders fit the wait and ready messages. Larger type and hit areas remain open. |
| Cognitive access and feedback | 5/5/4/3 | 17 | +1 for recovery across overlapping waits. Discovery and cancellation results hold. |

| ID | Result | Evidence |
|---|---|---|
| ST-60 | Verified | My 20 offscreen checks passed across both privacy modes. After resuming A, its expired Retry survived B’s wait. B retained 18% used and C refreshed independently. A accepted one accessibility press and a separate mock refresh replaced its wait. Hosted timing and restart coverage agree (`retry.log:40–65,94–122`, `debug.log:262–284`). |
| ST-61 | Verified | My 22 checks with window doubles and a disposable store passed. The original three-label fixture retained distinct titles across Preview in both privacy directions. Reordering, paused literals and removal stayed distinct. Saving A changed only A on disk and closed only A, preserving C’s draft (`windows.log:55–92`, `debug.log:18`). |
| ST-66 | Verified | Settings moved from “No reading yet” through the deadline to “Retry now” while the observed row resumed “Tracking”. The empty card omitted the timestamp. The private card retained 62% left and its prior date (`controls.log:135–146`, `retry.log:28–57,79–113`). |

**AX-15 · P2 · A wait hides stale credit age.** I hosted two collapsed Codex cards with only a $7.50 balance, one ten minutes old and one an hour old. Throttle both edits to the same deadline. In both privacy modes the amount and wait text became identical in the accessibility tree. “Last reading · 1h ago” disappeared until expiry. The wait branch skips the stale check for successful snapshots (`AccountCardView.swift:65–74,85–86,165–170`). Keep the age alongside the deadline for stale balances and test both sides of the 35-minute threshold.

**Limits.** Supplied logs record 182 tests per configuration. Two Settings privacy presses still returned false despite state changes (`controls.log:119–122`). Process trust was false. Separate keyboard and VoiceOver runs of all five jobs, live menu and window focus, display accommodations, motor access and Reduce Motion remain mandatory.

## Round 7

**15 + 17 + 20 + 14 + 17 = 83/100 (+1) · Block release · VERIFICATION INCOMPLETE.** Compared `efd775d..4c8e2c8`. My 156 offscreen checks passed with synthetic accounts, a mock provider and the existing debug core. Round 6 findings for ST-60, ST-61 and ST-66 carry forward within their tested scope.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Routing holds. Live focus return remains open. |
| VoiceOver and structure | 4/4/5/4 | 17 | Hosted status and help agree. Speech untested. |
| Quota interpretation without color | 5/5/5/5 | 20 | +1 for consistent freshness text across waits. Units, targets, pace and trend results hold. |
| Legibility and motor access | 4/4/4/2 | 14 | Of 26 render pairs, 16 were identical and ten differed in timing or chart content. New notices and row controls fit at default size. |
| Cognitive access and feedback | 5/5/4/3 | 17 | Recovery now names the destination. Discovery and cancellation results hold. |

| ID | Result | Evidence |
|---|---|---|
| ST-70 | Verified | AX-15. In both privacy modes, $7.50 cards showed no age at 600, 2,099 or 2,100 seconds. Captures and accessibility trees showed “35m ago” at 2,101 and “1h ago” at 3,600, alongside the deadline and still present after expiry. Empty cards never claimed a reading. [Prior failures](Evidence/Retry/ax15/before-retry.log) cleared in [71/71 checks](Evidence/r7/retry.log). |
| ST-72 | Verified | In both modes, failed checks with no reading or 62% left changed from the exact deadline to “Retry in dashboard” in Settings text and help. Disabled presses sent no request. Each enabled dashboard press refreshed the intended account once and restored “Tracking”. [Hosted controls](Evidence/r7/controls.log) corroborate the direction. |

**Live gates.** Process trust was false. Two Settings privacy presses returned false despite state changes. I did not run VoiceOver or physical keyboard tests. Verify all five jobs separately with each, including deadline speech, action discovery and focus restoration. Larger text, contrast settings, hit areas and Reduce Motion remain open.

## Round 8

**15 + 17 + 20 + 14 + 17 = 83/100 (unchanged) · Block release · VERIFICATION INCOMPLETE.** Compared `4c8e2c8..306b2da`. Unaffected Round 7 results carry forward within their tested scope. I used synthetic accounts and the frozen debug core in offscreen hosts.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Search, clearing and scrolling to account eight worked. Live focus return remains open. |
| VoiceOver and structure | 4/4/5/4 | 17 | Disclosure values and private aliases held. Speech remains untested. |
| Quota interpretation without color | 5/5/5/5 | 20 | Age, amount, deadline and 62% left remained readable. |
| Legibility and motor access | 4/4/4/2 | 14 | All 64 initial single-account layouts fit. Long names still truncate. |
| Cognitive access and feedback | 5/5/4/3 | 17 | Setup guidance now matches available actions. |

| ID | Result | Evidence |
|---|---|---|
| ST-75 | Verified | Across both appearances and privacy modes, 16/16 balance cases fit without scrolling, up from 4/16. The [161-point card](Evidence/CreditLayout/after-both-private.png) now has 170 points, up from 110. Empty and quota controls passed. Filtering from row eight restored row one with $7.50, age and deadline together. |
| ST-70 | Verified | All 156 prior checks across ST-70 and ST-72 passed. Credit age appeared only above 2,100 seconds, before and after expiry in both modes. |
| ST-72 | Verified | Settings text and help directed Retry to the dashboard. Each enabled press refreshed the intended account once. |
| ST-73 | Verified | [Eight hosted sheets](Evidence/r8/helper.log) passed. Python 3 precedes Copy Command when bundled. Otherwise the sheet directs users to the export folder and omits copying instructions. |

**Limits.** Eight of 624 dashboard assertions failed only on exact zero scroll origin after collapse. Offsets stayed below 0.25 pt after settling and across six cycles, without clipping. Process trust was false. Two Settings privacy presses returned false despite toggling. Require separate physical keyboard and VoiceOver runs of all five jobs, live popover focus and speech, larger text, contrast settings, hit testing and Reduce Motion.

## Round 9

**15 + 17 + 18 + 14 + 17 = 81/100 (−2) · Block release · VERIFICATION INCOMPLETE.** Compared `306b2da..7e5526a`. UI source is unchanged. Unaffected Round 8 results carry forward within scope. I paired positive cache fixtures with their saved sources and used synthetic polls for recovery.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Hosted ⌘N, ⌘, and ⌘Q callbacks passed. Physical traversal remains open. |
| VoiceOver and structure | 4/4/5/4 | 17 | 40 dashboard and 56 control checks passed. Two privacy presses still returned false despite toggling. |
| Quota interpretation without color | 5/5/5/3 | 18 | −2 for a trend attributed to the wrong account in both text and accessibility value. |
| Legibility and motor access | 4/4/4/2 | 14 | All 64 initial layouts fit. Eight of 624 assertions again missed exact zero after collapse by under 0.26 pt without clipping. |
| Cognitive access and feedback | 5/5/4/3 | 17 | All eight helper cases passed. |

| ID | Result | Evidence |
|---|---|---|
| ST-46 | Partial | Simulated untagged array and format-2 caches stayed hidden offline. Changed folders and intact-cache identity checks passed. AX-16 below reproduces a new failure with tagged history. |
| ST-76 | Verified | Matching auto-detect and custom-folder histories retained 11% → 91% with missing or empty cache through two reopens. Round 8 lost 11% with missing cache. |
| ST-75 | Verified | Amount, age and wait fit. Expansion, filtering and eight-account scrolling held. |
| ST-70 | Verified | Among 156 passing retry checks, age appeared above 2,100 seconds in both modes. |
| ST-72 | Verified | Dashboard directions and single-account dispatch held. |
| ST-73 | Verified | Bundled and absent helper instructions matched the controls. |

**AX-16 · P1 · Mixed trend.** Poll Codex at 11% used, set its cache aside, restore the same UUID and source with a different email or provider, then poll at 91% after 26 simulated minutes. Expect only 91%. All eight offline-first and four direct cases persisted both points through two reopens. The expanded chart and “Highest usage trend” attributed both to the replacement. The headline correctly showed 9% left. Round 8 isolated the accounts. `UsageMonitorEngine.swift:237–252` accepts the source alone. `AccountProfile.swift:23–30` omits provider and identity from that tag. Require matching owner evidence before joining series and preserve ambiguous samples separately.

**Limits.** Offscreen tests only. Process trust was false. Live keyboard and VoiceOver completion of all five jobs, focus return, announcements, display accommodations, motor access and Reduce Motion remain open.

## Round 10

**15 + 17 + 18 + 14 + 17 = 81/100 (unchanged) · Block release · VERIFICATION INCOMPLETE.** Compared `7e5526a..0579243`. UI source and unaffected Round 9 results carry forward, including ST-70, ST-72, ST-73 and ST-75. I used isolated stores, simulated provider polls and offscreen dashboards.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Hosted shortcuts, disclosure and search held. |
| VoiceOver and structure | 4/4/5/4 | 17 | My 40 dashboard checks passed with polled readings. Speech remains untested. |
| Quota interpretation without color | 5/5/5/3 | 18 | AX-16 cleared. ST-76 still removes valid trends. |
| Legibility and motor access | 4/4/4/2 | 14 | All 26 render dimensions held. Hit testing remains open. |
| Cognitive access and feedback | 5/5/4/3 | 17 | The cache warning can clear while history remains lost. |

| ID | Result | Evidence |
|---|---|---|
| ST-46 | Verified | All eight offline-first and four direct AX-16 failures cleared through two reopens. Changed owners retained only 91% used. Neither chart nor accessibility value included the prior 11%. Matching controls retained both. Restored Round 7 and 9 history alone stayed hidden. First reported identities, email case and Cockpit selector and file changes passed. |
| ST-76 | Open | All 24 delayed same-interval cases lost an earlier valid point on disk through two reopens. All ten expanded failures inspected lost both the chart and “Highest usage trend”. The other 40 cases passed, including early repairs and later-interval polls. |

**P0 reproduction.** Poll 11%, then 55% in the next 20-minute interval. Damage the cache and poll 91% in that same interval. Disk initially holds [11, 91]. After repair and refresh only [91] survives, even with a full cache restore. Replacing 55 removes the earlier series’ only ownership evidence (`UsageHistoryStore.swift:246–255`, `UsageMonitorEngine.swift:237–258,340–344`). Preserve that evidence on the last surviving verified point before merging. Repeat with changed owners.

**Limits.** Process trust remained false. Two Settings privacy presses still returned false despite toggling. Require live keyboard and VoiceOver runs of all five jobs, focus return, announcements, display accommodations, motor access and Reduce Motion.

## Round 11

**81 → 83/100 (+2) · Block release · VERIFICATION INCOMPLETE.** Compared `0579243..1f4a040`. I reran the frozen reproductions against the new debug build using simulated polls, isolated stores and offscreen dashboards. Unaffected Round 10 results and limits carry forward, including ST-70, ST-72, ST-73 and ST-75.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Hosted shortcuts held. Live focus return remains open. |
| VoiceOver and structure | 4/4/5/4 | 17 | All 40 dashboard checks passed. Speech remains untested. |
| Quota interpretation without color | 5/5/5/5 | 20 | Restored two points for matching visible and accessible trends after repair. |
| Legibility and motor access | 4/4/4/2 | 14 | All 26 render sizes held. Physical targets remain unverified. |
| Cognitive access and feedback | 5/5/4/3 | 17 | The switch warning preserved privacy. README line 23 explains signing back in or adding a separate profile. |

| ID | Result | Evidence |
|---|---|---|
| ST-76 | Verified | All 24 former failures and 40 controls passed through two reopens (952 checks). Replacing 55% with 91% preserved the verified 11% point. All 36 expanded charts and accessibility values agreed on the endpoints and one skipped interval. Another 24 adjacent-interval repairs showed 11% → 91% with “No gaps” in the accessibility value (408 checks). |
| ST-46 | Verified | All 858 prior ownership checks passed. In 24 additional switches covering legacy upgrades, repeated cache loss and Cockpit key reuse, the other owner’s 68% stayed out of both chart and accessibility tree. Returning to the original account restored 11% → 91% across two reopens (444 checks). |

**Limits.** Process trust was false. Two Settings privacy actions toggled despite returning false. All five jobs still need live keyboard and VoiceOver runs, including focus and announcements. Display accommodations, motor access and Reduce Motion remain open.

## Round 12

**83 → 80/100 (−3) · Block release · VERIFICATION INCOMPLETE.** Compared `1f4a040..c5bc2be`. All 2,702 frozen checks passed against the refreshed debug build. I used isolated stores, simulated readings and offscreen dashboards. Unaffected Round 11 results and limits carry forward.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Hosted shortcuts held. Live focus return remains open. |
| VoiceOver and structure | 4/4/5/4 | 17 | Scoped actions and disclosures held. Speech untested. |
| Quota interpretation without color | 5/5/3/5 | 18 | −2 for hiding a current weekly window after a session reset. |
| Legibility and motor access | 4/4/4/2 | 14 | All 26 render sizes held. Hit testing pending. |
| Cognitive access and feedback | 5/4/4/3 | 16 | −1 for requesting a newer export when valid data remains. |

| ID | Result | Evidence |
|---|---|---|
| ST-76 | Verified | Across 24 repeated outages, disk retained 12%, 53%, 92% through two reopens. All 48 expanded captures exposed matching endpoints and gap counts before and after 95% replaced 92%. The accessibility summary omits intermediate values. |
| ST-46 | Verified | All 24 legacy Cockpit cases passed. A cached email blocked a different owner under Org and exposed Edit Connection. Without email evidence the first reported email started a separate trend. Offline-first and direct checks survived two reopens. |

**Replay controls.** In 72 single-window cases covering ST-74 and ST-69, earlier and tied exports preserved 73% → 80%. Only the six intact controls displayed 20% left. Newer readings restored 5% left.

**AX-17 · P1 · Valid weekly quota disappears.** Read a two-minute-old Claude export after its 84%-used session resets. Weekly usage is 32%. Both privacy modes initially showed 68% left. Two reopens and same-export retries removed both windows from the dashboard and accessibility tree, cleared the menu percentage and retained the 11% → 32% trend. A 14%-used expired session passed. A newer export recovered. [The separate expiry check](Evidence/r12/ax.log#L190) also failed. `UsageMonitorEngine.swift:689–699` records the current maximum, then lines 406–415 compare the capture-time maximum and clear both windows. Compare the same observation across resets while preserving rejection of conflicting ties.

**Limits.** Process trust was false. Two Settings privacy presses toggled despite returning false. Live keyboard and VoiceOver runs of all five jobs, focus, announcements, display accommodations, motor access and Reduce Motion remain pending.

## Round 13

**80 → 83/100 (+3) · Block release · VERIFICATION INCOMPLETE.** Compared `c5bc2be..0f08842`. My 4,266 checks passed using isolated files, simulated readings and offscreen dashboards. Unaffected Round 12 evidence and limits carry forward.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Hosted shortcuts held. Live focus pending. |
| VoiceOver and structure | 4/4/5/4 | 17 | Both dashboard suites passed 40/40. Speech untested. |
| Quota interpretation without color | 5/5/5/5 | 20 | +2 for preserving weekly quota and explaining session expiry. |
| Legibility and motor access | 4/4/4/2 | 14 | All 26 render sizes held. Physical targets untested. |
| Cognitive access and feedback | 5/5/4/3 | 17 | +1 for accurate recovery guidance and working Retry. |

| ID | Result | Evidence |
|---|---|---|
| ST-79 | Verified | AX-17 and REL-32 cleared. All 324 checks passed, including 24 previous failures. Weekly quota stayed at 68% left on first read after reset, unchanged refresh and two reopens in both modes. The [hosted check](Evidence/r13/ax.log#L209) and [six XCTest assertions](Evidence/r13/reset-after.log#L165) now pass. |
| ST-74 | Verified | 72 replay cases passed. In eight further tied or older exports after interruption, Retry withheld the conflicting quota, then showed 63% left on a newer reading through two reopens. |
| ST-80 | Verified | Active Muse recovery passed for simulated CLI and web profiles in both privacy modes. |
| ST-81 | Verified | Both missing-export actions reached the intended profile callback through two reopens. |

### V2 extension

1. **Public Claude passed.** The tree exposed “Check the Claude Code helper and folder.” and “Edit Connection for WorkFixture”.
2. **Private Claude passed.** Same guidance, “Edit Connection for Claude 1”, no name, email or path.
3. **Reset between checks passed.** “Last reading, 16% left, Awaiting update” accompanied “7-Day Weekly | 68% left”. Both modes recovered after an invalid export.
4. **Interrupted Muse save passed.** A 55% snapshot behind 91% history exposed “Usage readings disagree. Refresh to check again.” Private mode said “Couldn’t refresh.” Account-specific Retry restored 7% left through two reopens.

**Limits.** Process trust was false. Two Settings privacy presses toggled despite returning false. Live keyboard and VoiceOver completion of all five jobs, announcements, focus return, display accommodations, motor access and Reduce Motion remain open.

## Round 14

**83 → 80/100 (−3) · Block release · VERIFICATION INCOMPLETE.** Compared `0f08842..86c73a2`. My isolated, offscreen checks produced 24 failed assertions out of 2,156, all from AX-18. Unaffected Round 13 evidence and limits carry forward.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Hosted actions worked. Live focus pending. |
| VoiceOver and structure | 4/4/5/4 | 17 | Named actions and private aliases held. Speech untested. |
| Quota interpretation without color | 5/5/3/5 | 18 | −2 for presenting an expired session as current. |
| Legibility and motor access | 4/4/4/2 | 14 | All 26 render sizes held. Physical targets untested. |
| Cognitive access and feedback | 5/4/4/3 | 16 | −1 for dropping the conflict warning and Retry. |

| ID | Result | Evidence |
|---|---|---|
| ST-79 | Verified | All 324 mixed-window checks passed. The unchanged weekly allowance stayed at 68% left through two reopens. |
| ST-74 | Partial | All 12 CX29 percentage conflicts were withheld. Exact and newer exports restored 62% and 54% left. Reset-only conflicts failed below. |
| ST-69 | Partial | The accessibility tree repeated the conflicting reset time alongside the unchanged trend. |
| ST-80 | Verified | In 20 Muse cases, 12 older or tied inactive records prompted Retry. Eight newer records correctly reported inactivity. Retry restored 7% left through two reopens. |

**AX-18 · P1.** After an invalid or missing Claude export or lost cache, replay the same capture and amounts. Change only the session reset from one minute ago to one hour ahead. All six interrupted cases across both privacy modes changed the menu from 68% to 16% left. The card and accessibility tree revived the session while the trend ended at 32% used through two reopens. All 18 controls passed. Compare reset times alongside percentages before accepting ties (`UsageMonitorEngine.swift:395–398,423–425,722–723`).

### V2 extension

All four prior checks passed again, including public and private helper guidance, genuine reset and active Muse recovery. Process trust remained false. Two Settings privacy presses toggled despite returning false. Live keyboard and VoiceOver runs of all five jobs, announcements, focus, display accommodations, motor access and Reduce Motion remain pending.

## Round 15

**80 → 81/100 (+1) · Block release · VERIFICATION INCOMPLETE.** Compared `86c73a2..8cf78de`. My isolated, offscreen tests produced 48 failed assertions in 4,366 checks, all on six upgrades. I corrected the intact control to expect a warning after a later interruption and excluded the superseded run. Unaffected Round 14 evidence and limits carry forward.

| Criterion | Original check order | /20 | Basis |
|---|---|---:|---|
| Keyboard and focus | 4/4/4/3 | 15 | Hosted actions worked. Live focus pending. |
| VoiceOver and structure | 4/4/5/4 | 17 | Recovered rows exposed names, values and aliases. Speech untested. |
| Quota interpretation without color | 5/5/4/5 | 19 | +1 for clearing all 24 original reset failures. Migration remains partial. |
| Legibility and motor access | 4/4/4/2 | 14 | All 26 render sizes held. Physical targets untested. |
| Cognitive access and feedback | 5/4/4/3 | 16 | A migrated conflict still lacks a warning and Retry. |

| ID | Result | Evidence |
|---|---|---|
| ST-74 | Partial | All 440 direct reset checks and 12 overlapping percentage cases passed. Prior contradictory saves still failed. |
| ST-69 | Partial | All 24 consistent or unpaired upgrade cases passed. Six contradictory pairs acquired the disputed reset time. |
| ST-79 | Verified | In both modes, crossing the actual reset without changing the export preserved 68% weekly left through Retry and two reopens. |
| ST-80 | Verified | All 20 reactivation cases distinguished old or tied inactivity from genuine newer inactivity. |
| ST-83 | Verified | In 24 subtitle cases the tree omitted disputed tiers, preserved confirmed public tiers and hid private tiers. Retry restored 7% left through two reopens. |

**AX-18 · P1 · Upgrade.** I reproduced Round 14’s six interrupted saves with the original `86c73a2` core. Open them in `8cf78de`, interrupt again and replay. Through two reopens the menu and card showed 16% session left while the accessible trend ended at 32% used. Both intact controls passed. Newer exports restored 5% left and 95% used. At `UsageMonitorEngine.swift:312–321` matching window amounts bypass the peak check. Require peak compatibility before copying reset times. Otherwise withhold the quota and offer Retry.

### V2 extension

Both missing-helper checks, genuine reset and active Muse recovery passed again. Process trust remained false. Two Settings privacy presses toggled despite returning false. Live keyboard and VoiceOver completion of all five jobs, focus, announcements, display accommodations, motor access and Reduce Motion remain pending.
