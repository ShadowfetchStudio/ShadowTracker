# ShadowTracker UX/UI review

Isabella Laurent · UX/UI director · Phase 2 · Original `3dea6f5` · 27 December 2026

## Executive summary

**Initial score 53/100. Block release. VERIFICATION INCOMPLETE.** The compact dashboard makes account names and reset times easy to compare. Its largest visual signal reverses the default percentage. First use can bypass account choice, and a failed check can appear as a successful sign-in. Correct these before polishing the cards. The board requires 95 for this role plus the other release gates.

## Scoring anchors for both rounds

| Criterion for full credit | Initial | Evidence and deductions |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 16/20 | Stable header and footer, clear card boundaries, aligned identity and quota rows. The last provider is cut mid-label. Card actions lack a visible entry point. |
| Typography, contrast and polish | 13/20 | Semibold names, consistent spacing, tabular numbers and restrained grouping aid scanning. Small tertiary text fades in both appearances. Warning digits lose contrast in light mode. |
| Accurate quota, pace, time and account identity | 8/20 | Window names, explicit units, countdowns and a named critical banner help. Fill direction, pin selection, stale values and trend spacing undermine comparison. |
| First connection, deliberate selection and recovery | 7/20 | Welcome offers scan, add and preview. Demo has a badge and exit. Automatic enrollment, competing sign-in actions and premature writes weaken user control. |
| Native interaction, feedback, keyboard and motion | 9/20 | Grouped forms, standard buttons, progress states and declared shortcuts earn credit. Disclosure, recovery and deletion need work. Motion and assistive operation remain unverified. |

## Inspection and coverage

I inspected all eight original PNGs under `Evidence/baseline/`, each in light and dark. The isolated AppKit **simulations** cover welcome (372 × 306), Add Account (500 × 520), six demo accounts (372 × 603) and twelve mock Codex accounts (372 × 576). The captures show the first viewport only. The partial fourth card is consistent with scrolling. The harness substitutes empty discovery and inert callbacks, so welcome cannot establish normal launch behavior.

I read the original views, status controller, engine, relevant models, discovery, provider and history paths, the fixture harness, pace and account tests and baseline log. The supplied log records 13 passing core tests. I ran no application, provider, credential, XCTest or interactive UI session. Reproduction steps below are source traces unless marked **rendered**. References use original Swift filenames under `Sources/`.

## Confirmed defects

| ID | Reproduction and actual result | Cause and expected correction |
| --- | --- | --- |
| UX-01 · P1 | **Rendered** in both `many` images. Project 0 shows 33% left over 217/324 colored pixels and 88% left over 39/324. In demo, Claude shows 14% left above a nearly full bar. | `PaceBarView.swift:18–24,64–82` switches text alone. `UsageMonitorEngine.swift:319–340` also always feeds usage to the gauge. Derive text, fill, tick and gauge from the selected unit. Keep the pace assessment based on consumption. |
| UX-02 · P1 | Launch empty with two discoverable accounts. Both can be saved and polled before selection. In demo, Scan still merges real profiles and card Refresh calls a real probe. | `UsageMonitorEngine.swift:46–53,65–68,104–116,144–148,285–291`, `PopoverDashboardView.swift:285–293,341–355`. Start empty, show selectable scan results and commit only confirmed choices. Isolate preview actions and stores. |
| UX-03 · P1 | **Rendered** Add presents “Sign In in Browser…” and “Sign In…” for the same callback. Choose Antigravity and the browser promise leads to CLI instructions. Closing sign-in loses the editor. Verify a replacement manual token then cancel and a write has already been attempted. | `AddEditAccountSheet.swift:111–145,209–239,258–264,288–294`, `AccountSignInView.swift:26–28,79–95`, `StatusBarController.swift:267–271,293–297`. Offer one supported next step, retain the draft on return and defer live changes until confirmation. |
| UX-04 · P1 | Re-Verify with missing Claude credentials. The banner says “Signed In, Verification Pending” even for authentication required. A rate-limit response asks for refresh but the visible card offers Sign In. | `ClaudeProbe.swift:37–43,54–61`, `AccountSignInView.swift:126–138,372–385`, `AccountCardView.swift:101–118`. Branch on the actual state. Reserve Sign In for authentication, offer Retry for temporary failures and require positive evidence for connected status. |
| UX-05 · P1 | Pin A, enable Pin for B in Edit, then select pinned display. Both may show pins while the first wins. A cached result older than 35 minutes still qualifies. If the pin fails, another account’s unlabeled percentage substitutes silently. | `UsageMonitorEngine.swift:165–177,259–268,308–333`, `UsageSnapshot.swift:142–144`, `StatusBarController.swift:96–113`. Enforce one pin across saves, identify the source and show unavailable or stale status until a fresh pinned result arrives. |
| UX-06 · P1 | **Rendered** collapsed cards offer no disclosure cue. Refresh, Pin and Edit appear only after a header tap. The header is a stack with a gesture and no explicit keyboard action or expanded state. | `AccountCardView.swift:32–85,131–182`. Use a labeled disclosure button with a chevron, expanded value and retained focus. Actual keyboard and VoiceOver behavior needs testing. |
| UX-07 · P1 | Click the trash icon beside Edit in Settings. The action immediately requests deletion of the profile, history and applicable stored credential without confirmation or undo. | `SettingsView.swift:179–190`, `UsageMonitorEngine.swift:242–256`. Confirm the named account and local consequences, default to Cancel and surface failures. |
| UX-08 · P2 | Disable the last account. The dashboard says no accounts have been added. A scan with zero discoveries claims all local accounts are tracked. | `UsageMonitorEngine.swift:285–305`, `PopoverDashboardView.swift:82–85,302–330,383–391`. Distinguish paused, filtered, empty, no matches and already tracked. Offer Resume or Clear Filter where applicable. |
| UX-09 · P2 | **Rendered** in `many`. Strongest sampled text against the dominant local background gives approximately 1.86:1 light and 2.65:1 dark for “Just now” and CODEX. Light orange 33% left measures 2.04:1 versus 6.86:1 for the neutral percentage. | `PopoverDashboardView.swift:137–140,246–253`, `PaceBarView.swift:48–61`. Use stronger text for age and headings, keep digits legible and pair warning color with a symbol or text. Measurements use embedded-profile to sRGB sample conversion, not a live display audit. |
| UX-10 · P2 | Plot samples at 0, 1 and 47 hours. The middle point lands halfway across the “48-Hour Trend”. | `SparklineView.swift:67–78`, `UsageHistoryStore.swift:75–90`. Index spacing ignores coalescing and gaps. Position by timestamp, show missing coverage and identify the plotted metric. |

## Potential concerns

The demo filter strip cuts through Muse with indicators hidden (`PopoverDashboardView.swift:170–188`). Reachability remains untested. Long identities, plan names and localized errors may compete for space. Filter and expansion animations use 0.18 and 0.22 seconds, with a moving detail transition and no explicit Reduce Motion branch (`PopoverDashboardView.swift:174–181,276–284`, `AccountCardView.swift:182`). Static images cannot establish motion comfort or system adaptation.

## P4 options

Show an overflow menu when filters exceed available width. Consider a short explanation of the pace mark available by keyboard as well as pointer.

## Required retest and outstanding evidence

1. Repeat all eight captures plus expanded, long-label, paused, stale, error and sign-in states. Check 0, 12, 67 and 100% used in both formats, reset boundaries, irregular history, increased contrast and the actual menu bar.
2. With isolated fixtures, trace first launch, select one of two local accounts, preview and exit, cancel edits, retry denial and timeout, change pins, pause, remove and restart. Verify account, request and storage changes at each step.
3. Complete those jobs by keyboard and separately with VoiceOver. Check selected filters, disclosure, progress, focus return, Escape, Return, shortcuts and Reduce Motion on supported macOS versions. Live windows, scrolling, hover, timing, assistive output and provider journeys remain unverified.

## Round one challenge

**Product Officer · PRD-10.** I challenge the combined P2 rating. The default comparison reverses the visual ranking of two accounts. In both baseline demo PNGs, Work (36% left) fills 207 of 324 pixels while Personal (78% left) fills only 71. At `3dea6f5`, `AppSettings.swift:54–57` defaults to remaining and `PaceBarView.swift:18–24,64–82` always draws usage. Treat the reversed ranking as P1 and assess the pace warning separately. Retest the pair in both appearances. Personal must have the longer bar in Remaining and Work in Used, with each tick in the displayed unit.

## Round 2

**Candidate `4e7d451` · 80/100, up 27. Block release. VERIFICATION INCOMPLETE.** The central comparison is substantially clearer. All four assigned checks still have gaps against the register.

| Same scoring anchors | Initial → candidate | Material change and remaining limitation |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 16 → 17 | Search, a provider picker and visible disclosure replace clipped filters and hidden actions. Density regressed from three complete cards to two in both `many` renders despite the wider panel. |
| Typography, contrast and polish | 13 → 17 | Neutral quota digits and explicit warnings improve scanning. Light footer actions still miss the target. |
| Accurate quota, pace, time and account identity | 8 → 16 | In both `demo` renders the session fills now extend 119/331 pixels for Work and 258/331 for Personal. Both units pass model checks (`debug.log:58`). Used renders, clock skew and duplicate identities remain gaps. |
| First connection, deliberate selection and recovery | 7 → 16 | `welcome`, `add`, `paused` and `failure` show choice, one browser action, Manage Accounts and inline Retry. Selection starts empty (`LocalAccountsView.swift:12,64–69`). Preview, import, pause and draft tests passed (`debug.log:83,102–108,128`). Full handoffs remain unrun. |
| Native interaction, feedback, keyboard and motion | 9 → 14 | Offscreen expansion, pinning and recovery work. Motion preferences now gate transitions (`PopoverDashboardView.swift:113,133`, `StatusBarController.swift:214`). Focus, speech and motion still need live checks. |

### Assigned verification

- **ST-30 · Partial.** Repeated round-one embedded-profile to sRGB conversion, comparing strongest glyph pixels with the dominant local background in `many-light.png` and `many-dark.png`. Light/dark ratios were 4.93/10.81 for Checked and Tightest quota, 7.15/13.67 for account name, 33% left and Above pace, and 4.76/10.78 for reset. The original weak readings now clear 4.5:1 (`PaceBarView.swift:20–35,54–60`). Settings and Find Accounts still measure **4.38/5.72**. Light text is #707070 on #F1F1F1. Strengthen the borderless footer (`PopoverDashboardView.swift:249–262`) and repeat on a display with Increase Contrast.
- **ST-31 · Partial.** Both `accounts` images show a menu replacing the exposed trash button. The alert names the account, row, source and consequences, defaults to Cancel and checks the selected profile before deletion (`SettingsView.swift:49–61,144–190`). Injected cleanup denial, retry and persistence passed (`EngineCleanupTests.swift:29–58`, `debug.log:77–89`). The harness never opened the alert. Verify duplicate rows, Return, Escape, close, unchanged stores on cancel, targeted confirmation and focus restoration with keyboard and VoiceOver.
- **ST-43 · Partial.** Both `failure` renders distinguish check time from a one-hour-old reading. The tree carries warnings, target, reset, trend dates and endpoints, plus expired state and Retry (`ax.log:69–76,105–108,198–209`). The fixture’s hour gap exceeds the 40-minute break threshold, yet only the graph communicates the break (`DashboardAX.swift:65–68`, `UsageSnapshot.swift:168–178`, `AccountCardView.swift:156–168`). Expose missing intervals and test empty, changing and stale series in monochrome and VoiceOver.
- **ST-44 · Partial.** The dashboard tree shows a heading, All providers and changing Pin/Unpin actions (`ax.log:59–70,132–134`). The status item supplies an app label and value, with separate missing and zero drawings (`StatusBarController.swift:97–131,157–180`). Verify real provider selection, Settings menu speech and icon-only zero/full/unavailable in both units. Duplicate action labels remain below.

### Newly confirmed defects by source trace

- **P1 · Future readings appear current on cards.** Restore an otherwise valid snapshot dated ten minutes ahead with an unexpired window. The headline rejects it (`DashboardTests.swift:40–48`, `debug.log:56`), but the card tests only old age and expiry and presents a normal colored balance without warning (`AccountCardView.swift:28–31,110–116`, `UsageSnapshot.swift:142–144`). Apply the same timestamp validity rule to card, AX value and headline.
- **P2 · Identical pin commands.** Name a Codex and a Claude account Work. Validation permits both (`AccountSetupDraft.swift:112–118`). Both unpinned actions become “Pin Work to the menu bar” (`QuotaPresentation.swift:65–75`, `AccountCardView.swift:93`). Include provider and an unambiguous, privacy-safe identifier.
- **P3 · Empty preview disclosure.** Disable trends and expand Codex Personal in Preview. There are no credits or live actions, leaving only a divider under an Expanded button (`AccountCardView.swift:48,153–187`, `UsageMonitorEngine.swift:636–643`). Suppress disclosure when there is nothing to reveal.

### Coverage and confidence

I reviewed the UI and engine changes from `3dea6f5`, all 22 candidate PNGs and the supplied logs. Dashboard source hashes matched `ax.log:6–9`. Its 40 offscreen checks used synthetic data and callback stubs. The earlier error-copy failure (`round2.log:96–98`) passed on retest (`retest.log:95`). Debug, release and both sanitizer logs each record 86 passes (lines 226, 230, 236 and 236 respectively). The unchanged `387a063` core benchmark covers warm refresh only. Packaging was ad hoc and simulated signing denial exited 9 (`package.log:25–27,45`). Confidence is high for pixels and source traces, limited for live operation. I ran no app, XCTest, provider or assistive session. Supported-system and distribution gates remain open.

## Round 3

**Isabella Laurent · `544ba1d` vs `4e7d451` · 88/100, up 8. Block release. VERIFICATION INCOMPLETE.** The comparison now reads correctly in both units. Three specific gaps remain below the board’s 95-point threshold.

| Same criteria | R2 → R3 /20 | Evidence and deductions |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 17 → 17 | Clear search and grouping. Both `many` views still fit two complete cards versus three originally. |
| Typography, contrast and polish | 17 → 19 | Footer and pace tick now clear the sampled targets. Display checks remain. |
| Accurate quota, pace, time and account identity | 16 → 18 | In both appearances Work/Personal fills measure 119/258 of 331 px in Remaining and 212/73 in Used. Ticks reverse too, resolving my ranking objection. Future readings now dim, though “Last reading · Just now” can still misstate clock skew (`AccountCardView.swift:35,123–127`, `PaceCalculator.swift:81–82`). |
| First connection, deliberate selection and recovery | 16 → 18 | Isolated drafts, preview cancellation and pause/resume across restart have supporting tests (`windows.log:6–47`, `debug.log:59`). Provider handoff remains unrun. |
| Native interaction, feedback, keyboard and motion | 14 → 16 | Detached controls distinguish missing, zero and full in both units. Two privacy AXPress calls returned false despite correct state changes (`controls.log:19–48,115–119`). |

| ID | Verdict | Evidence and next check |
| --- | --- | --- |
| ST-30 | Verified | Converted embedded profiles to sRGB and sampled strongest glyph against local background in candidate and final `many`. Light/dark footer rose from 4.38/5.72 to 6.92/13.18. Final Checked measured 4.93/10.81, warning 7.15/13.67 and reset 4.76/10.78. Weekly tick against its new outline measured 7.23/13.98. |
| ST-31 | Verified | Removal requires named confirmation with local consequences and default Cancel (`SettingsView.swift:49–61,151–199`). Hosted inline confirmation preserved both duplicates on Return and Cancel, removed only row two on confirmation and rejected a stale callback (`controls.log:120–132`). |
| ST-43 | Partial | Severity now differs at 72% and 72.1% used. Missing buckets split the graph (`ReviewBoundaryTests.swift:58–70`). The hour-apart fixture exposes dates and endpoints alone (`ax.log:105–108`). Add gap counts to visible and accessible summaries and compare with continuous history. |
| ST-44 | Partial | Pin/Unpin and simple duplicates pass (`ax.log:132–134`, `ReviewBoundaryTests.swift:73–82`). Source trace with Codex “Work”, Claude “Work” and Codex “Codex · Work” yields two identical Pin commands. Check final titles for collisions and reuse them in pinned Settings (`QuotaPresentation.swift:76–95`, `AccountCardView.swift:79`, `SettingsView.swift:229`). |
| ST-53 | Partial | Source trace with trends off clears Personal. In private Preview, Muse still expands to a divider. Its sole credit note is hidden. Gate disclosure on visible fields (`UsageMonitorEngine.swift:736–743`, `AccountCardView.swift:21–23,165–215`). |

I inspected all 26 final renders, candidate comparisons, changed sources, tests and supplied verdict logs. Logs record 134 passes per configuration, 40 dashboard checks, 50 controls and 40 simulated window checks plus a rejected misroute. Warm refresh improved while construction and reopening slowed (`Performance/final`). Ad hoc and relative packaging checks cover local builds only. I ran no app or tests. Mandatory live checks remain for the status item, keyboard, modal Escape/close and focus, VoiceOver, Increase Contrast, Reduce Motion, provider journeys, supported systems and distribution.

## Round 4

**Isabella Laurent · `544ba1d` → `2ced119` · 17 + 19 + 19 + 18 + 17 = 90/100 (+2). Block release. VERIFICATION INCOMPLETE.** All five original cases pass within the scope below. Two adjacent interaction problems remain.

| Same criterion | R3 → R4 /20 | Judgment |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 17 → 17 | Both 398 × 580 dashboards still show two complete cards. |
| Typography, contrast and polish | 19 → 19 | Measurements held. Increased contrast on a display remains untested. |
| Accurate quota, pace, time and account identity | 18 → 19 | Both modes retain correct fill ranking. A reading 61 seconds ahead now says “Check your clock” (`close/debug.log:364`). Paused editors remain ambiguous. |
| First connection, deliberate selection and recovery | 18 → 18 | Simulated partial scans preserve deliberate choices and reject late results (`windows.log:33–49`). Retry feedback still needs work. |
| Native interaction, feedback, keyboard and motion | 16 → 17 | Hosted trend and disclosure checks pass. Two privacy AXPress calls still return false despite changing state (`controls.log:116–119`). |

| ID | Verdict | Independent recheck against `Evidence/close` |
| --- | --- | --- |
| ST-30 | Verified | Repeated profile-corrected pixel sampling in both `many` renders. Light/dark reset measured 4.76/10.78, warning 7.15/13.67, footer 6.92/13.18 and weekly tick 7.23/13.98. |
| ST-31 | Verified | Hosted confirmation preserved duplicates on Return and Cancel, removed only row two and rejected a stale callback (`controls.log:120–132`). |
| ST-43 | Verified | Continuous, one-break and two-break trends retain endpoints and expose the correct accessibility value. Breaks also appear in text (`disclosure.log:41–86`). |
| ST-44 | Verified | Three active collision cases produce distinct Pin commands, correct UUIDs and matching pinned Settings. Pin changes the headline and exposes Unpin (`disclosure.log:88–102`, `ax.log:133–135`). |
| ST-53 | Verified | With trends off, private Muse has a static heading. Public Muse expands to its contributor note (`disclosure.log:21–40`). |

### Additional findings from source, without live interaction

- **P2 · Retry during a rate limit.** In private mode a 429 becomes “Couldn’t refresh.” Retry stays enabled while the engine skips requests until the deadline (`AccountCardView.swift:136–165`, `UsageMonitorEngine.swift:314–325,447–450`, `debug.log:247`). Show a privacy-safe retry time, disable Retry and test reactivation after expiry.
- **P3 · Paused editor titles.** Pause two Codex accounts and open both editors in private mode. Both titles resolve to “Edit Account · Codex” because only active profiles receive numbers (`SettingsView.swift:175–181`, `StatusBarController.swift:336`, `UsageMonitorEngine.swift:760–762,774–776`). Give paused editors distinct row identifiers and test window switching. Routing still uses UUIDs.

I inspected all 26 renders and matched all nine disclosure input hashes. The qualification failures involved a legacy verification fixture and a missing descendant marker. Both revised cases passed (`debug.log:57,184`), with 155 passes per configuration. The paired 48-account full-history median refresh rose 1.9%, construction 15.1% (`Performance/close`). These measure the engine. I ran no app or XCTest. Live keyboard, modal focus and cancellation, VoiceOver, motion, status item, provider journeys, supported systems and distribution remain separate gates. Assistive access was unavailable (`assistive.log`).

## Round 5

**Isabella Laurent · `2ced119` → `9332820` · 17 + 19 + 19 + 19 + 17 = 91/100 (+1). Block release. VERIFICATION INCOMPLETE.** The original waits and paused titles improved. Two related failures remain reproducible.

| Same criterion | R4 → R5 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 17 → 17 | Both `many` renders still fit two full cards. The long failure label truncates without obscuring Retry. |
| Typography, contrast and polish | 19 → 19 | Repeated profile-corrected sampling gave light/dark ratios of 4.76/10.78 for reset and 6.92/13.18 for the footer. |
| Accurate quota, pace, time and account identity | 19 → 19 | Work/Personal fills remain 119/258 px in Remaining and 212/73 in Used. Editor identity can still be ambiguous. |
| First connection, deliberate selection and recovery | 18 → 19 | Welcome offers Add, Find and reversible Preview. Hosted discovery starts unchecked, preserves one choice across reorder, clears a missing choice and imports only the confirmed account (`finish/ax.log:24–42`, `discovery.log:16–95`). |
| Native interaction, feedback, keyboard and motion | 17 → 17 | Retry timing improved. Idle feedback and draft recovery still fail below. Two privacy presses returned false despite changing state (`controls.log:116–119`). |

| ID | Verdict | Evidence and correction |
| --- | --- | --- |
| ST-60 | Open | Hosted Retry and Refresh blocked early presses and reactivated after expiry in public and private cases (37/37, `finish/retry.log:18–120`). My simulated waits kept Grok’s 23% used, allowed a sibling poll and suppressed early requests. Let a throttled edit on A expire without a saved reading, then throttle B. Pruning A’s wait removes its only dashboard entry. The card returns to “Checking usage…” with the engine idle. Distinguish idle from in-flight per account and retain Retry (`UsageMonitorEngine.swift:503–507,790–798`, `AccountCardView.swift:77–81`). |
| ST-61 | Open | Reorder and paused private rows now yield distinct titles (`finish/windows.log:55–71`). With two Codex editors open, enter Preview, enable privacy in Display and exit Preview. Both remain “Edit Account · Codex” until raised. Public active “Work · Paused · Row 1” also collides with paused “Work” in row one. Resolve final titles across saved editor IDs independently of sample profiles (`StatusBarController.swift:89–92,328–345`, `UsageMonitorEngine.swift:784–786,811–814`). |

**Draft recovery.** Reordering alone invalidated my previously valid rename. The form compares the entire profile including sort order, disables Save and recommends reopening. Reopening returns the same invalid draft. Preserve edits across order-only changes and keep conflict protection for substantive changes (`AddEditAccountSheet.swift:32–37,167–169`, `StatusBarController.swift:345`).

I reviewed 26 offscreen renders and matched 39 logged inputs. Prior ST-30, ST-31, ST-43, ST-44 and ST-53 results hold. I ran isolated Swift simulations with the candidate core, extracted logic, mock probes and window doubles. Supplied logs record 172 tests per configuration and at most 2.7% slower paired engine refresh versus R4 (`Performance/finish/comparison.log`). I ran no app or XCTest. Live keyboard, focus, VoiceOver, motion, status item, provider journeys, supported systems and distribution remain unverified.

## Round 6

**Isabella Laurent · `9332820` → `efd775d` · 17 + 19 + 20 + 19 + 18 = 93/100 (+2). Block release. VERIFICATION INCOMPLETE.** All three assigned cases passed offline. The score remains below the board’s 95-point threshold.

| Same criterion | R5 → R6 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 17 → 17 | The 398 × 580 dashboard still fits two full cards. Two-line Settings deadlines leave Pause and Edit visible in the light fixture. |
| Typography, contrast and polish | 19 → 19 | Profile-corrected light/dark reset contrast remains 4.76/10.78 and footer 6.92/13.18. The six supplemental wait and expiry captures cover light only. |
| Accurate quota, pace, time and account identity | 19 → 20 | Editor titles stay distinct. Only actual readings receive dates. Work/Personal fills remain 119/258 px in Remaining and 212/73 in Used across both appearances. |
| First connection, deliberate selection and recovery | 19 → 19 | Empty launch left profiles unchanged. Hosted discovery persisted only the confirmed choice (`r6/first-use.log`, `discovery.log:90–95`). Live handoff remains unrun. |
| Native interaction, feedback, keyboard and motion | 17 → 18 | Retry and draft recovery now pass. Two privacy AXPress calls still returned false despite changing state (`controls.log:119–122`). |

| ID | Verdict | Independent verification |
| --- | --- | --- |
| ST-60 | Verified | I crossed two deadlines in both privacy modes with and without a saved reading. After B’s wait began, A retained Retry or its 18% reading. B stayed blocked, a sibling refreshed and both accounts resumed when due. The waits preserved cached values and check time. Hosted results confirm button timing and Settings feedback (`r6/retry.log:37–122`, `controls.log:135–146`). |
| ST-61 | Verified | Five simulated editors retained unique titles through reorder, both privacy transitions in Preview, exit, pause and removal, including a literal paused-row label. Reopening and cancellation targeted the correct UUID. Window doubles also preserved both dirty drafts (`r6/windows.log:72–89`). |
| ST-68 | Verified | All 17 isolated save cases passed. Moving before save, during verification or during a mock credential write preserved the rename, ID and new order after reopening. Concurrent rename, credential change, deletion, replacement and pause blocked stale saves. Denial and cancellation left no unwanted write (`AccountProfile.swift:92–96`, `AccountConnection.swift:45–53,93–130`). |

I inspected 26 dashboard and form renders plus six Controls and Retry captures, and matched 42 logged inputs. ST-30 contrast, ST-31 hosted confirmation, ST-43 gap text, ST-44 pin labels and ST-53 preview disclosure retain their prior scope. I used the candidate core, extracted view logic, temporary stores and test doubles. Supplied logs record 182 passes per configuration. I ran no app or XCTest. Live keyboard, focus, VoiceOver, motion, increased contrast, menu bar, providers, Keychain, supported systems and distribution remain separate gates.

## Round 7

**Isabella Laurent · `efd775d` → `4c8e2c8` · 17 + 19 + 20 + 19 + 18 = 93/100 (unchanged). Block release. VERIFICATION INCOMPLETE.** All three corrections passed offline. They preserve the accuracy score and clarify recovery. Compact density and live interaction remain below the 95-point gate.

| Same criterion | R6 → R7 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 17 → 17 | Two complete cards fit at 398 × 580. Long Settings names truncate in the middle while the deadline, Pause, Edit and menu stay visible. |
| Typography, contrast and polish | 19 → 19 | I remeasured light/dark reset contrast at 4.76/10.78 and footer contrast at 6.92/13.18 in the 12-account captures. |
| Accurate quota, pace, time and account identity | 20 → 20 | The age now survives a wait. Work and Personal still read 36% and 78% left or 64% and 22% used, with corresponding fills. |
| First connection, deliberate selection and recovery | 19 → 19 | The prerequisite and retry destination are clear. A missing helper still leaves an inapplicable instruction. |
| Native interaction, feedback, keyboard and motion | 18 → 18 | Copy feedback passed in isolation. Two privacy AXPress results remain false despite state changes (`r7/controls.log:119–122`). |

| ID | Verdict | Independent verification |
| --- | --- | --- |
| ST-70 | Verified | In both privacy modes, visible and accessible $7.50 balances showed no age at 2,099 or 2,100 seconds and showed 35m or 1h at 2,101 or 3,600 seconds. Expiry cleared the deadline and preserved freshness. Empty controls never gained an age. Private cards hid the name and note. Supplied retry checks rose from 67/71 to 71/71 (`Evidence/Retry/ax15/`). |
| ST-72 | Verified | In both modes, two failed mock edits showed the exact deadline. At expiry the saved 18% row returned to Tracking. The empty row’s visible text and accessibility help changed from the former “Retry now” to “Retry in dashboard”. The dashboard rejected early presses in `r7/retry.log:40–46,94–100`. |
| ST-73 | Verified | “Requires Python 3” precedes Copy Command visually and in the accessibility tree in both appearances. Default and custom folders retained the previous-command advice. Eight deliberate presses produced correctly quoted `python3` arguments and “Copied” using a memory buffer. A blank custom path disabled copying. The packaged helper matched the tracked script. |

**P4 polish.** Without the helper, both appearances correctly direct users to the bundle and omit Copy Command. The footer still says “Copy the helper command”. Show that step only when the helper is present (`AddEditAccountSheet.swift:123–125,249–251,264–265`).

I inspected 26 Round 7 renders, five AX-15 images and 38 independent offscreen captures with synthetic stores, simulated Claude selection, inert resources and test doubles. ST-30 contrast, ST-31 confirmation, ST-43 gaps, ST-44 pin labels, ST-53 preview, ST-60 waits, ST-61 titles and ST-68 reorder retain their prior offline scope. Supplied logs record 188 passes per configuration. I ran no app or XCTest. Live keyboard, focus, VoiceOver, motion, increased contrast, menu bar, clipboard, provider and Keychain journeys, supported systems and distribution remain unverified.

## Round 8

**Isabella Laurent · `4c8e2c8` → `306b2da` · 18 + 19 + 20 + 19 + 18 = 94/100 (+1). Block release. VERIFICATION INCOMPLETE.** The balance now fits on first display. The role threshold is 95.

| Same criterion | R7 → R8 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 17 → 18 | All 44 single-account views fit at zero initial scroll, including loading, empty, failed and two-window controls. The 12-account dashboard still fits two full cards. |
| Typography, contrast and polish | 19 → 19 | Light/dark reset contrast measured 4.76/10.78 and footer 6.92/13.18. The custom-folder form still requires scrolling to see the full pin row. |
| Accurate quota, pace, time and account identity | 20 → 20 | Four deadlines elapsed. Retry enabled, the date cleared and age, amount and privacy held. |
| First connection, deliberate selection and recovery | 19 → 19 | The missing-helper instruction is fixed. Live handoff remains untested. |
| Native interaction, feedback, keyboard and motion | 18 → 18 | Search, disclosure and copy feedback worked offscreen. Both privacy AXPress warnings persist (`r8/controls.log:119–122`). |

| ID | Verdict | Independent verification |
| --- | --- | --- |
| ST-75 | Verified | All 16 full-dashboard balance cases passed across light/dark and public/private. Fresh, waiting, stale and stale with wait fit in 110, 155, 142 and 170 points respectively. The combined case previously overflowed by 51 points. Now its 161 points show $7.50, age and deadline together (`CreditLayout/before.log`, `r8/credit.log`). |
| ST-73 | Verified | R7’s optional guidance fix passed all 24 Add, Edit and legacy form states. Without the helper, users see the bundle and existing export paths. With it, Python 3 and previous-command advice remain. An empty folder disabled Copy. Ten simulated copies returned correctly quoted arguments and “Copied” (`AddEditAccountSheet.swift:233–270`). |

Six exact-zero scroll assertions missed after interaction. Repeating with captures showed up to one point after collapse and the 10-point top inset after clearing search. No content was lost. I reached row 12 in all four combinations.

I used the matching debug core, synthetic stores, offscreen SwiftUI, simulated Claude selection and a clipboard double. I reviewed 26 supplied renders. ST-30/31/43/44/53/60/61/68/70/72 retain R7’s offline scope. Supplied logs record 198 passes per configuration. I ran no app or XCTest. Live keyboard, focus, VoiceOver, motion, increased contrast, menu bar, clipboard, providers, Keychain, supported systems and distribution remain unverified.

## Round 9

**Isabella Laurent · `306b2da` → `7e5526a` · 18 + 19 + 20 + 19 + 18 = 94/100 (unchanged). Block release. VERIFICATION INCOMPLETE.** No visual regression found. The role threshold is 95.

| Same criterion | R8 → R9 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 18 → 18 | I compared all 26 render pairs. Sizes held, 16 matched pixel for pixel and the other ten differed only around times, countdowns and trend marks. Two complete cards still fit at 398 × 580. |
| Typography, contrast and polish | 19 → 19 | Light/dark reset contrast measured 4.76/10.78 and footer 6.92/13.18. The custom-folder pin row still requires scrolling in Add. |
| Accurate quota, pace, time and account identity | 20 → 20 | The headline and card agreed on 59% left after recovery. The chart showed 41% used. |
| First connection, deliberate selection and recovery | 19 → 19 | In both appearances Add and Find invoked separate callbacks. Preview showed six samples. Expanding a trend, exiting and reopening left no accounts, cache or history files. |
| Native interaction, feedback, keyboard and motion | 18 → 18 | Filtering and disclosure worked offscreen. Two privacy AXPress warnings persist (`r9/controls.log:119–122`). |

| ID | Verdict | Independent UX checks only |
| --- | --- | --- |
| ST-75 | Verified | All 16 correctly paired balance views fit at initial offset zero. Age, wait and $7.50 occupied 161 of 170 points. Three collapses left offsets below 0.19 points. All four search clears skipped the 10-point inset. The complete first card remained visible. |
| ST-73 | Verified | All eight Claude editor checks passed across both folders, appearances and resource states. Only the bundled-helper simulation offered Copy and Python 3 guidance. |
| ST-46 | Verified | Untagged Codex readings from automatic and custom folders stayed hidden through offline restart. Paused rows waited for resume. Mock success started a fresh 41% series. |
| ST-76 | Verified | With matching source evidence, missing, empty and intact caches retained 33% and 62% through failure. Refresh appended 41%. Chart endpoints, disk and two reopens agreed. |

The upgrade guidance matches these simulations. **P4** · `README.md:23` could mention automatic checks at launch and ⌘R for all enabled accounts to avoid suggesting one refresh per row.

ST-30/31/43/44/53/60/61/68/70/72 retain R8’s offline scope. I used the matching debug core, isolated stores and offscreen views. Supplied final logs record 204 passes per configuration. I ran no app or XCTest. Live keyboard, focus, VoiceOver, motion, increased contrast, menu bar, clipboard, providers, Keychain, supported systems and distribution remain unverified.

## Round 10

**Isabella Laurent · `7e5526a` → `0579243` · 94 → 88/100 (−6). Block release. VERIFICATION INCOMPLETE.** One cache loss after upgrade can put another account’s usage on the chart. The role threshold is 95.

| Same criterion | R9 → R10 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 18 → 18 | I inspected all 26 renders against R9. Dimensions held. Sixteen matched exactly. Only clocks, countdowns and trend marks changed. |
| Typography, contrast and polish | 19 → 19 | R9’s reset and footer contrast carry forward. The custom-folder pin row still requires scrolling in Add. |
| Accurate quota, pace, time and account identity | 20 → 15 | B’s 59% left was correct. The chart and its accessible description attributed A’s first reading to B. |
| First connection, deliberate selection and recovery | 19 → 18 | Both appearances passed separate Add and Find callbacks, six-account preview, trend disclosure, exit and clean reopen with no account or reading files. Upgrade instructions misdirect returning users. |
| Native interaction, feedback, keyboard and motion | 18 → 18 | Search and disclosure worked offscreen. Both privacy AXPress warnings remain (`r10/controls.log:119–122`). |

| ID | Verdict | Independent offscreen simulations |
| --- | --- | --- |
| ST-46 | Open | **P1** · Give a Codex profile with no saved identifier an untagged snapshot and trend at 11%. Poll A at 33%, stop, remove only the cache, then poll B at 41% in the same folder (simulated gap of 1,300 seconds). After two reopens B showed **33% → 41%** in light and dark. Automatic and custom folders failed. Keeping the cache or starting clean correctly rejected B. Unverified history restored alone stayed hidden. |
| ST-76 | Verified | Disk and chart agreed on 33% → 41% after two reopens in seven same-account cases. These covered intact, missing and empty caches plus delayed repair of a damaged cache by clearing or removing it before or after stop. |
| ST-75 | Verified | All 16 balance views fit at initial offset zero. Age, wait and $7.50 used 161 of 170 points. One collapse left 0.125 points. All four search clears skipped the 10-point inset without clipping content. |
| ST-73 | Verified | Eight Claude editor checks passed across folders, appearances and helper availability. Only the bundled simulation offered Copy and Python 3 guidance. |

**ST-46 correction** · `UsageMonitorEngine.swift:260–266,581–608` flags the old series for replacement, skips binding A and fingerprints the empty identifier. I confirmed that fingerprint on disk. Bind the newly observed owner independently of discarding old history. Require the second poll to reject B even after cache loss. Repeat with a source-only R9 series, which also failed.

**P3** · `README.md:23` directs users to edit after switching accounts. Saving the same folder preserves the identifier and a changed folder with another email is rejected (`AccountSetupDraft.swift:190–197`, `AccountConnection.swift:94–111`). Advise signing back into the original account or adding a separate account with its own folder. The three-file restore guidance is clear.

ST-30/31/43/44/53/60/61/68/70/72 retain R9’s offline scope. I froze the matching debug core and used isolated stores, mock polls and offscreen SwiftUI. Supplied logs record 210 passes per configuration. I ran no app or XCTest. Live keyboard, focus, VoiceOver, motion, increased contrast, menu bar, clipboard, providers, Keychain, supported systems and distribution remain unverified.

## Round 11

**Isabella Laurent · `0579243` → `1f4a040` · 88 → 90/100 (+2). Block release. VERIFICATION INCOMPLETE.** The upgrade no longer mixed accounts. Two recovery paths still overstated remaining quota. The role threshold is 95.

| Same criterion | R10 → R11 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 18 → 18 | I compared 26 render pairs. Eighteen matched exactly. Only times, countdowns and chart marks changed. |
| Typography, contrast and polish | 19 → 19 | R10 contrast and the custom-folder pin scrolling limitation carry forward. |
| Accurate quota, pace, time and account identity | 15 → 16 | Ownership recovered. A conflicting reading can still turn a red 9% warning into a green 89% bar. |
| First connection, deliberate selection and recovery | 18 → 19 | Both appearances passed separate Add and Find callbacks, six-account preview, expansion, exit and clean reopen. No account or reading files remained. |
| Native interaction, feedback, keyboard and motion | 18 → 18 | Disclosure worked offscreen. Two privacy AXPress warnings persist (`r11/controls.log:119–122`). |

| ID | Verdict | Independent UX evidence |
| --- | --- | --- |
| ST-46 | Verified | All 48 upgrade and control cases passed across automatic and custom Codex folders, Muse and Cockpit. Even after repeated cache loss or key reuse, B was rejected. Returning as A restored 33% → 41% across two reopens. |
| CX24 | Verified | `README.md:23` now directs users to restore Work or add Personal in a separate folder. This matches the rejection and recovery observed. |
| ST-74 | Open | **P1** · Poll Claude at 33%, then 91%. Simulate a missing or stale export or remove the cache. Replay 11% at the last timestamp or one second earlier. After two reopens the card reported 89% left and its chart and accessible description ended at 91% used. Uninterrupted ties kept 9% left. One second newer updated both correctly. |
| ST-69 | Partial | Renaming Studio to Work preserved its pin and sibling. After an interrupted export the pinned headline read 89% and Tightest selected Other at 24%. Both controls chose Work at 9%. |
| ST-76 | Partial | All 24 tests preserved the expected 20-minute intervals. In two cases, stopping after a 91% poll with damaged cache, then restoring only the older cache, left a 55% snapshot alongside the 91% sample. Both appearances showed 45% left before refresh. Repair before stop showed 9%. Fresh 92% polls restored 8% left. |

**Correction** · `UsageMonitorEngine.swift:228–229,288–298,542–546,610–615` guards against older snapshots only while a current one exists. Compare both restored and incoming snapshots with the latest verified sample. Withhold conflicting quota until a newer check. Test both headline modes before and after restart.

I recreated R10’s simulations with the matching debug core, isolated stores, mock polls and offscreen SwiftUI. ST-30/31/43/44/53/60/61/68/70/72/73/75 and the seven earlier ST-76 controls retain R10’s offline scope. Supplied logs record 213 passes per configuration. I ran no app or XCTest. Live keyboard, focus, VoiceOver, motion, increased contrast, menu bar, clipboard, providers, Keychain, supported systems and distribution remain unverified.

## Round 12

**Isabella Laurent · `1f4a040` → `c5bc2be` · 90 → 92/100 (+2). Block release. VERIFICATION INCOMPLETE.** The R11 quota errors are fixed. Recovery messages still misidentify two problems. The role threshold is 95.

| Same criterion | R11 → R12 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 18 → 18 | Of 26 render pairs, 18 matched exactly. Only times and chart marks changed. One setup notice requires scrolling. |
| Typography, contrast and polish | 19 → 19 | R11 contrast and the custom-folder pin limitation carry forward. |
| Accurate quota, pace, time and account identity | 16 → 19 | Conflicting readings no longer inflate quota. Muse temporarily misreports subscription status. |
| First connection, deliberate selection and recovery | 19 → 18 | Add, Find, six-account preview, expansion, exit and clean reopen passed in both appearances. Private Claude guidance misdirects users. |
| Native interaction, feedback, keyboard and motion | 18 → 18 | Retry and Edit Connection each passed four offscreen checks. Two privacy AXPress warnings persist (`r12/controls.log:119–122`). |

| ID | Verdict | Independent UX simulations |
| --- | --- | --- |
| ST-74 | Partial | Older and tied Claude exports after interruption preserved the 91% trend and withheld the conflicting 89% left. An intact tie kept 9% left. “Use Claude Code, then refresh” led to 7% left after Retry with 93% used. Missing-file guidance remains misleading. |
| ST-69 | Verified | Across 18 two-account cases, Work retained its rename and pin. While unavailable, Pinned withheld quota and Tightest chose Other at 24%. With an intact tie both chose Work at 9%. |
| ST-46 | Verified | All 48 prior cases and 24 legacy Cockpit Org cases passed. A cached Work email rejected Personal. Without email evidence the new user started a separate trend. |
| ST-76 | Partial | All 24 overlap, 27 replay and six repeated-outage cases preserved the expected intervals through two reopens before and after refresh. The middle 33% survived between 12% and 91%. Muse copy still fails. |

**P2 · Muse** · Restore a 55% cache after a 91% reading during cache damage. While the next poll ran, both appearances showed “no active Muse Code subscription” and Settings said “Inactive plan”, identical to the inactive control. A fresh reading restored 8% left. Give conflicting readings a distinct waiting state (`UsageMonitorEngine.swift:406–415`, `QuotaPresentation.swift:4–9`, `SettingsView.swift:224`).

**P3 · Claude** · A missing local export produced “Sign-in required” in private mode. Public instructions occupied 149 points in a 110-point viewport. Scrolling revealed the folder advice. Use “Check the Claude Code helper and folder” in both modes (`ClaudeProbe.swift:28–30`, `AccountCardView.swift:176–179`, `PopoverDashboardView.swift:158–169`).

I used the matching debug core, isolated stores, simulated polls, offscreen SwiftUI and a login-service stub. ST-30/31/43/44/53/60/61/68/70/72/73/75 and CX24 retain R11’s offline scope. Supplied logs record 218 passes per configuration. I ran no app or XCTest. Live keyboard, focus, VoiceOver, motion, increased contrast, menu bar, clipboard, providers, Keychain, supported systems and distribution remain unverified.

## Round 13

**Isabella Laurent · `c5bc2be` → `0f08842` · 92 → 91/100 (−1). Block release. VERIFICATION INCOMPLETE.** A same-second conflict can still replace a red 9% warning with a green 89% bar.

| Same criterion | R12 → R13 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 18 → 19 | Helper guidance and Edit Connection now fit together. |
| Typography, contrast and polish | 19 → 19 | All 26 render sizes held. Expired usage is gray and labeled “Awaiting update”. |
| Accurate quota, pace, time and account identity | 19 → 16 | The conflict below changes both quota and account selection. |
| First connection, deliberate selection and recovery | 18 → 19 | Add, Find, six-account preview, exit and clean reopen passed in both appearances. |
| Native interaction, feedback, keyboard and motion | 18 → 18 | My DashboardAX rerun passed 40/40 including expired reading and Retry. Two separate privacy AXPress warnings persist. |

| ID | Verdict | Independent offscreen evidence |
| --- | --- | --- |
| ST-79 | Verified | 40 weekly checks passed. After the 80% fast window expired, first read, unchanged Retry, invalid-export recovery and two restarts kept 68% left and one 32% sample. |
| ST-74 | Open | **P1** · All 18 standard replay cases passed. Equal window percentages exposed a further failure. |
| ST-69 | Partial | The rename and pin persisted. The conflict switched Tightest from Work at 9% to Other at 24%. |
| ST-76 | Verified | Restoring 55% against a newer 91% sample withheld quota through two opens. Refresh restored 8% left. |
| ST-80 | Verified | Muse Settings changed from “Check failed” to “Tracking”. Only the inactive control showed “Inactive plan”. |
| ST-81 | Verified | Four missing-file cases gave helper and folder advice. Settings said “Check setup”. |

First read a Claude export after the five-hour reset with both windows at 91% used. Lose the cache or read an invalid export. Replay the same capture and resets with weekly usage changed to 11%. Pinned showed 89% left through two reopens. The intact control kept 9%. A different expired percentage blocked the conflict. `UsageMonitorEngine.swift:410–416,701–702` infers the saved window from its percentage. Record which window supplied the point and withhold ambiguous conflicts until a newer reading.

### V2 extension

| Extra challenge | Result in light and dark |
| --- | --- |
| Public missing export | Pass. Only nine points of padding scrolled. |
| Private missing export | Pass. No name, path or sign-in instruction. |
| Muse Retry | Pass. Four presses restored 7% left through two reopens. |
| Active weekly quota | Pass. Display switched from 68% left to 32% used. Settings returned to Pinned. |
| Long name | Pass. Middle truncation preserved Work on the card. The full accessible name disappeared in private mode. |
| Setup | Pass. Edit selected the right profile. Only the helper fixture offered Copy and Python 3 guidance. Cancel preserved profile bytes. |

I used the matching debug core, synthetic local exports, mock Muse responses and a login-service stub. R12’s unaffected offline checks carry forward. Live keyboard, VoiceOver, motion, increased contrast, menu bar, clipboard, providers, Keychain, supported systems and distribution remain unverified. Supplied logs show 221 passes per configuration after the separate CLI interruption. I ran no app or XCTest.

## Round 14

**Isabella Laurent · `0f08842` → `86c73a2` · 91 → 91/100 (0). Block release. VERIFICATION INCOMPLETE.** The original CX29 replay passes. Changing only a reset time can still turn a red 9% warning into 89% left.

| Same criterion | R13 → R14 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 19 → 19 | Retry and the conflict message fit together in light and dark. |
| Typography, contrast and polish | 19 → 19 | Gray expired rows remain distinct from live balances. |
| Accurate quota, pace, time and account identity | 16 → 16 | Percentage conflicts are caught. A reset conflict still changes the headline and selected account. |
| First connection, deliberate selection and recovery | 19 → 19 | Edit targeted the right account. Retry restored the active tier and quota. |
| Native interaction, feedback, keyboard and motion | 18 → 18 | Offscreen presses worked. Two privacy AXPress warnings remain in `r14/controls.log`. |

| ID | Verdict | Independent offscreen evidence |
| --- | --- | --- |
| ST-74 | Partial | CX29 now withholds 91/91 → 91/11 after cache loss or an invalid export. All 18 standard cases passed. The reset variant below remains open. |
| ST-69 | Partial | Intact Pinned and Tightest kept Work at 9%. The reset variant changed Pinned to 89% and Tightest to Other at 24%. |
| ST-79 | Verified | 40/40 weekly checks passed. Waiting for the original reset with identical export bytes correctly switched 9% to 89% through two reopens in both modes. |
| ST-80 | Partial | Older and tied inactive caches gave “Check failed”. Only the newer control showed “Inactive plan”. Eight Retry presses restored 7% through two reopens. A stale tier remained visible before Retry. |

**P1 · Reset conflict.** Capture Work at time T with 91% used over five hours and 11% weekly. At T+120s, lose the cache or read a missing or invalid export. Replay T changing only the five-hour reset from T+1800s to T+60s. All six interrupted cases accepted the switch through two reopens. History stayed at 24% → 91% used. Unchanged replays retained 9% left and a newer 93% reading restored 7% left. `UsageMonitorEngine.swift:395–397,424–425` compares amounts alone. Compare each window’s original reset too. Withhold a disputed balance until a newer capture while allowing genuine expiry.

**P2 · Stale Muse tier.** Restore an inactive Starter cache seven seconds older than an active Pro reading. Both public cards showed Starter alongside the conflict warning over two reopens. Private mode hid it. Retry restored Pro and Settings showed Tracking. Clear the disputed plan name when suppressing usage in `UsageMonitorEngine.swift:437–445`. The subtitle reads it directly in `AccountCardView.swift:152–158`.

### V2 extension

| Extra challenge | Result in light and dark |
| --- | --- |
| Public missing export | Pass. Helper and folder advice fit beside Edit Connection. |
| Private missing export | Pass. Name and path stayed hidden. |
| Muse Retry | Pass. Four active-cache conflicts recovered to 7% through two reopens. |
| Active weekly quota | Pass. 68% left switched to 32% used. Settings showed Pinned. |
| Long name | Pass. Work remained legible on the card. Private mode hid the full accessible name. |
| Setup | Pass. The inert helper fixture exposed Copy Command and Python 3 guidance. Cancel preserved profile bytes. |

I matched the debug archive to `r14/ax.log` and used isolated exports, mock responses and a login-service stub. I read Settings labels from rendered pixels. These simulations leave live keyboard, VoiceOver, motion, contrast settings, menu bar, clipboard, providers, Keychain, platform and distribution checks pending. I ran no app or XCTest.

## Round 15

**Isabella Laurent · `86c73a2` → `8cf78de` · 91 → 95/100 (+4). UX threshold met. Release blocked pending verification.** Both Round 14 failures cleared in isolated light and dark renders, including private dashboards and Settings.

| Same criterion | R14 → R15 /20 | Evidence |
| --- | ---: | --- |
| Compact layout and hierarchy in both appearances | 19 → 19 | The conflict message fits beside Retry. The pinned warning stays above both accounts. |
| Typography, contrast and polish | 19 → 19 | Gray “Awaiting update” rows remain distinct from live weekly balances. |
| Accurate quota, pace, time and account identity | 16 → 20 | Changed resets no longer inflate the balance. Genuine expiry still advances the headline. Disputed tiers disappear. |
| First connection, deliberate selection and recovery | 19 → 19 | Edit opened the selected profile. Settings returned from Check setup to Pinned after recovery. |
| Native interaction, feedback, keyboard and motion | 18 → 18 | Offscreen presses passed. Two privacy AXPress warnings remain in `r15/controls.log`. |

| ID | Verdict | Independent offscreen evidence |
| --- | --- | --- |
| ST-74 | Verified | All six interrupted reset conflicts withheld Work through two reopens. Exact replay restored 9% and a newer reading gave 7%. All 152 legacy checks passed across peak-only and percentage histories, both reset directions and unpaired controls. Unpaired history waited for a newer capture. |
| ST-69 | Verified | Intact Pinned and Tightest retained Work at 9%. After interruption Pinned reported unavailable and Tightest selected Other at 24%. The disputed card showed no balance. |
| ST-79 | Verified | With identical export bytes, crossing the actual reset switched 9% to 89% weekly in both modes through two reopens. All 40 weekly checks passed. |
| ST-83 | Verified | Starter disappeared from both the saved conflict and public subtitle, including older error snapshots. Private cards hid identity before and after Retry. |
| ST-80 | Verified | Older and tied inactive caches showed Check failed. Only the newer control showed Inactive plan. Twelve Retry presses across these conflicts and old errors restored Pro at 7% and Tracking. Recovery survived two reopens. |

### V2 extension

| Extra challenge | Result in light and dark |
| --- | --- |
| Public missing export | Pass. Folder and helper guidance appeared beside Edit Connection. |
| Private missing export | Pass. Guidance remained without the name or path. |
| Muse Retry | Pass. Four stale active caches recovered to 7% through two reopens. |
| Active weekly quota | Pass. 68% left changed to 32% used. |
| Long name | Pass. Work remained legible on the card. Only public accessibility text retained the full name. |
| Setup | Pass. The inert helper exposed Copy Command and Python 3 guidance. Cancel preserved profile bytes. |

I matched the debug archive to `r15/ax.log`, used synthetic exports, mock Muse responses and a login-service stub, and read Settings labels from pixels. The supplied first AX run failed 11/40 with mismatched capture times. The revised fixture tested mismatches separately and passed 44/44. I ran no app or XCTest. **VERIFICATION INCOMPLETE.** Live keyboard, VoiceOver, motion, increased contrast, menu bar, clipboard, providers, Keychain, platform and distribution checks remain pending.
