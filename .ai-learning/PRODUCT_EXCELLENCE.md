# ShadowTracker · ShadowCode Product Excellence Score

**Hypothesis** — Users can identify which quota is tight, change which account the gauge follows and recover from a failed check without losing their place or another account’s data.

Original 3dea6f5 through 8cf78de on Apple silicon, macOS 27.3.1, Swift 6.4. [Reports and receipts](../Shadowfetch-Review/16-REGRESSION-REPORT.md). Hosted views, disposable profiles and simulated providers. Prospective action counts begin in the open gauge. No human participant timing, error-rate study or direct comparison with competitors was conducted. Counts exclude typing, provider approval, operating system permissions and any opening click. New and returning personas are simulations.

## Five workflows

| Task | New before | New after | Returning before | Returning after |
| --- | --- | --- | --- | --- |
| Inspect samples without connecting | Welcome could be bypassed by discovery | 1 Preview and 1 Exit, hosted AX | Sample controls could change a live pin | Settings, Preview, Exit. Verified separation at engine level |
| Select one of three profiles | Automatic import had no selection step | Find, select one, Add Selected. No app switch for local accounts | Scan could enroll all | Same 3 actions. Duplicate sources merged, separate folders retained |
| Compare and pin | Default label contradicted fill | Read tightest name and quota. Pin takes 1 action | Unavailable pin could silently switch accounts | One pin action plus named headline. Reorder and relaunch tested |
| Recover a failed check | Network failure could look like expired access | 1 Retry for a transient error. Sign In switches to the browser only when needed | Earlier reading could look current | Last reading stays dated. Attempt and observation survive restart |
| Pause or remove one account | Immediate trash action risked wrong target | Settings, Accounts, Pause. Removal uses More and confirmation | No reliable recovery on a failed removal | Restore access and Retry Cleanup in Settings. No provider cancellation |

## Evidence and points

These judgments use the workspace rubric separately from the 11-role board. Pending work earns no credit.

| Category | Cap | Before | Before evidence | After | After evidence |
| --- | ---: | ---: | --- | ---: | --- |
| Workflow efficiency | 25 | 9 | Existing menu and pin, hidden disclosure, involuntary enrollment. Reports 05 and 10 | 17 | The five paths above and Windows routing. Human timing and permission steps pending |
| Usability | 20 | 8 | Welcome and controls present but confusing error paths. Report 11 | 15 | Welcome, recovery and filtering shown in Evidence/r15/screens. Real end-to-end setup pending |
| Reliability | 15 | 4 | Original 13 tests missed record loss and stale results. Report 08 | 12 | Cleanup, staged recovery, overlap and restart fixtures. Disk exhaustion and cross-process behavior pending |
| Performance | 15 | 5 | Original matched refresh and repeated file writes | 10 | Matched refresh improved at four loads, startup and memory tradeoffs. Energy and low-end devices pending |
| Visual craftsmanship | 10 | 5 | Eight baseline renders, wrong direction and poor contrast | 8 | 26 captures, adaptive values, search and warnings. Narrow screens and focus pending |
| Distinctive value | 10 | 3 | Multiple profiles and pace at a glance. Alternative baseline not measured | 6 | Verified separate sources, pin reliability, offline and private summaries. Comparative user trials pending |
| Accessibility | 5 | 1 | Some native controls, tap-only disclosure and color reliance | 3 | Hosted controls and AX tree tested. Speech, physical focus and toggle response unresolved |

## Review record

- Engineering, failure tests and performance — 230 XCTest cases in four configurations. Matched fixture cycles at each revision are counted separately in report 16. R9 included 12 separate restoration controls. See reports 03, 05, 07 and 08.
- Product design, native fit and accessibility — see reports 06 and 09, plus Evidence/r15 and Evidence/Performance/r15. The isolated status drawing and an actual menu are separate checks.
- First use with clean settings and a returning user — four packaged smoke launches, hosted onboarding and six BoardWorkflowTests. Time to first real account is pending.
- Alternative, comparable task, source and date — [CodexBar](https://github.com/steipete/CodexBar) was a design reference for multi-provider menu usage on 27 December 2026. No comparative speed or quality claim.
- Security or data-loss blockers and distribution checks — the board release verdict applies. No release identity or notarization. See register and CISO report.
- Biggest remaining friction, discarded approach and next experiment — avoid silently importing sessions. Run five first-use and return journeys in a fresh macOS user with approved accounts, recording time, repetitions and switches. Compare the same tasks against the reference.

Rounds 7–15 keep the Round 6 scores at 35 → 71 for the workspace assessment and 64 in Crucible. The source replacement, stale pin, reconnect rollback, same-second ordering, interrupted repair and balance regressions expanded the simulated evidence within these bands. The observed full-history refresh improvement comes with higher opening and memory costs. R11 tests now cover the profile owner acquired after an upgrade, two observations at the same instant and a repair during the same history interval. Human trials, distribution, assistive use and provider testing remain pending.

In R12–15 a peak percentage could not tell us which active limit survived an interruption. Test identical percentages, independently shifted reset dates, an unchanged export as a deadline passes, and restoration from both matching and missing older snapshots. Check status text and the plan subtitle separately. The expanded review adds sixteen scenarios to the original 63. Each reviewer records additional evidence without changing the weights. The initial R15 offscreen fixture used two different times for one observation. Test the same instant for the positive path and keep the 125 ms mismatch as a separate negative control. The 307 hosted checks leave two privacy press return values pending.

The first R15 12-account run missed its original 3.991 ms limit at 9.976 ms. Other compiles, renderers and benchmarks ran in the same session. No causal attribution follows. Keep its evidence, repeat in isolation and retain the paired full-history trials in the [performance record](../Shadowfetch-Review/16-REGRESSION-REPORT.md).

## Crucible readiness

The destructive simulations cover invalid data, cancellation, delayed responses, CLI failure and denied storage. Reconstruction covers retry, restart and restoration. Acceleration has matched work and retained regressions. Refinement has render and control evidence. Certification is blocked.

| Category | Cap | Evidence credit |
|---|---:|---:|
| Reliability and stability | 25 | 17 |
| Performance and efficiency | 20 | 12 |
| Workflow and usability | 20 | 13 |
| Testing and regression protection | 15 | 12 |
| Security and data integrity | 10 | 6 |
| Distribution readiness | 5 | 1 |
| Visual quality and accessibility | 5 | 3 |

**64/100, blocked.** Partial engineering judgment only. No certification was attempted. Deductions reflect unattended endurance and cross-process faults, live provider, launch and energy gaps, incomplete user journeys, system permissions, voice feedback and missing signed distribution checks. The unperformed certification remains pending in Bookmark.

## 1.4.0 (5) candidate

Keep the 35 → 71 product judgment and provisional 64/100 Crucible score. The [new report](../Shadowfetch-Review/EVOLUTION.md) adds fault reproduction, recovery across restarts, a matched acceleration check, refinement of the primary repair action and a failed distribution gate. Developer ID is now verified locally. Gatekeeper failed and the remaining user, provider and endurance checks block certification.

Build 6 keeps the last provisional scores. Notarization, Gatekeeper and the hosted checkbox now pass. Five complete live jobs, minimum OS, physical accessibility and certification remain open. See Shadowfetch-Review/BUILD6.md.

## 1.4.0 Preview 1 (7)

The [V2 review](../Shadowfetch-Review/EVOLUTION-V2.md) follows the five Crucible passes. Carry forward the last product judgment of 71/100 before and after this preview, with the historical 35/100 starting point intact. Discovery has a keyboard route, retries are tested and public recovery succeeded. Human workflow timing, live comparison, assistive use and long-duration performance remain pending. Retain the last provisional 64/100 Crucible baseline. Current stable certification is blocked, with no replacement final score. The owner authorized public testing separately.
