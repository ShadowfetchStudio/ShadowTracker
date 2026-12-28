# 18 · Cross-examination

**Blocked · VERIFICATION INCOMPLETE** · 27 December 2026

The ten peer challenges and the [Chief’s ten objections](12-CHIEF-ADVERSARIAL-REVIEW.md#round-one-challenge) concern baseline `3dea6f5`. The [register](13-DEFECT-REGISTER.md) preserves the original ratings and reconciles severity. Decisions below use the [test sources](../Tests/ShadowTrackerTests/), the 86-test run through cleanup revision `387a063`, Settings source at `5458fe5`, and the linked, separately recorded dashboard and performance evidence. A passing fixture settles only its stated case. This synthesis leaves individual scores and independent sign-off to the reviewers.

## Peer challenges

| Challenger → finding | Decision and evidence | Remaining check |
| --- | --- | --- |
| Sterling → Hayes PE07, Hayes → Sterling CTO-05, Chen → Hayes PE07 | **ST-20, P1.** All three objections stand. Count active HTTP requests per account. `ProviderSafetyGrokTests` held billing open during stale, forced and manual triggers. Peak was one per account and two across accounts. Both billing and resets survived. | Real wake and provider behavior. Separate source duplication below. |
| Morgan → Sterling CTO-04 | **ST-08, ST-14.** Fresh credentials alone do not settle provider support. Claude now reads local status-line quota. Setup and provider fixtures rejected browser and legacy credentials before verification or storage. | Instrument restored profiles for zero credential reads, writes and network requests. Verify supported local setup end to end. |
| Lawson → Brooks REL-04/05 | **ST-05, ST-21.** Snapshot rejection alone comes too late. `KeychainHelper.updateSession` locks mutations, compares the stored payload and only updates an existing item. Delayed probe deletion passed. | Hold token renewal across removal, count post-delete writes and reopen the store. A delayed usage result exercises a different path. |
| Laurent → Bennett PRD-10 | **ST-28, P1.** Reversed bars change account choice. The [light](Evidence/candidate/demo-light.png) and [dark](Evidence/candidate/demo-dark.png) Remaining views show Personal at 78% longer than Work at 36%. `DashboardTests` covers fill and tick in both units. **ST-37** retains P2 for pace wording. | Compare the same Used pair visually in both appearances. |
| Brooks → Chen PERF-06 | **ST-22, P1.** A stalled CLI can stop later refreshes. Nonblocking reads, large dual-stream output, timeout and cancellation have coverage. A separate engine test published a fast result while another was held. | Combine an exited parent, a descendant holding stdout, a healthy account and the next timer cycle. |
| Foster → Laurent UX-01 | **ST-27/28/43.** Unavailable must differ from zero. The status item now draws a dash for missing quota and no active arc at zero. Its accessibility value follows the tooltip. | Inspect zero, full and missing in icon-only mode, both units and appearances, with VoiceOver. |
| Bennett → Laurent UX-08 | **ST-21, P1** covers unwanted work. **ST-38, P2** covers explanation. `EngineCleanupTests` held a response through pause or stop and reopened without late cache or history. The [offscreen check](Evidence/Accessibility/README.md) reached Manage Accounts. | Complete Resume from Settings after restart and verify a single refresh. |
| Mitchell → Bennett PRD-06 | **ST-26.** Pin uniqueness belongs in every save. `EngineTests` covered Add, Edit, pin changes, persisted uniqueness and no fallback on expiry. | Reorder pinned accounts, relaunch and compare the headline with the retained pin. |

## Chief’s objections to each reviewer

| Target | Resolution or outstanding risk |
| --- | --- |
| Sterling · CTO-08 | **ST-05, P0.** Last-reference deletion, restored references, a stale editor and retry after restart passed with injected storage. Real Keychain denial and recovery remain open. |
| Hayes · PE07 | **ST-06/20.** Discovery normalizes paths. Tests reject a second default folder and retain distinct siblings. Complete the tilde-to-absolute scan and count actual polls together. |
| Morgan · CISO-10 | **ST-19. Resolved for the fixture.** `DashboardTests` restored a marked error offline. Both the first engine snapshot and rewritten cache omitted the marker. |
| Lawson · QA11 | **ST-20.** The held Grok transport test above answers the concurrency objection for two synthetic accounts. |
| Laurent · UX-01 | **ST-28/43.** Foster’s objection also applies to the Chief’s unavailable-gauge case. Dashboard accessibility results cannot establish status-item speech. |
| Chen · PERF-01 | **ST-06. Correction accepted.** Baseline discovery preceded status-item creation. Polling followed it. The candidate removes automatic discovery. [Matched timings](Evidence/Performance/README.md) cover construction, refresh and reopening. Time first usable menu and first request separately. |
| Brooks · REL-05 | **ST-05/12/21.** In the sign-in fixture, deletion during save left no profile or reading and every staged write had a matching removal. Repeat through restart with the authorization window. |
| Foster · AX-04 | **ST-31.** Settings now includes the row number in both the spoken row label and removal confirmation, with Cancel as default. Verify spoken identification, cancellation and focus return with duplicate rows. |
| Bennett · PRD-10 | **ST-37/43.** The Antigravity parser test leaves duration unknown when only reset time exists. This removes the inferred duration switch. Add paired observations on opposite sides of six hours to check spoken and visual warnings. |
| Mitchell · CX08/13 | **ST-27/33/43.** “Checked” records an attempt. Retained readings preserve their earlier observation time. Compare both timestamps after wholly failed and mixed batches, including restart. |

## Release decision

The single-flush gate makes ST-32 P1. The 12-account write-count fixture and matched reopening checks support the correction. ST-29 and ST-30 retain P1 because hidden actions and low contrast can prevent recovery. Document role weights before aggregation. The [release criteria](01-PROJECT-OVERVIEW.md#acceptance-criteria-across-rounds) still require independent retests, live keyboard and VoiceOver checks, provider journeys, supported systems, installation and rollback, identity signing and notarization.

## Subsequent disputes and retests

The board compared separate reproductions with controlled fixtures. A pass for the narrower path stands in its original round. The [register](13-DEFECT-REGISTER.md) keeps the broader defect open wherever a reviewer could reproduce it.

| Challenge | Resolution and boundary |
|---|---|
| Can pinned windows or paused editors share the same displayed name if UUID routing is correct? | Accessibility and UX rejected this. R4 routed correctly but stale labels could still misidentify a dirty draft. In R5 both reviewers reproduced a Preview privacy collision. [R6 window tests](Evidence/r6/windows.log) separately exercise title uniqueness, routing, data preservation and deliberate mutations. A [save after reorder](Evidence/r6/debug.log) tests persistence with a real profile store. Desktop focus and speech remain open. |
| Does an otherwise current quota establish ownership after storage repair? | The chair’s initial controls and the CTO's saved-email test passed. QA and reliability reproduced conflicting data under an imported account with no email. R5 still failed for credits without percentages and a denied identity write. The signed-in identity now binds independently of chart creation. The [recovery suite](../Tests/ShadowTrackerTests/ReadingRecoveryTests.swift) crosses restoration with stop, reopens, temporary metadata, repair and next poll. This does not qualify arbitrary combinations of physical storage failures. |
| Does matching an email identify a Cockpit account? | The chair’s cross-organization case shows the limitation. Require the selected key as well. The CISO found that exact equality of an entire tag then discarded a valid point when only domain capitalization differed. Two tests against the earlier code generated [nine failed assertions](Evidence/r6/owner-before.log). Preserve the provider and opaque selector exactly, and compare emails consistently with verified sign-in. |
| Can cleanup resolution be inferred from a cleared journal? | Reliability's 24 cases passed outside Preview. QA and the chair reproduced stale file advice inside Preview. With a held sibling, normal work queued for saving was mistaken for a failure. Separate recovery of the saved live maps and separate failed-write bookkeeping answer both observations. |
| Is a successful 429 retry test enough for the support and accessibility findings? | Support proved a 503 wait was skipped, then that repeat verification mislabeled it. Product and accessibility saw Settings report checking while the app was idle. UX identified an expired card losing Retry on a subsequent edit. Verify timing, independent sibling behavior, feedback and retained readings separately in [provider tests](../Tests/ShadowTrackerTests/ProviderRetryTests.swift), [card checks](Evidence/r6/retry.log) and [Settings checks](Evidence/r6/controls.log). |
| Does one slow refresh imply the performance threshold failed? | R5's short render sample exceeded the threshold. A [balanced repeat](Evidence/Performance/repeat.log) and the [matched R5 comparisons](Evidence/Performance/finish/README.md) did not reproduce it. Keep the outlier, measured startup and memory costs, and separate field measurement requirements. |
| Are local signing, Keychain mocks or synthetic account flows enough for release? | No. The CISO’s objection remains. Functional denials and rollback tests do not identify the actual Keychain implementation or prove access protections on a signed build. A local ad hoc signature exercises bundle assembly only. See [required platform checks](19-REMAINING-IMPROVEMENTS.md). |

## Round 6 challenges examined on 4c8e2c8

| Claim challenged | Evidence used and resolution |
|---|---|
| Stable row identity plus provider suffices when a restore reuses an ID. | Six reviewers found failures. Victoria also reopened while the account list was missing. The [earlier ownership logic](Evidence/r7/source-before.log) failed in that case and when a folder changed. Require source agreement as well, keep unresolved identity through a failed poll, and replace the history and cache before dropping a conflict guard. X187–188 cover the reopened state. |
| A merge preserving independent repairs at save time also protects the next edit. | Alexander reproduced a subsequent pin reversing that repair. X183–186 compare the actual file before and after a stale pin, edit and deletion and include positive controls with legacy normalization. A stale writer must reopen. |
| A visible pause deadline is enough to judge a remaining credit balance. | Amelia’s two balances of different age became indistinguishable. [Ten card variants](Evidence/Retry/ax15/README.md) now separate the 2,100 and 2,101 second cases and confirm both readings stay visible. The same tests check expiry. |
| Repeated empty draft clearing explains the slow full-history refresh. | Marcus measured extra notifications. A causal link to timing has not been shown. Keep the initial miss and the [repeated measurements](Evidence/Performance/r6/recheck/README.md) separately. Judge the notification change by a direct count and retention of the wait action. |
| Help in a README resolves first-time confusion. | Sophia’s two observations apply at the point of action. The [revised Settings](Evidence/r7/controls.log) names the dashboard and the [helper form](Evidence/Retry/ax15/claude.png) names Python 3. Setup with actual provider tools is still unverified. |

## Round 7 challenges examined on 306b2da

| Disagreement | Evidence and resolution |
|---|---|
| ST-46 passed most new source changes. Could it close? | No. Victoria and Rebecca passed the listed source replacements. Alexander repeated them **after** the pending record cleared. Nathan left just a sibling in the restored cache. Evelyn changed files while keeping the same Cockpit key. Catherine reused an email across folders with a pre-fingerprint record. These are different conditions. X195–198 plus independent reproductions are required. |
| ST-69 protects every rejected transaction. | All metadata checks passed. A rejected or accepted source change could still revert a newer sibling’s readings. Several reviewers called this P1 for misleading quotas. Catherine, Victoria and Sophia demonstrated actual loss on disk, so the register identifies a distinct P0 ST-74. X189–194 check the actual files, pending writes and two reopens. |
| Passing isolated card and helper tests proves that the dashboard is usable. | Sophia’s full viewport clipped the amount and Isabella found the copy instruction when the button was unavailable. [Viewport checks](Evidence/CreditLayout/README.md) cover the surrounding scroll area. The [helper checks](Evidence/Helper/README.md) exercise resource presence independently of the folder choice. These checks do not establish live focus or large-text layouts. |

## Round 8 challenges examined on 7e5526a

| Claim | Counterexample and resolution |
|---|---|
| A successful reconnect retest closes ST-74 and its linked metadata check. | Rebecca’s controls passed on the reconnect itself. Victoria, Evelyn, Charlotte and Catherine then refreshed in the older session. The [additional stale writer tests](Evidence/r9/baseline-final.log) also caught stop and expiry. Poll and expiration commits now check disk state. X199–202 and a separate retest are required for closure. |
| A folder fingerprint fixes upgrades from older versions. | Newly written records passed while real older records continued to cross folders. The editor’s selector and email do not identify the parent file. R9 requires local source evidence, including for auto-detected data. Explicit legacy controls continue to check diagnostic redaction, expiry, conflicting selectors and duplicate entries. |
| Withholding every unpaired series is safe. | Charlotte and Evelyn each found loss of an intact matching trend after a missing snapshot. [X203 and X204](Evidence/r9/source-before.log) distinguish independently identified history from an unverified legacy series. Confirm source identity before reusing a trend. Retain ambiguous older entries unseen during failed checks. |
| The first measured improvement resolves refresh cost. | [Repeated measurements](Evidence/Performance/r8/README.md) reversed the first result. The candidate must be compared with the original and the last two revisions using the same source-bound fixtures. Reopening, memory and refresh time are separate metrics. |

## Round 9 challenges examined on 0579243

| Claim | Evidence and response |
|---|---|
| The R9 polling fix makes every later write safe. | Successful multi-engine controls did not cover two observations from the same second. Nathan recovered the older value and Sophia saw the pin reverse after reconnecting its sibling. [X206–207](Evidence/r10/stale-before.log) reproduced both defects. R10 restores fractions before comparing observations and discards late older polls. An explicit edit is tested separately. |
| Matching folder and cache establish ownership of a trend. | Charlotte restored only the earlier history file. Amelia saw cross-account percentages in the expanded chart and its accessible value. Evelyn and Alexander repeated the problem with a changed email, changed provider or missing stored identifier. X209–210 require independent identity and source evidence. X205 covers the first-response failure path after adding identity binding. |
| Missing or empty cache tests cover delayed repairs. | QA and the chair damaged a cache, recorded a live success, then repaired with an empty file. Results differed from repairing before that poll. X208 separates ordinary series evidence from observations made during a repair. |
| Timing improved on every workload. | Only pooled median refresh passed across the tagged workloads. Individual misses and increases in reopen time and peak memory were retained in the [R9 report](Evidence/Performance/r9/README.md). Neither elapsed app launch nor battery life follows from these timings. |

## Round 10 challenges examined on 1f4a040

| Earlier claim | Finding and resolution |
|---|---|
| Precise subsecond observations resolve every ordering dispute. | Two legitimate Claude exports can have exactly the same second. Charlotte and Sophia reproduced contradictory chart and headline values. The older and later second controls passed. X211 now checks committed data through restarts at all three times. |
| A fresh local success always binds an unnamed account. | Victoria and Alexander restored unmarked data before the first success. The identity remained blank on the replacement path. Evelyn showed a separate Cockpit selector could outlast the identity. X212 covers the second cache loss and preserves selector and verified email as separate checks. |
| Correct delayed repair for observations in adjacent intervals also covers two observations in one interval. | Amelia’s chart disappeared when the overwritten point had carried ownership of the preceding series. The same failure affected the chair’s cases. X213 requires retention for a matching owner, and isolation of switched and unmarked series. |
| Editing the existing connection lets the customer replace the bound account. | Sophia’s attempt left the original account selected. Adding the same folder again was blocked as a duplicate. The README now explains restoring the original sign-in or using a separate folder for a second account. |
| A more complex history serializer is justified. | R10 passed pooled refresh limits with reported misses and cost increases. An exploratory, unshipped storage prototype showed small and variable changes. The local candidate keeps the current serialization behavior. Additional optimization requires profiling the actual bottleneck. |

## Round 11 objections tested against c5bc2be

| Claim examined | Resolution |
|---|---|
| Passing the uninterrupted equal-time check resolves ST-74 and ST-69. | Sophia and Charlotte interrupted the export first. The chair confirmed the contradiction through two restarts. X218 removes or invalidates the cache before the conflicting check and requires a newer check to resume. |
| The original overlap fix protects every interval. | Nathan showed a second outage lost the middle interval. Charlotte and Victoria lost later captures on earlier replays. X214–216 repeat both repairs, reverse the order of file restoration and change owners. |
| A correct first check on an updated build establishes continuity on upgrade. | Evelyn, Nathan and Alexander found a development writer that left only the organization in the profile. X217 distinguishes a matching cached email, a key by itself and no cache. A first confirmed email alone cannot claim another person’s trend. |
| The 218 passing methods cover expired windows. | A separate fixture and the hosted accessibility check both failed outside the suite. The higher short limit had reset, leaving a valid weekly reading. Release evidence remains open for this case. |
| The original full-depth timing could be counted despite the skew. | Three original-build stores used a timestamp different from the observation time across two comparisons. Both trials remain excluded from R11 timing claims. |

## Additional challenges from R12 through R15

These are resolutions of independently recorded objections. They distinguish different user-visible consequences of the same storage decision.

| Objection and counterevidence | Resolution |
|---|---|
| The peak identifies the reading. Product and QA recovered an older export with two identical amounts. The chair found a conflict after a missing file. | A peak cannot identify the weekly limit. R14 persisted both values. X225 covers the original counterexample. |
| R14 passed its reset scenario. Engineering, accessibility and design found opposite results from shifting only the reset date. | The earlier fixture changed the file to simulate elapsed time. That validated a contradictory replay. R15 distinguishes actual time passing from a changed deadline in [Edges](Evidence/V2/Edges.swift) and X226. Genuine clock crossings remain required. |
| Support could recover with a newer export. Product and the CTO showed that upgrade followed by an unchanged check could leave the next tied replay unprotected. | Backfill from a validated paired snapshot on open. A peak alone cannot supply per-window evidence. X227 checks paired upgrade, X228 requires a new capture when unpaired, X229 checks fractional precision. |
| Reliability and product verified Muse activity. Design saw the obsolete subscription name while the error correctly asked for a retry. | Both observations can hold. Keep ST-80 about activity distinct from ST-83 about the tier. X223 and X230 include old cache rows and a genuinely newer inactive status. |
| Faster isolated encoding establishes a full performance pass. | [R14](Evidence/Performance/r14/README.md) improved 48 × 144 encoding by 13.36% in the pooled experiment. At 12 × 24 full refresh increased 10.35% over R7. Marcus independently measured 10.22%. Keep the original budget and all the trials. |
| An empty CLI marker establishes a forced shutdown. | No signal log from the failed run establishes that cause. Repetition and instrumentation passed on other runs. Preserve the [failed assertion](Evidence/r13/cli-interruption.log) and capture the signal trace on recurrence. |
| Missing a warning while visually testing a quota would be harmless. | The wrong menu value reached the accessibility tree through two restarts. Test the visible card, menu choice, trend, accessible value and recovery separately. A hosted pass leaves VoiceOver pending. |
