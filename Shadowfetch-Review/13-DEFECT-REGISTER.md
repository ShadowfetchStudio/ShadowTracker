# 13 · ShadowTracker defect register

## 1.4.0 (6) · VERIFICATION INCOMPLETE

[Build 6 gate review](BUILD6.md) supersedes the historical release status below. Apple notarization, Gatekeeper, both hosted privacy presses and a paused-profile upgrade and rollback passed. ST-74, ST-77 and ST-83 passed their isolated rechecks. The release remains blocked by live qualification, endurance and a fresh board decision.

## Earlier evidence

**Blocked · VERIFICATION INCOMPLETE**
Baseline `3dea6f52e15929b12e6a5cce02ea5dd8dd383955` · v1.3.0 (4) · 27 December 2026

The [project overview](01-PROJECT-OVERVIEW.md) defines the five jobs and release gates. Across 11 initial reviews, 130 original findings map to 44 independently testable defects. A report ID can recur where one finding describes separate failure paths. Related observations share an ID when one correction and verification procedure cover them. The first source listed is the primary report. CISO-01 through CISO-14 correspond to the numbered items in report 04.

| Priority | Baseline count | Decision |
| --- | ---: | --- |
| P0 | 5 | Data loss or unusable application. Protect recoverable state first. |
| P1 | 28 | Major workflow failure, incorrect result or violated release gate. |
| P2 | 11 | Moderate disruption or misleading feedback. |
| P3 | 0 | No confirmed minor-only defect in this round. |

Severity follows the demonstrated consequence of each failure. Partial deletion is P0 because a successful secret deletion can irreversibly break a retained profile. The 12-save batch is P1 because it directly violates the single-flush gate. Direction, contrast and disclosure follow the major ratings in UX or accessibility. Secondary symptoms split from more severe findings retain their own severity.

Baseline evidence consists of frozen-source traces with simulated inputs unless an entry cites a render or executed simulation. File references use unique basenames in the original checkout. The [baseline renders](Evidence/baseline/) support appearance observations only. No incident involving real credentials, actual customer data loss, live service result or assistive-technology session is inferred. Provider policy and protocol references for ST-13, ST-14, ST-16, ST-18 and ST-42 are in the [CISO report](04-CISO-REVIEW.md).

## Source reports

| Report prefix | Reviewer | Original findings |
| --- | --- | ---: |
| [CTO](02-CTO-REVIEW.md) | Victoria Sterling | 10 |
| [PE](03-PRINCIPAL-ENGINEER-REVIEW.md) | Alexander Hayes | 13 |
| [CISO](04-CISO-REVIEW.md) | Evelyn Morgan | 14 |
| [QA](05-QA-REVIEW.md) | Rebecca Lawson | 18 |
| [UX](06-UX-UI-REVIEW.md) | Isabella Laurent | 10 |
| [PERF](07-PERFORMANCE-REVIEW.md) | Marcus Chen | 6 |
| [REL](08-RELIABILITY-REVIEW.md) | Nathan Brooks | 11 |
| [AX](09-ACCESSIBILITY-REVIEW.md) | Amelia Foster | 8 |
| [PRD](10-PRODUCT-REVIEW.md) | Charlotte Bennett | 12 |
| [CX](11-CUSTOMER-SUPPORT-REVIEW.md) | Sophia Mitchell | 13 |
| [CB](12-CHIEF-ADVERSARIAL-REVIEW.md) | Catherine Blackwood | 15 |

## Implementation and verification ledger

The first implementation entry and Round 2 (R2) results for ST-01 through ST-53 refer to `4e7d451`. Round 3 (R3) refers to `544ba1d`, Round 4 (R4) to `2ced119`, Round 5 (R5) to `9332820`, Round 6 (R6) to `efd775d`, Round 7 (R7) to `4c8e2c8`, Round 8 (R8) to `306b2da`, Round 9 (R9) to `7e5526a`, Round 10 (R10) to `0579243`, Round 11 (R11) to `1f4a040`, Round 12 (R12) to `c5bc2be`, Round 13 (R13) to `0f08842` and Round 14 (R14) to `86c73a2`. ST-01 through ST-44 began open at baseline. **Verified** applies to the assigned reviewer’s stated scope. **Partial** retains a failure or evidence gap. **Open** marks an outstanding defect. **Residual open** keeps a related failing case visible beside a scoped pass. Linked decisions retain the evidence for their own revisions. The [correction log](15-CORRECTION-LOG.md) records implementation changes separately.

| ID | Severity | Category | Implementation status | Independent verifier | Final result |
| --- | --- | --- | --- | --- | --- |
| ST-01 | P0 | Storage recovery | Protect unreadable profile files | Rebecca Lawson | [R2 Verified](05-QA-REVIEW.md#assigned-verification) · [R3 Verified](05-QA-REVIEW.md#round-3) · [R4 Verified](05-QA-REVIEW.md#round-4) |
| ST-02 | P0 | Startup reliability | Resolve duplicate IDs by newest date · R3 Isolate conflicting ties | Rebecca Lawson | [R2 Partial](05-QA-REVIEW.md#assigned-verification) · [R3 Verified](05-QA-REVIEW.md#round-3) · [R4 Verified](05-QA-REVIEW.md#round-4) |
| ST-03 | P0 | Scheduling | Bound timer conversion · R3 Normalize unsupported intervals | Rebecca Lawson | [R2 Partial](05-QA-REVIEW.md#assigned-verification) · [R3 Verified](05-QA-REVIEW.md#round-3) · [R4 Verified](05-QA-REVIEW.md#round-4) |
| ST-04 | P0 | Draft isolation | Isolate draft verification · R3 Journal staged credentials | Rebecca Lawson | [R2 Partial](05-QA-REVIEW.md#assigned-verification) · [R3 Verified](05-QA-REVIEW.md#round-3) · [R4 Verified](05-QA-REVIEW.md#round-4) |
| ST-05 | P0 | Deletion integrity | Save removal before retryable cleanup · R3 Retry staged cleanup across restart | Rebecca Lawson | [R2 Partial](05-QA-REVIEW.md#assigned-verification) · [R3 Verified](05-QA-REVIEW.md#round-3) · [R4 Verified](05-QA-REVIEW.md#round-4) |
| ST-06 | P1 | Consent | Require explicit enrollment · R4 Discard late scans | Evelyn Morgan | [R2 Verified](04-CISO-REVIEW.md#assigned-decisions) · [R3 Verified](04-CISO-REVIEW.md#round-3) · [R4 Verified](04-CISO-REVIEW.md#round-4) |
| ST-07 | P1 | Preview isolation | Separate preview state and live polls · R3 Close retained live windows · R4 Ignore results after preview entry | Evelyn Morgan | [R2 Partial](04-CISO-REVIEW.md#assigned-decisions) · [R3 Verified](04-CISO-REVIEW.md#round-3) · [R4 Verified](04-CISO-REVIEW.md#round-4) |
| ST-08 | P1 | Credential boundaries | Lock provider and check shared references · R3 Check provider-bound references · R4 Withhold unbound series | Evelyn Morgan | [R2 Partial](04-CISO-REVIEW.md#assigned-decisions) · [R3 Partial](04-CISO-REVIEW.md#round-3) · [R4 Verified](04-CISO-REVIEW.md#round-4) |
| ST-09 | P1 | Account selection | Check explicit Antigravity selectors · R3 Preserve ID-only selectors | Alexander Hayes | [R2 Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#assigned-verification) · [R3 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-3) · [R4 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) |
| ST-10 | P1 | Account selection | Use HTTP for manual Muse tokens · R4 Stop legacy file probes before launch | Alexander Hayes | [R2 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#assigned-verification) · [R3 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-3) · [R4 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) |
| ST-11 | P1 | Account setup | Validate supported setup choices · R4 Use neutral session advice | Alexander Hayes | [R2 Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#assigned-verification) · [R3 Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-3) · [R4 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) |
| ST-12 | P1 | Sign-in lifecycle | Stage one cancellable sign-in · R3 Retry failed rollback | Alexander Hayes | [R2 Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#assigned-verification) · [R3 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-3) · [R4 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) |
| ST-13 | P1 | Credential persistence | Check vault results and renewal ownership · R3 Test add, update and renewal denials | Alexander Hayes | [R2 Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#assigned-verification) · [R3 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-3) · [R4 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) |
| ST-14 | P1 | Provider support | Require local Claude usage export | Alexander Hayes | [R2 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#assigned-verification) · [R3 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-3) · [R4 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) |
| ST-15 | P1 | OAuth lifecycle | Retain one completion and bound waiting | Victoria Sterling | [R2 Verified](02-CTO-REVIEW.md#assigned-verification) · [R3 Verified](02-CTO-REVIEW.md#round-3) · [R4 Verified](02-CTO-REVIEW.md#round-4) |
| ST-16 | P1 | Callback handling | Validate state and reject duplicate fields · R3 Reject blank errors | Victoria Sterling | [R2 Partial](02-CTO-REVIEW.md#assigned-verification) · [R3 Verified](02-CTO-REVIEW.md#round-3) · [R4 Verified](02-CTO-REVIEW.md#round-4) |
| ST-17 | P1 | Authorization errors | Use CryptoKit generation · R3 Stop on preparation failure | Victoria Sterling | [R2 Partial](02-CTO-REVIEW.md#assigned-verification) · [R3 Verified](02-CTO-REVIEW.md#round-3) · [R4 Verified](02-CTO-REVIEW.md#round-4) |
| ST-18 | P1 | Permission handling | Remove Terminal handoff | Victoria Sterling | [R2 Verified](02-CTO-REVIEW.md#assigned-verification) · [R3 Verified](02-CTO-REVIEW.md#round-3) · [R4 Verified](02-CTO-REVIEW.md#round-4) |
| ST-19 | P1 | Diagnostic privacy | Redact errors and migrate legacy cache | Victoria Sterling | [R2 Verified](02-CTO-REVIEW.md#assigned-verification) · [R3 Verified](02-CTO-REVIEW.md#round-3) · [R4 Verified](02-CTO-REVIEW.md#round-4) |
| ST-20 | P1 | Request concurrency | Share saved polls and sequence Grok calls · R3 Queue drafts with saved polls | Nathan Brooks | [R2 Partial](08-RELIABILITY-REVIEW.md#assigned-verification) · [R3 Verified](08-RELIABILITY-REVIEW.md#round-3) · [R4 Verified](08-RELIABILITY-REVIEW.md#round-4) · [R5 Verified](08-RELIABILITY-REVIEW.md#round-5) |
| ST-21 | P1 | Invalidation | Cancel obsolete work and reject late readings · R3 Serialize resume through cancellation · R4 Recheck queued edits after invalidation | Marcus Chen | [R2 Partial](07-PERFORMANCE-REVIEW.md#independent-verification) · [R3 Partial](07-PERFORMANCE-REVIEW.md#round-3) · [R4 Verified](07-PERFORMANCE-REVIEW.md#round-4) · [R5 Verified](07-PERFORMANCE-REVIEW.md#round-5) |
| ST-22 | P1 | Process reliability | Drain and bound both output streams · R3 Reap the owned child · R4 Synchronize the inherited-pipe test | Marcus Chen | [R2 Partial](07-PERFORMANCE-REVIEW.md#independent-verification) · [R3 Verified](07-PERFORMANCE-REVIEW.md#round-3) · [R4 Verified](07-PERFORMANCE-REVIEW.md#round-4) · [R5 Verified](07-PERFORMANCE-REVIEW.md#round-5) |
| ST-23 | P1 | Packaging | Require signing and strict verification | Catherine Blackwood | [R2 Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#assigned-verification) · [R3 Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-3) · [R4 Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4) |
| ST-24 | P1 | Quota evidence | Remove local session estimates | Charlotte Bennett | [R2 Verified](10-PRODUCT-REVIEW.md#assigned-verification) · [R3 Verified](10-PRODUCT-REVIEW.md#round-3) · [R4 Verified](10-PRODUCT-REVIEW.md#round-4) |
| ST-25 | P1 | Provider validation | Reject empty provider responses · R3 Reject note-only credits · R4 Expire cap amounts with the window | Charlotte Bennett | [R2 Partial](10-PRODUCT-REVIEW.md#assigned-verification) · [R3 Partial](10-PRODUCT-REVIEW.md#round-3) · [R4 Verified](10-PRODUCT-REVIEW.md#round-4) |
| ST-26 | P1 | Menu identity | Normalize pins and withhold fallback · R3 Qualify duplicate labels · R4 Reuse distinct titles in Settings | Charlotte Bennett | [R2 Partial](10-PRODUCT-REVIEW.md#assigned-verification) · [R3 Verified](10-PRODUCT-REVIEW.md#round-3) · [R4 Verified](10-PRODUCT-REVIEW.md#round-4) |
| ST-27 | P1 | Freshness | Exclude expired headline readings · R3 Persist check times separately · R4 Explain future timestamps | Charlotte Bennett | [R2 Partial](10-PRODUCT-REVIEW.md#assigned-verification) · [R3 Verified](10-PRODUCT-REVIEW.md#round-3) · [R4 Verified](10-PRODUCT-REVIEW.md#round-4) |
| ST-28 | P1 | Visual accuracy | Align fill and target with selected unit · R3 Distinguish unavailable and zero | Amelia Foster | [R2 Partial](09-ACCESSIBILITY-REVIEW.md#independent-verification) · [R3 Verified](09-ACCESSIBILITY-REVIEW.md#round-3) · [R4 Verified](09-ACCESSIBILITY-REVIEW.md#round-4) |
| ST-29 | P1 | Keyboard access | Expose separate disclosure and pin buttons · R3 Name each card action | Amelia Foster | [R2 Partial](09-ACCESSIBILITY-REVIEW.md#independent-verification) · [R3 Verified](09-ACCESSIBILITY-REVIEW.md#round-3) · [R4 Verified](09-ACCESSIBILITY-REVIEW.md#round-4) |
| ST-30 | P1 | Contrast | Strengthen reading labels · R3 Strengthen footer and tick outline | Isabella Laurent | [R2 Partial](06-UX-UI-REVIEW.md#assigned-verification) · [R3 Verified](06-UX-UI-REVIEW.md#round-3) · [R4 Verified](06-UX-UI-REVIEW.md#round-4) |
| ST-31 | P1 | Removal controls | Require named removal confirmation · R3 Confirm duplicate rows inline | Isabella Laurent | [R2 Partial](06-UX-UI-REVIEW.md#assigned-verification) · [R3 Verified](06-UX-UI-REVIEW.md#round-3) · [R4 Verified](06-UX-UI-REVIEW.md#round-4) |
| ST-32 | P1 | History performance | Batch history saves at idle · R3 Flush completed Refresh All batches · R4 Flush overlapping startup, menu and import batches | Nathan Brooks | [R2 Partial](08-RELIABILITY-REVIEW.md#assigned-verification) · [R3 Partial](08-RELIABILITY-REVIEW.md#round-3) · [R4 Verified](08-RELIABILITY-REVIEW.md#round-4) · [R5 Verified](08-RELIABILITY-REVIEW.md#round-5) |
| ST-33 | P1 | Error recovery | Separate retry from reconnection · R4 Enforce 429 waits and classify CLI errors · R5 Observe explicit HTTP 503 waits · R6 Preserve neutral advice on repeat checks | Sophia Mitchell | [R2 Partial](11-CUSTOMER-SUPPORT-REVIEW.md#independent-verification) · [R3 Partial](11-CUSTOMER-SUPPORT-REVIEW.md#round-3) · [R4 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-4) · **R4 residual open** · [R5 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-5) · **R5 residual open** · Repeated verification still misstates the cause · [R6 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-6) |
| ST-34 | P2 | Idle efficiency | Suspend idle polling | Nathan Brooks | [R2 Verified](08-RELIABILITY-REVIEW.md#assigned-verification) · [R3 Verified](08-RELIABILITY-REVIEW.md#round-3) · [R4 Verified](08-RELIABILITY-REVIEW.md#round-4) · [R5 Verified](08-RELIABILITY-REVIEW.md#round-5) |
| ST-35 | P2 | Trend accuracy | Bucket samples and plot by timestamp · R3 Break across missing buckets | Charlotte Bennett | [R2 Partial](10-PRODUCT-REVIEW.md#assigned-verification) · [R3 Verified](10-PRODUCT-REVIEW.md#round-3) · [R4 Verified](10-PRODUCT-REVIEW.md#round-4) |
| ST-36 | P2 | Data retention | Expire paused histories independently · R4 Expire withheld series | Charlotte Bennett | [R2 Verified](10-PRODUCT-REVIEW.md#assigned-verification) · [R3 Verified](10-PRODUCT-REVIEW.md#round-3) · [R4 Verified](10-PRODUCT-REVIEW.md#round-4) |
| ST-37 | P2 | Pace semantics | Separate pace from remaining balance | Sophia Mitchell | [R2 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#independent-verification) · [R3 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-3) · [R4 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-4) |
| ST-38 | P2 | Dashboard state | Distinguish paused and filtered views | Sophia Mitchell | [R2 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#independent-verification) · [R3 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-3) · [R4 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-4) |
| ST-39 | P2 | Discovery feedback | Show scan outcomes and retry · R4 Warn on partial Cockpit scans · R5 Distinguish denied folders and files from missing profiles | Sophia Mitchell | [R2 Partial](11-CUSTOMER-SUPPORT-REVIEW.md#independent-verification) · [R3 Partial](11-CUSTOMER-SUPPORT-REVIEW.md#round-3) · [R4 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-4) · **R4 residual open** · [R5 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-5) |
| ST-40 | P2 | Login preferences | Offer Login Items recovery · R3 Refresh on activation | Sophia Mitchell | [R2 Partial](11-CUSTOMER-SUPPORT-REVIEW.md#independent-verification) · [R3 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-3) · [R4 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-4) |
| ST-41 | P2 | Clipboard privacy | Require explicit Copy | Victoria Sterling | [R2 Verified](02-CTO-REVIEW.md#assigned-verification) · [R3 Verified](02-CTO-REVIEW.md#round-3) · [R4 Verified](02-CTO-REVIEW.md#round-4) |
| ST-42 | P2 | Device polling | Apply cumulative five-second backoff | Victoria Sterling | [R2 Verified](02-CTO-REVIEW.md#assigned-verification) · [R3 Verified](02-CTO-REVIEW.md#round-3) · [R4 Verified](02-CTO-REVIEW.md#round-4) |
| ST-43 | P2 | Nonvisual information | Expose trend, age and warning text · R3 Differentiate warning severity · R4 Announce missing intervals | Isabella Laurent | [R2 Partial](06-UX-UI-REVIEW.md#assigned-verification) · [R3 Partial](06-UX-UI-REVIEW.md#round-3) · [R4 Verified](06-UX-UI-REVIEW.md#round-4) + [Foster](09-ACCESSIBILITY-REVIEW.md#round-4) |
| ST-44 | P2 | Control semantics | Name controls and reflect pin state · R3 Qualify duplicate action names · R4 Resolve final label collisions | Isabella Laurent | [R2 Partial](06-UX-UI-REVIEW.md#assigned-verification) · [R3 Partial](06-UX-UI-REVIEW.md#round-3) · [R4 Verified](06-UX-UI-REVIEW.md#round-4) + [Foster](09-ACCESSIBILITY-REVIEW.md#round-4) |
| ST-45 | P0 | Reading recovery | [Open in R2 · QA-R2-01](05-QA-REVIEW.md#newly-confirmed-defects) · R3 Merge recovered stores before writing | Rebecca Lawson | [R3 Verified](05-QA-REVIEW.md#round-3) · [R4 Verified](05-QA-REVIEW.md#round-4) · [R5 Verified](05-QA-REVIEW.md#round-5) · [R6 Verified](05-QA-REVIEW.md#round-6) |
| ST-46 | P1 | Restored identity | [Open in R2 · CB17](12-CHIEF-ADVERSARIAL-REVIEW.md#newly-confirmed-candidate-defects) · R3 Check cached provider and email · R4 Check restored selectors and tag new samples · R5 Save the identity observed while sampling · R6 Retain a pending owner after credit-only checks or failed profile writes · R7 Keep unresolved owners and check pending source fingerprints · R8 Bind new snapshots and series to the source · R9 Withhold older local snapshots without source evidence · R10 Bind ordinary local series to the source and observed account · R11 Save first verified owners after upgrade and bind Cockpit emails · R12 Check previous Cockpit email before binding and separate unproven owners | Catherine Blackwood | [R3 Partial](12-CHIEF-ADVERSARIAL-REVIEW.md#round-3) · [R4 Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4) · **R4 residual open** · [R5 Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-5) + [Sterling Open](02-CTO-REVIEW.md#round-5) + [Lawson Open](05-QA-REVIEW.md#round-5) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-5) · Balance-only and failed profile writes · [R6 Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-6) + [Sterling Open](02-CTO-REVIEW.md#round-6) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-6) + [Morgan Open](04-CISO-REVIEW.md#round-6) + [Lawson Open](05-QA-REVIEW.md#round-6) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-6) · Missing list or replacement folder · [R7 Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-7) + [Sterling Verified](02-CTO-REVIEW.md#round-7) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-7) + [Morgan Partial](04-CISO-REVIEW.md#round-7) + [Lawson Verified](05-QA-REVIEW.md#round-7) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-7) · Shared legacy identity, completed binding, Cockpit and missing cache rows · [R8 Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-8) + [Sterling Open](02-CTO-REVIEW.md#round-8) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-8) + [Morgan Partial](04-CISO-REVIEW.md#round-8) + [Lawson Partial](05-QA-REVIEW.md#round-8) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-8) + [Bennett Open](10-PRODUCT-REVIEW.md#round-8) · Completed older bindings with untagged caches · **R9 Open** · [Sterling Partial](02-CTO-REVIEW.md#round-9) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-9) + [Morgan Partial](04-CISO-REVIEW.md#round-9) + [Lawson Partial](05-QA-REVIEW.md#round-9) + [Laurent Verified](06-UX-UI-REVIEW.md#round-9) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-9) + [Foster Partial](09-ACCESSIBILITY-REVIEW.md#round-9) + [Bennett Partial](10-PRODUCT-REVIEW.md#round-9) + [Mitchell Partial](11-CUSTOMER-SUPPORT-REVIEW.md#round-9) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-9) · Changed owner or provider and history-only restore · **R10 Open** · [Sterling Open](02-CTO-REVIEW.md#round-10) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-10) + [Morgan Partial](04-CISO-REVIEW.md#round-10) + [Lawson Partial](05-QA-REVIEW.md#round-10) + [Laurent Open](06-UX-UI-REVIEW.md#round-10) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-10) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-10) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-10) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-10) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-10) · Upgrades without a saved owner and reused Cockpit selectors · **R11 Open** · [Sterling Verified](02-CTO-REVIEW.md#round-11) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-11) + [Morgan Partial](04-CISO-REVIEW.md#round-11) + [Lawson Verified](05-QA-REVIEW.md#round-11) + [Laurent Verified](06-UX-UI-REVIEW.md#round-11) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-11) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-11) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-11) + [Mitchell Partial](11-CUSTOMER-SUPPORT-REVIEW.md#round-11) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-11) · Prior selector-only Cockpit upgrades · **R12 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-12) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-12) + [Morgan Verified](04-CISO-REVIEW.md#round-12) + [Lawson Verified](05-QA-REVIEW.md#round-12) + [Laurent Verified](06-UX-UI-REVIEW.md#round-12) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-12) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-12) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-12) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-12) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12) · **R13 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-13) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) + [Morgan Verified](04-CISO-REVIEW.md#round-13) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-13) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) |
| ST-47 | P1 | Duplicate sources | [Open in R2 · PE17](03-PRINCIPAL-ENGINEER-REVIEW.md#newly-confirmed-cases) · R3 Normalize blank CLI aliases on entry · R4 Normalize restored executable aliases | Alexander Hayes | [R3 Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-3) · [R4 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) + [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4) · [R5 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-5) |
| ST-48 | P1 | Measurement validation | [Open in R2 · PRD-13](10-PRODUCT-REVIEW.md#newly-confirmed-defects) · R3 Validate input before conversion | Charlotte Bennett | [R3 Verified](10-PRODUCT-REVIEW.md#round-3) · [R4 Verified](10-PRODUCT-REVIEW.md#round-4) |
| ST-49 | P1 | Window routing | [Open in R2 · AX-09](09-ACCESSIBILITY-REVIEW.md#newly-confirmed-defects--source-traces) · R3 Key editors by account ID | Amelia Foster | [R3 Verified](09-ACCESSIBILITY-REVIEW.md#round-3) · [R4 Verified](09-ACCESSIBILITY-REVIEW.md#round-4) |
| ST-50 | P2 | Discovered source | [Open in R2 · CISO](04-CISO-REVIEW.md#newly-confirmed-by-source-inspection) · R3 Match the exact default folder | Evelyn Morgan | [R3 Verified](04-CISO-REVIEW.md#round-3) · [R4 Verified](04-CISO-REVIEW.md#round-4) |
| ST-51 | P2 | Subscription guidance | [Open in R2 · CX15](11-CUSTOMER-SUPPORT-REVIEW.md#newly-confirmed-defects-and-regressions) · R3 Identify inactive Muse plans | Sophia Mitchell | [R3 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-3) · [R4 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-4) |
| ST-52 | P2 | Bundle destination | [Open in R2 · CB19](12-CHIEF-ADVERSARIAL-REVIEW.md#newly-confirmed-candidate-defects) · R3 Resolve path before changing directory | Catherine Blackwood | [R3 Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-3) · [R4 Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4) |
| ST-53 | P3 | Preview disclosure | [Open in R2 · UX](06-UX-UI-REVIEW.md#newly-confirmed-defects-by-source-trace) · R3 Condition expansion on detail data · R4 Check visible credit fields | Isabella Laurent | [R3 Partial](06-UX-UI-REVIEW.md#round-3) · [R4 Verified](06-UX-UI-REVIEW.md#round-4) + [Foster](09-ACCESSIBILITY-REVIEW.md#round-4) |
| ST-54 | P0 | Upgrade history | [Open in R3 · CTO-12](02-CTO-REVIEW.md#round-3) · R4 Preserve hidden legacy trends through reconnect | Victoria Sterling | R3 Open · [R4 Verified](02-CTO-REVIEW.md#round-4) + [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4) · [R5 Verified](02-CTO-REVIEW.md#round-5) |
| ST-55 | P2 | Recovery messages | [Open in R3 · QA-R3-01](05-QA-REVIEW.md#round-3) · R4 Track reading errors separately · R5 Reload repaired files independently · R6 Reconcile saved live data during Preview | Rebecca Lawson | R3 Open · [R4 Open](05-QA-REVIEW.md#round-4) · [R5 Open](05-QA-REVIEW.md#round-5) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-5) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-5) · Preview recovery · [R6 Verified](05-QA-REVIEW.md#round-6) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-6) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-6) |
| ST-56 | P1 | Reconnection history | [Open in R4 · CISO](04-CISO-REVIEW.md#round-4) · R5 Filter tagged samples before reconnect | Evelyn Morgan | R4 Open · [R5 Verified](04-CISO-REVIEW.md#round-5) |
| ST-57 | P1 | Cockpit chart identity | [Open in R4 · CB23](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4) · R5 Bind recovery to exact Cockpit selector | Catherine Blackwood | R4 Open · [R5 Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-5) |
| ST-58 | P1 | Queued draft isolation | [Open in R4 · PERF-10](07-PERFORMANCE-REVIEW.md#round-4) · R5 Skip delayed queued refresh without recording a check | Marcus Chen | R4 Open · [R5 Verified](07-PERFORMANCE-REVIEW.md#round-5) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-5) · [R6 Verified](07-PERFORMANCE-REVIEW.md#round-6) |
| ST-59 | P1 | Reset date parsing | [Open in R4 · PRD-19](10-PRODUCT-REVIEW.md#round-4) · R5 Parse each date alias and discard malformed windows | Charlotte Bennett | R4 Open · [R5 Verified](10-PRODUCT-REVIEW.md#round-5) |
| ST-60 | P2 | Retry feedback | [Open in R4 · AX-13](09-ACCESSIBILITY-REVIEW.md#round-4) · R5 Expose transient waits and disable early actions · R6 Preserve expired retry when another account starts waiting | Amelia Foster | R4 Open · [R5 Verified](09-ACCESSIBILITY-REVIEW.md#round-5) + [Laurent Open](06-UX-UI-REVIEW.md#round-5) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-5) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-5) · **R5 residual open** · A second account wait hides the first recovery action · [R6 Verified](09-ACCESSIBILITY-REVIEW.md#round-6) + [Laurent Verified](06-UX-UI-REVIEW.md#round-6) + [Chen Verified](07-PERFORMANCE-REVIEW.md#round-6) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-6) |
| ST-61 | P2 | Editor titles | [Open in R4 · AX-12](09-ACCESSIBILITY-REVIEW.md#round-4) · R5 Refresh active editor titles and number paused rows · R6 Resolve titles for saved active, paused and removed accounts across Preview | Amelia Foster | R4 Open · [R5 Open](09-ACCESSIBILITY-REVIEW.md#round-5) + [Laurent Open](06-UX-UI-REVIEW.md#round-5) · Preview and literal name collisions · [R6 Verified](09-ACCESSIBILITY-REVIEW.md#round-6) + [Laurent Verified](06-UX-UI-REVIEW.md#round-6) |
| ST-62 | P2 | Bundle destination race | [Open in R4 · CB22](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4) · R5 Rename exclusively after signature verification | Catherine Blackwood | R4 Open · [R5 Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-5) |
| ST-63 | P3 | Reconnection instructions | [Open in R4 · PE19](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) · R5 Match empty-reference guidance to the available button | Alexander Hayes | R4 Open · [R5 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-5) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-5) |
| ST-64 | P1 | Muse cache eligibility | [Open in R4 · PE18](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) · R5 Apply Muse eligibility before admitting cache or polling | Alexander Hayes | R4 Open · [R5 Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-5) |
| ST-65 | P0 | Matching history loss | [Open in R5 · CISO](04-CISO-REVIEW.md#round-5) · R6 Compare email consistently and preserve exact selectors | Evelyn Morgan | R5 Open · [R6 Verified](04-CISO-REVIEW.md#round-6) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-6) |
| ST-66 | P2 | Wait and observation timing | [Open in R5 · AX-14](09-ACCESSIBILITY-REVIEW.md#round-5) · R6 Show wait deadlines across views and date observed data only | Amelia Foster | R5 Open · [R6 Verified](09-ACCESSIBILITY-REVIEW.md#round-6) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-6) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-6) |
| ST-67 | P2 | Storage feedback | [Open in R5 · REL-17](08-RELIABILITY-REVIEW.md#round-5) · R6 Distinguish pending and failed writes | Nathan Brooks | R5 Open · [R6 Verified](08-RELIABILITY-REVIEW.md#round-6) |
| ST-68 | P2 | Draft conflicts after reorder | [Open in R5 · UX](06-UX-UI-REVIEW.md#round-5) · R6 Allow order-only changes while guarding against conflicts | Isabella Laurent | R5 Open · [R6 Verified](06-UX-UI-REVIEW.md#round-6) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-6) |
| ST-69 | P2 | Stale account metadata | [Open in R6 · PE22](03-PRINCIPAL-ENGINEER-REVIEW.md#round-6) · R7 Reject competing profile changes after owner repair · R8 Check saved profiles before reconnecting · R9 Check saved connections before polling writes · R12 Reconcile pending observations against current files | Alexander Hayes | R6 Open · [R7 Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-7) + [Sterling Open](02-CTO-REVIEW.md#round-7) + [Lawson Partial](05-QA-REVIEW.md#round-7) + [Brooks Partial](08-RELIABILITY-REVIEW.md#round-7) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-7) · Profile checks pass. Full closure depends on ST-74 · **R8 Partial** · [Sterling Verified](02-CTO-REVIEW.md#round-8) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-8) + [Lawson Verified](05-QA-REVIEW.md#round-8) + [Brooks Partial](08-RELIABILITY-REVIEW.md#round-8) + [Blackwood Partial](12-CHIEF-ADVERSARIAL-REVIEW.md#round-8) · Pending ST-74 late-poll check · **R9 Partial** · [Sterling Verified](02-CTO-REVIEW.md#round-9) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-9) + [Lawson Verified](05-QA-REVIEW.md#round-9) + [Brooks Partial](08-RELIABILITY-REVIEW.md#round-9) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-9) · Linked to ST-74 within-second writes · **R10 Partial** · [Sterling Partial](02-CTO-REVIEW.md#round-10) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-10) + [Lawson Partial](05-QA-REVIEW.md#round-10) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-10) + [Blackwood Partial](12-CHIEF-ADVERSARIAL-REVIEW.md#round-10) · Linked to ST-74 after rejection and expiry · **R11 Partial** · [Sterling Verified](02-CTO-REVIEW.md#round-11) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-11) + [Morgan Verified](04-CISO-REVIEW.md#round-11) + [Lawson Partial](05-QA-REVIEW.md#round-11) + [Laurent Partial](06-UX-UI-REVIEW.md#round-11) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-11) + [Blackwood Partial](12-CHIEF-ADVERSARIAL-REVIEW.md#round-11) · Linked ST-74 failure after interruption · **R12 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-12) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-12) + [Morgan Verified](04-CISO-REVIEW.md#round-12) + [Lawson Partial](05-QA-REVIEW.md#round-12) + [Laurent Verified](06-UX-UI-REVIEW.md#round-12) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-12) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12) · Surviving window tracked under ST-79 · **R13 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-13) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) + [Morgan Verified](04-CISO-REVIEW.md#round-13) + [Lawson Partial](05-QA-REVIEW.md#round-13) + [Laurent Partial](06-UX-UI-REVIEW.md#round-13) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-13) + [Blackwood Partial](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) · Conflicting replay after sibling edits tracked under ST-74 · **R14 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-14) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-14) + [Morgan Verified](04-CISO-REVIEW.md#round-14) + [Lawson Partial](05-QA-REVIEW.md#round-14) + [Laurent Partial](06-UX-UI-REVIEW.md#round-14) + [Chen Partial](07-PERFORMANCE-REVIEW.md#round-14) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-14) + [Foster Partial](09-ACCESSIBILITY-REVIEW.md#round-14) + [Blackwood Partial](12-CHIEF-ADVERSARIAL-REVIEW.md#round-14) · Reset conflict linked to ST-74 |
| ST-70 | P2 | Stale balance age | [Open in R6 · AX-15](09-ACCESSIBILITY-REVIEW.md#round-6) · R7 Keep reading age alongside provider waits | Amelia Foster | R6 Open · [R7 Verified](09-ACCESSIBILITY-REVIEW.md#round-7) + [Laurent Verified](06-UX-UI-REVIEW.md#round-7) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-7) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-7) · [R8 Verified](09-ACCESSIBILITY-REVIEW.md#round-8) · [R9 Verified](09-ACCESSIBILITY-REVIEW.md#round-9) |
| ST-71 | P3 | Redundant notifications | [Open in R6 · PERF-11](07-PERFORMANCE-REVIEW.md#round-6) · R7 Skip clearing absent waits on successful checks | Marcus Chen | R6 Open · [R7 Verified](07-PERFORMANCE-REVIEW.md#round-7) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-7) · [R8 Verified](07-PERFORMANCE-REVIEW.md#round-8) · [R9 Verified](07-PERFORMANCE-REVIEW.md#round-9) · [R10 Verified](07-PERFORMANCE-REVIEW.md#round-10) · [R11 Verified](07-PERFORMANCE-REVIEW.md#round-11) · **R12 Verified** · [Chen Verified](07-PERFORMANCE-REVIEW.md#round-12) · First-binding history change tracked under ST-82 · **R13 Verified** · [Chen Verified](07-PERFORMANCE-REVIEW.md#round-13) · **R14 Verified** · [Chen Verified](07-PERFORMANCE-REVIEW.md#round-14) |
| ST-72 | P3 | Retry destination | [Open in R6 · Support](11-CUSTOMER-SUPPORT-REVIEW.md#round-6) · R7 Name the dashboard in expired retry guidance | Sophia Mitchell | R6 Open · [R7 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-7) + [Laurent Verified](06-UX-UI-REVIEW.md#round-7) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-7) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-7) · **R8 Verified** · [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-8) · **R9 Verified** · [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-9) |
| ST-73 | P3 | Claude helper prerequisite | [Open in R6 · Support](11-CUSTOMER-SUPPORT-REVIEW.md#round-6) · R7 Show the Python 3 requirement before copying · R8 Omit copy instructions without the helper | Sophia Mitchell | R6 Open · [R7 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-7) + [Laurent Verified](06-UX-UI-REVIEW.md#round-7) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-7) · **R8 Verified** · [Laurent Verified](06-UX-UI-REVIEW.md#round-8) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-8) · **R9 Verified** · [Laurent Verified](06-UX-UI-REVIEW.md#round-9) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-9) · **R10 Verified** · [Laurent Verified](06-UX-UI-REVIEW.md#round-10) |
| ST-74 | P0 | Reconnect data loss | [Open in R7 · CB24](12-CHIEF-ADVERSARIAL-REVIEW.md#round-7) · R8 Replace the intended row from current disk data and restore original bytes on failure · R9 Reconcile the latest disk revisions under the commit lock · R10 Preserve subsecond order and keep committed values on merge ties · R11 Keep a usable committed snapshot on ties · R12 Reject older and conflicting exports after interruption · R13 Compare current and expired percentages on interrupted replays · R14 Compare stored per-window usage on replay | Catherine Blackwood | R7 Open · [R8 Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-8) + [Sterling Open](02-CTO-REVIEW.md#round-8) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-8) + [Morgan Partial](04-CISO-REVIEW.md#round-8) + [Lawson Verified](05-QA-REVIEW.md#round-8) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-8) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-8) + [Mitchell Partial](11-CUSTOMER-SUPPORT-REVIEW.md#round-8) · Later refresh, stop and expiry can erase newer data · **R9 Open** · [Sterling Verified](02-CTO-REVIEW.md#round-9) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-9) + [Morgan Verified](04-CISO-REVIEW.md#round-9) + [Lawson Verified](05-QA-REVIEW.md#round-9) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-9) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-9) + [Mitchell Partial](11-CUSTOMER-SUPPORT-REVIEW.md#round-9) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-9) · REL-23 within-second writes and CX21 late export · **R10 Open** · [Sterling Open](02-CTO-REVIEW.md#round-10) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-10) + [Morgan Partial](04-CISO-REVIEW.md#round-10) + [Lawson Partial](05-QA-REVIEW.md#round-10) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-10) + [Bennett Partial](10-PRODUCT-REVIEW.md#round-10) + [Mitchell Partial](11-CUSTOMER-SUPPORT-REVIEW.md#round-10) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-10) · P1 residual on tied exports · **R11 Open** · [Sterling Open](02-CTO-REVIEW.md#round-11) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-11) + [Morgan Verified](04-CISO-REVIEW.md#round-11) + [Lawson Partial](05-QA-REVIEW.md#round-11) + [Laurent Open](06-UX-UI-REVIEW.md#round-11) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-11) + [Bennett Partial](10-PRODUCT-REVIEW.md#round-11) + [Mitchell Partial](11-CUSTOMER-SUPPORT-REVIEW.md#round-11) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-11) · P1 interrupted export and stale restore · **R12 Verified** · [Sterling Partial](02-CTO-REVIEW.md#round-12) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-12) + [Morgan Partial](04-CISO-REVIEW.md#round-12) + [Lawson Partial](05-QA-REVIEW.md#round-12) + [Laurent Partial](06-UX-UI-REVIEW.md#round-12) + [Brooks Partial](08-RELIABILITY-REVIEW.md#round-12) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-12) + [Mitchell Partial](11-CUSTOMER-SUPPORT-REVIEW.md#round-12) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12) · Reset and missing-file guidance tracked under ST-79 and ST-81 · **R13 Open** · [Sterling Partial](02-CTO-REVIEW.md#round-13) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) + [Morgan Partial](04-CISO-REVIEW.md#round-13) + [Lawson Partial](05-QA-REVIEW.md#round-13) + [Laurent Open](06-UX-UI-REVIEW.md#round-13) + [Chen Partial](07-PERFORMANCE-REVIEW.md#round-13) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-13) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-13) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-13) + [Mitchell Partial](11-CUSTOMER-SUPPORT-REVIEW.md#round-13) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) · P1 changed weekly reading on a tie · CTO-28, QA-R13-01, PERF-14 and CX29 · **R14 Open** · [Sterling Partial](02-CTO-REVIEW.md#round-14) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-14) + [Morgan Partial](04-CISO-REVIEW.md#round-14) + [Lawson Partial](05-QA-REVIEW.md#round-14) + [Laurent Partial](06-UX-UI-REVIEW.md#round-14) + [Chen Partial](07-PERFORMANCE-REVIEW.md#round-14) + [Brooks Partial](08-RELIABILITY-REVIEW.md#round-14) + [Foster Partial](09-ACCESSIBILITY-REVIEW.md#round-14) + [Bennett Partial](10-PRODUCT-REVIEW.md#round-14) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-14) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-14) · Current P1 reset-only conflicts and R13 peak-only upgrades |
| ST-75 | P3 | Hidden balance | [Open in R7 · CX20](11-CUSTOMER-SUPPORT-REVIEW.md#round-7) · R8 Allow room for age and wait notices | Sophia Mitchell | R7 Open · [R8 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-8) + [Laurent Verified](06-UX-UI-REVIEW.md#round-8) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-8) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-8) · **R9 Verified** · [Laurent Verified](06-UX-UI-REVIEW.md#round-9) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-9) · **R10 Verified** · [Laurent Verified](06-UX-UI-REVIEW.md#round-10) |
| ST-76 | P0 | Missing-cache history loss | [Open in R8 · PRD-24](10-PRODUCT-REVIEW.md#round-8) · R9 Recover matching local series without a snapshot · R10 Verify the ordinary series separately from recovery points · R11 Preserve the preceding series marker on overlap · R12 Merge by interval and preserve later committed captures | Charlotte Bennett | R8 Open · **R9 Open** · [Sterling Partial](02-CTO-REVIEW.md#round-9) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-9) + [Morgan Partial](04-CISO-REVIEW.md#round-9) + [Lawson Partial](05-QA-REVIEW.md#round-9) + [Laurent Verified](06-UX-UI-REVIEW.md#round-9) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-9) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-9) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-9) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-9) · Delayed repair after successful poll · **R10 Open** · [Sterling Open](02-CTO-REVIEW.md#round-10) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-10) + [Morgan Verified](04-CISO-REVIEW.md#round-10) + [Lawson Partial](05-QA-REVIEW.md#round-10) + [Laurent Verified](06-UX-UI-REVIEW.md#round-10) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-10) + [Foster Open](09-ACCESSIBILITY-REVIEW.md#round-10) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-10) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-10) · Overlapping intervals after delayed repair · **R11 Open** · [Sterling Open](02-CTO-REVIEW.md#round-11) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-11) + [Morgan Verified](04-CISO-REVIEW.md#round-11) + [Lawson Verified](05-QA-REVIEW.md#round-11) + [Laurent Partial](06-UX-UI-REVIEW.md#round-11) + [Brooks Open](08-RELIABILITY-REVIEW.md#round-11) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-11) + [Bennett Partial](10-PRODUCT-REVIEW.md#round-11) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-11) · Older captures or repeated cache outages · **R12 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-12) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-12) + [Morgan Verified](04-CISO-REVIEW.md#round-12) + [Lawson Verified](05-QA-REVIEW.md#round-12) + [Laurent Partial](06-UX-UI-REVIEW.md#round-12) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-12) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-12) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-12) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12) · Muse status tracked under ST-80 · **R13 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-13) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) + [Morgan Verified](04-CISO-REVIEW.md#round-13) + [Laurent Verified](06-UX-UI-REVIEW.md#round-13) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-13) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) · **R14 Verified** · [Brooks Verified](08-RELIABILITY-REVIEW.md#round-14) |
| ST-77 | P2 | Refresh budget regression | [Open in R8 · PERF-12](07-PERFORMANCE-REVIEW.md#round-8) · R9 Reuse source fingerprints during refresh · R14 Encode usage history directly | Marcus Chen | R8 Open · [R9 Verified](07-PERFORMANCE-REVIEW.md#round-9) + [Sterling Verified](02-CTO-REVIEW.md#round-9) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-9) · [R10 Verified](07-PERFORMANCE-REVIEW.md#round-10) · [R11 Verified](07-PERFORMANCE-REVIEW.md#round-11) · **R12 Open** · [Chen Open](07-PERFORMANCE-REVIEW.md#round-12) · Reopened against Round 7 · **R13 Open** · [Sterling Open](02-CTO-REVIEW.md#round-13) + [Chen Open](07-PERFORMANCE-REVIEW.md#round-13) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) · 48 × 24 over budget against Round 7 · **R14 Open** · [Sterling Open](02-CTO-REVIEW.md#round-14) + [Hayes Partial](03-PRINCIPAL-ENGINEER-REVIEW.md#round-14) + [Chen Partial](07-PERFORMANCE-REVIEW.md#round-14) + [Brooks Partial](08-RELIABILITY-REVIEW.md#round-14) + [Blackwood Partial](12-CHIEF-ADVERSARIAL-REVIEW.md#round-14) · 12 × 24 over budget against R7 |
| ST-78 | P2 | Account switch guidance | [Open in R10 · CX24](11-CUSTOMER-SUPPORT-REVIEW.md#round-10) + [UX](06-UX-UI-REVIEW.md#round-10) · R11 Explain sign-back-in and separate folders | Sophia Mitchell | R10 Open · [R11 Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-11) + [Laurent Verified](06-UX-UI-REVIEW.md#round-11) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-11) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-11) · **R12 Verified** · [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-12) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12) |
| ST-79 | P1 | Valid quota after a reset | [Independent Claude check](Evidence/r12/independent.log) + [Hosted Codex check](Evidence/r12/ax.log) · R13 Keep valid windows when an earlier limit expires | Independent engine reviewer, Amelia Foster and Catherine Blackwood | R12 Open · [AX-17](09-ACCESSIBILITY-REVIEW.md#round-12) + [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12) · **R13 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-13) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) + [Morgan Verified](04-CISO-REVIEW.md#round-13) + [Lawson Verified](05-QA-REVIEW.md#round-13) + [Laurent Verified](06-UX-UI-REVIEW.md#round-13) + [Chen Verified](07-PERFORMANCE-REVIEW.md#round-13) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-13) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-13) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-13) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-13) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) · **R14 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-14) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-14) + [Morgan Verified](04-CISO-REVIEW.md#round-14) + [Lawson Verified](05-QA-REVIEW.md#round-14) + [Laurent Verified](06-UX-UI-REVIEW.md#round-14) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-14) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-14) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-14) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-14) |
| ST-80 | P2 | False inactive Muse plan | [CX28](11-CUSTOMER-SUPPORT-REVIEW.md#round-12) + [UX](06-UX-UI-REVIEW.md#round-12) · R13 Show retry on conflicting active readings · R14 Question inactive Muse records at or before verified usage | Sophia Mitchell and Isabella Laurent | R12 Open · **R13 Partial** · [Sterling Verified](02-CTO-REVIEW.md#round-13) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) + [Morgan Verified](04-CISO-REVIEW.md#round-13) + [Lawson Verified](05-QA-REVIEW.md#round-13) + [Laurent Verified](06-UX-UI-REVIEW.md#round-13) + [Chen Verified](07-PERFORMANCE-REVIEW.md#round-13) + [Brooks Partial](08-RELIABILITY-REVIEW.md#round-13) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-13) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-13) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-13) + [Blackwood Partial](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) · P1 stale inactivity after reactivation or upgrade · REL-33 and chair · **R14 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-14) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-14) + [Morgan Verified](04-CISO-REVIEW.md#round-14) + [Lawson Verified](05-QA-REVIEW.md#round-14) + [Laurent Partial](06-UX-UI-REVIEW.md#round-14) + [Chen Verified](07-PERFORMANCE-REVIEW.md#round-14) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-14) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-14) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-14) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-14) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-14) · Stale tier text tracked under ST-83 |
| ST-81 | P3 | Local Claude setup advice | [UX](06-UX-UI-REVIEW.md#round-12) · R13 Name the helper and folder in both privacy modes | Isabella Laurent and Amelia Foster | R12 Open · **R13 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-13) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) + [Morgan Verified](04-CISO-REVIEW.md#round-13) + [Lawson Verified](05-QA-REVIEW.md#round-13) + [Laurent Verified](06-UX-UI-REVIEW.md#round-13) + [Chen Verified](07-PERFORMANCE-REVIEW.md#round-13) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-13) + [Foster Verified](09-ACCESSIBILITY-REVIEW.md#round-13) + [Bennett Verified](10-PRODUCT-REVIEW.md#round-13) + [Mitchell Verified](11-CUSTOMER-SUPPORT-REVIEW.md#round-13) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) |
| ST-82 | P3 | Unchanged history publication | [PERF-13](07-PERFORMANCE-REVIEW.md#round-12) · R14 Avoid clearing an absent history key | Marcus Chen and Alexander Hayes | R12 Open · **R13 Open** · [Hayes Open](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) + [Blackwood Open](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) · PERF-13 confirmed on first binding · **R14 Verified** · [Sterling Verified](02-CTO-REVIEW.md#round-14) + [Hayes Verified](03-PRINCIPAL-ENGINEER-REVIEW.md#round-14) + [Morgan Verified](04-CISO-REVIEW.md#round-14) + [Chen Verified](07-PERFORMANCE-REVIEW.md#round-14) + [Brooks Verified](08-RELIABILITY-REVIEW.md#round-14) + [Blackwood Verified](12-CHIEF-ADVERSARIAL-REVIEW.md#round-14) |
| ST-83 | P2 | Stale Muse tier | [Disputed Starter subtitle](06-UX-UI-REVIEW.md#round-14) | Isabella Laurent and Amelia Foster | R14 Open |

## P0 · Data loss or unusable application

### ST-01 · Unreadable profiles can be overwritten

**Nathan Brooks** · [REL-01](08-RELIABILITY-REVIEW.md), [CTO-01](02-CTO-REVIEW.md), [PE01](03-PRINCIPAL-ENGINEER-REVIEW.md), [CISO-02](04-CISO-REVIEW.md), [QA01](05-QA-REVIEW.md), [PRD-01](10-PRODUCT-REVIEW.md), [CX01](11-CUSTOMER-SUPPORT-REVIEW.md), [CB01](12-CHIEF-ADVERSARIAL-REVIEW.md)

`ProfileStore.swift:33–49` · `UsageMonitorEngine.swift:46–52`

- **Reproduction, actual result and impact** — Start with a writable list containing one incompatible record and a discoverable account. Startup can replace the entire file with discoveries, losing even valid profiles.
- **Cause and recommended change** — A failed read or decode produces the same empty list as a clean start. Preserve the bytes, block writes to the damaged store and offer retry or recovery.
- **Verification and expected result** — Open absent, valid empty, malformed, incompatible and denied fixtures. Compare original bytes across two launches and a failed save. Recover valid profiles without import.

### ST-02 · Duplicate cache IDs prevent launch

**Alexander Hayes** · [PE03](03-PRINCIPAL-ENGINEER-REVIEW.md), [CTO-02](02-CTO-REVIEW.md), [CISO-02](04-CISO-REVIEW.md), [QA02](05-QA-REVIEW.md), [REL-02](08-RELIABILITY-REVIEW.md), [CB01](12-CHIEF-ADVERSARIAL-REVIEW.md)

`UsageHistoryStore.swift:32–39` · `UsageMonitorEngine.swift:54`

- **Reproduction, actual result and impact** — Repeat a valid account ID in the snapshot cache. The uniqueness precondition traps at every launch, before recovery controls appear.
- **Cause and recommended change** — Cache construction assumes unique keys. Reject or reconcile collisions deterministically and isolate invalid cache data without altering profiles.
- **Verification and expected result** — Load duplicate rows in both orders, including tied dates. Reopen twice and verify stable resolution or explicit isolation, intact profiles and no crash.

### ST-03 · Extreme saved intervals prevent launch

**Nathan Brooks** · [REL-02](08-RELIABILITY-REVIEW.md)

`UsageMonitorEngine.swift:82–89` · `AppSettings.swift:74–80`

- **Reproduction, actual result and impact** — Set the interval to 1e20 in an otherwise valid settings file. Starting the timer can trap on every launch.
- **Cause and recommended change** — Only the lower bound is checked before conversion to unsigned nanoseconds. Validate finite values against supported intervals before conversion and use a safe fallback.
- **Verification and expected result** — Start and restart with an extreme, zero, negative and valid interval. Confirm safe scheduling and preserve unrelated preferences.

### ST-04 · Verify changes saved credentials before Save

**Alexander Hayes** · [PE02](03-PRINCIPAL-ENGINEER-REVIEW.md), [CTO-03](02-CTO-REVIEW.md), [CISO-01](04-CISO-REVIEW.md), [QA03](05-QA-REVIEW.md), [UX-03](06-UX-UI-REVIEW.md), [PERF-05](07-PERFORMANCE-REVIEW.md), [REL-03](08-RELIABILITY-REVIEW.md), [PRD-02](10-PRODUCT-REVIEW.md), [CX02](11-CUSTOMER-SUPPORT-REVIEW.md), [CB02](12-CHIEF-ADVERSARIAL-REVIEW.md)

`AddEditAccountSheet.swift:52,258–294` · `UsageMonitorEngine.swift:196–218`

- **Reproduction, actual result and impact** — Replace a saved manual token, Verify and Cancel. A successful write can destroy the working secret even when verification fails. New cancelled drafts can leave orphan snapshots and samples.
- **Cause and recommended change** — Draft construction writes the live key. Verification saves cache, history and sometimes identity. Stage all four in memory, commit only on acceptance, restore on save failure and reconcile orphans only after a valid load.
- **Verification and expected result** — Compare isolated profile, credential, snapshot and history stores across Verify, rejection, Cancel, window close and delayed completion. Repeat with new drafts and restart. Only an accepted save may change durable state.

### ST-05 · Removal can lose or strand credentials

**Nathan Brooks** · [REL-04](08-RELIABILITY-REVIEW.md), [CTO-08](02-CTO-REVIEW.md), [PE10](03-PRINCIPAL-ENGINEER-REVIEW.md), [CISO-07](04-CISO-REVIEW.md), [QA12](05-QA-REVIEW.md), [CX11](11-CUSTOMER-SUPPORT-REVIEW.md)

`UsageMonitorEngine.swift:242–257,294–296` · `KeychainHelper.swift:56–65`

- **Reproduction, actual result and impact** — Allow secret deletion but deny the profile write. On restart the account can return without its secret. Reversing the fault can leave an unreported orphan.
- **Cause and recommended change** — Cleanup runs first, ignores errors and only handles the current source. Commit removal durably before cleanup, track pending deletions of app-owned items, including superseded keys, and expose retry.
- **Verification and expected result** — Inject failures independently at profile, cache, history and secret writes. Restart between stages. Check safe recovery, idempotent cleanup and intact external credentials.

## P1 · Major issues and incorrect results

### ST-06 · Startup and Scan enroll accounts without selection

**Marcus Chen** · [PERF-01](07-PERFORMANCE-REVIEW.md), [CTO-01](02-CTO-REVIEW.md), [PE01](03-PRINCIPAL-ENGINEER-REVIEW.md), [CISO-03](04-CISO-REVIEW.md), [QA01](05-QA-REVIEW.md), [UX-02](06-UX-UI-REVIEW.md), [REL-01](08-RELIABILITY-REVIEW.md), [PRD-03](10-PRODUCT-REVIEW.md), [CX03](11-CUSTOMER-SUPPORT-REVIEW.md), [CB03](12-CHIEF-ADVERSARIAL-REVIEW.md)

`UsageMonitorEngine.swift:46–52,65–68,109–118,285–291` · `AccountDiscovery.swift:11–59,96`

- **Reproduction, actual result and impact** — Start empty or remove the last account and restart. Main-thread discovery can read credential sources, persist candidates and begin polling. Explicit Scan also imports every match.
- **Cause and recommended change** — An empty list triggers discovery and the scan action merges immediately. Start inert, perform deliberate metadata discovery off the UI thread and save only confirmed choices.
- **Verification and expected result** — Count discovery, secret reads, saves and requests at startup and after last removal. Expect zero automatic work. Cancel a scan, then select one of two candidates and verify only that account is enrolled and polled.

### ST-07 · Sample actions reach live accounts

**Rebecca Lawson** · [QA04](05-QA-REVIEW.md), [CTO-06](02-CTO-REVIEW.md), [PE06](03-PRINCIPAL-ENGINEER-REVIEW.md), [CISO-03](04-CISO-REVIEW.md), [UX-02](06-UX-UI-REVIEW.md), [PRD-04](10-PRODUCT-REVIEW.md), [CX04](11-CUSTOMER-SUPPORT-REVIEW.md), [CB04](12-CHIEF-ADVERSARIAL-REVIEW.md)

`PopoverDashboardView.swift:285–296` · `UsageMonitorEngine.swift:144–159,259–268,285–304`

- **Reproduction, actual result and impact** — Pin a saved account, preview, then pin a sample. Real pins clear because no real ID matches. Sample Refresh can run a provider probe and Scan can import real profiles.
- **Cause and recommended change** — Preview callbacks share the live engine and accept unknown IDs. Separate fixtures, disable live actions and guard membership at dispatch and commit.
- **Verification and expected result** — Exercise Pin, Refresh, Scan, Edit and Sign In in preview. Check request counters and all live stores before and after exit, including a delayed response.

### ST-08 · Provider edits can reuse another service’s secret

**Catherine Blackwood** · [CB05](12-CHIEF-ADVERSARIAL-REVIEW.md), [CTO-04](02-CTO-REVIEW.md), [PE05](03-PRINCIPAL-ENGINEER-REVIEW.md), [CISO-04](04-CISO-REVIEW.md), [QA05a](05-QA-REVIEW.md)

`AddEditAccountSheet.swift:106–116,275–294` · `WebSessionPayload.swift:5–13,35–37` · `ClaudeProbe.swift:150–153,182–192`

- **Reproduction, actual result and impact** — Change a connected Codex manual or browser profile to another provider without reauthorizing. The next request can carry the previous provider’s credential.
- **Cause and recommended change** — Keys depend on UUID and the session lacks provider binding. Bind provider, account and source, require fresh authorization for a provider change and invalidate incompatible cache.
- **Verification and expected result** — Use distinct synthetic credentials and a recording transport. Switch providers, reload old sessions and try a blank replacement. Expect no cross-provider reads or sends and no old quota under the new identity.

### ST-09 · Antigravity substitutes another account

**Nathan Brooks** · [REL-07](08-RELIABILITY-REVIEW.md), [CTO-04](02-CTO-REVIEW.md), [PE04](03-PRINCIPAL-ENGINEER-REVIEW.md), [CISO-05](04-CISO-REVIEW.md), [QA05](05-QA-REVIEW.md), [PRD-05](10-PRODUCT-REVIEW.md), [CX05](11-CUSTOMER-SUPPORT-REVIEW.md), [CB06](12-CHIEF-ADVERSARIAL-REVIEW.md)

`AntigravityProbe.swift:48–49,75–90`

- **Reproduction, actual result and impact** — Remove selected B from a file containing A. A can supply credentials and quota under B’s profile, corrupting its decision history.
- **Cause and recommended change** — A missing selector falls back to a first entry. Require a unique exact match and stop with a reselection action on ambiguity.
- **Verification and expected result** — Exercise array and keyed fixtures with missing, duplicate and reordered identities. Check zero transport on mismatch and correct ownership of shared pools for valid B.

### ST-10 · Muse manual credentials can run the default CLI

**Rebecca Lawson** · [QA05](05-QA-REVIEW.md), [PE04](03-PRINCIPAL-ENGINEER-REVIEW.md), [CISO-05](04-CISO-REVIEW.md), [PRD-05](10-PRODUCT-REVIEW.md), [CB06](12-CHIEF-ADVERSARIAL-REVIEW.md)

`AddEditAccountSheet.swift:124–129` · `MuseProbe.swift:32–46,140–153`

- **Reproduction, actual result and impact** — Select a Muse manual token. The default CLI environment can supply another account’s data, ignoring the chosen source.
- **Cause and recommended change** — The editor offers unsupported pairs and the resolver supplies default arguments. Validate provider capabilities in both the editor and probe. Reject unsupported persisted combinations.
- **Verification and expected result** — Use a fake default CLI plus a separately configured account. Confirm unsupported sources start no process or request and explicit valid selections use only their own environment.

### ST-11 · Unsupported choices and unverified sign-in claims

**Sophia Mitchell** · [CX06](11-CUSTOMER-SUPPORT-REVIEW.md), [QA05](05-QA-REVIEW.md), [UX-03](06-UX-UI-REVIEW.md), [UX-04](06-UX-UI-REVIEW.md), [PRD-11](10-PRODUCT-REVIEW.md)

`AddEditAccountSheet.swift:54–61,124–145,209–239` · `AccountSignInView.swift:26–28,126–138` · `StatusBarController.swift:267–271,293–297`

- **Reproduction, actual result and impact** — Add with defaults, an empty token or unsupported browser mode. Two Sign In controls lead to the same handoff. Returning loses the editor and Re-Verify can say signed in despite absent credentials.
- **Cause and recommended change** — Only the label gates Save, source options ignore capabilities and the banner assumes sign-in. Validate required fields, present one supported action, preserve the draft and derive state from positive evidence.
- **Verification and expected result** — Walk each provider’s supported and unsupported paths, including blank fields, closed browser and missing credentials. Require recoverable drafts, no invalid save and no false success label.

### ST-12 · Cancellation can leave a changed OAuth connection

**Rebecca Lawson** · [QA06](05-QA-REVIEW.md)

`AccountSignInView.swift:155–169,324–349,365–385`

- **Reproduction, actual result and impact** — Cancel while usage verification is pending. New session and profile writes may already have replaced the prior connection. A separate Re-Verify task can still finish.
- **Cause and recommended change** — Persistence precedes verification and cancellation owns only one task. Stage results and bind all work to one cancellable attempt. Commit only after verification and acceptance.
- **Verification and expected result** — Delay each phase, cancel or close, then release it. Compare stores after restart and verify no late success or state change. Complete one accepted attempt and require exactly one commit.

### ST-13 · Denied writes do not reliably stop activation

**Evelyn Morgan** · [CISO-06](04-CISO-REVIEW.md), [REL-04](08-RELIABILITY-REVIEW.md), [QA03](05-QA-REVIEW.md), [QA06](05-QA-REVIEW.md)

`KeychainHelper.swift:9–25,33–65` · `AccountSignInView.swift:324–341` · `OAuthManager.swift:391–399`

- **Reproduction, actual result and impact** — Simulate denied update or renewal. The helper can attempt Add and callers can treat an unsaved credential as active, leaving a broken connection on restart.
- **Cause and recommended change** — All update errors fall through to Add, callers ignore results and the app-owned queries omit explicit data-protection selection. Add only on item-not-found, check outcomes and verify legacy migration before switching stores.
- **Verification and expected result** — Inject not-found, denial and failed add/update/renewal. Check no activation on failure and no mutation of external items. Verify protection and migration separately with disposable macOS items.

### ST-14 · Claude sign-in depends on a restricted flow

**Evelyn Morgan** · [CISO-08](04-CISO-REVIEW.md)

`OAuthManager.swift:49–53,185–220` · `AccountSignInView.swift:26–28,324–328` · `ClaudeProbe.swift:127–149,182–192`

- **Reproduction, actual result and impact** — Select Claude browser login. The app uses the CLI client with profile and inference scopes and handles the session. The CISO report cites a provider restriction on third-party use.
- **Cause and recommended change** — Capability checks offer this path and the probe can reuse CLI credentials. Withhold the flow and direct reuse absent express authorization. Use only a supported quota interface.
- **Verification and expected result** — Trace UI, discovery, restored accounts, renewal and manual sources against mocks. Require no restricted access. Record explicit provider support before enabling any such path.

### ST-15 · Early or absent callbacks leave sign-in incomplete

**Nathan Brooks** · [REL-08](08-RELIABILITY-REVIEW.md), [PE09](03-PRINCIPAL-ENGINEER-REVIEW.md), [CISO-09](04-CISO-REVIEW.md), [CB10](12-CHIEF-ADVERSARIAL-REVIEW.md)

`OAuthManager.swift:113–115,208–209` · `LoopbackCallbackServer.swift:105–139`

- **Reproduction, actual result and impact** — Complete the callback before browser opening returns. The waiter reports cancellation. Abandon the browser and the wait can continue indefinitely.
- **Cause and recommended change** — The listener drops a result when no continuation is present and lacks a wait deadline. Retain one terminal result, enforce a deadline and release resources once.
- **Verification and expected result** — Use a local fake callback before and after waiter registration, then test abandonment and cancellation races. Expect one correct outcome and a closed listener for each case.

### ST-16 · Ambiguous callbacks can crash or wrongly end sign-in

**Evelyn Morgan** · [CISO-09](04-CISO-REVIEW.md), [PE09](03-PRINCIPAL-ENGINEER-REVIEW.md), [REL-08](08-RELIABILITY-REVIEW.md), [CB10](12-CHIEF-ADVERSARIAL-REVIEW.md)

`LoopbackCallbackServer.swift:159–196,219–230`

- **Reproduction, actual result and impact** — Repeated valued query names reach a trapping dictionary initializer. An error can end the attempt and appear in browser HTML before state is checked.
- **Cause and recommended change** — Parsing assumes unique fields and handles denial first. Validate redirect, multiplicity and state before either outcome. Return fixed text.
- **Verification and expected result** — Run synthetic valid, repeated-field, malformed, wrong-state and denial cases locally. Require safe rejection, no reflected input and a valid completion only for a matching attempt.

### ST-17 · Sign-in proceeds after random generation failure

**Evelyn Morgan** · [CISO-09](04-CISO-REVIEW.md)

`PKCE.swift:15–21`

- **Reproduction, actual result and impact** — Simulate a failed system random-byte request. The function still returns a verifier and permits login to continue without successful generation.
- **Cause and recommended change** — The system status is discarded. Propagate the failure and abort the attempt before opening a browser or sending any request.
- **Verification and expected result** — Inject generator failure and assert a recoverable error with zero subsequent activity. Retest the normal path with existing functional checks.

### ST-18 · Terminal denial still switches credential source

**Evelyn Morgan** · [CISO-11](04-CISO-REVIEW.md), [QA06](05-QA-REVIEW.md)

`AccountSignInView.swift:388–424` · `Scripts/build-app.sh:32–67`

- **Reproduction, actual result and impact** — Deny automation or fail the CLI handoff. The profile still points at a new directory and the previously usable source can be displaced.
- **Cause and recommended change** — The handoff ignores errors, lacks a purpose string in the generated plist and commits before login. Prefer a supported handoff without shell text. If retained, supply required permissions and await verified success.
- **Verification and expected result** — Use failing and denied handoff doubles. Verify unchanged profile and clear recovery. If automation remains, inspect the bundle and test consent denial on a disposable system.

### ST-19 · Provider output reaches UI or persisted snapshots

**Catherine Blackwood** · [CB11](12-CHIEF-ADVERSARIAL-REVIEW.md), [CISO-10](04-CISO-REVIEW.md), [REL-11](08-RELIABILITY-REVIEW.md)

`MuseProbe.swift:56–64` · `UsageHistoryStore.swift:42–49` · `OAuthManager.swift:405–410` · `AccountSignInView.swift:355–360`

- **Reproduction, actual result and impact** — Return a synthetic marker in CLI stderr or a failed OAuth response. Raw CLI text reaches cards and JSON. Response snippets can enter the sign-in banner.
- **Cause and recommended change** — Status messages embed unfiltered output. Classify failures at the boundary and retain only safe messages and codes.
- **Verification and expected result** — Inject distinct markers in both paths and inspect presentation, cached data after restart and diagnostics. Require no raw markers and enough safe information to recover.

### ST-20 · Duplicate triggers overlap requests for one account

**Marcus Chen** · [PERF-02](07-PERFORMANCE-REVIEW.md), [CTO-05](02-CTO-REVIEW.md), [PE07](03-PRINCIPAL-ENGINEER-REVIEW.md), [QA11](05-QA-REVIEW.md), [REL-05](08-RELIABILITY-REVIEW.md), [CB09](12-CHIEF-ADVERSARIAL-REVIEW.md)

`UsageMonitorEngine.swift:96–129,144–177,196–209` · `AccountSignInView.swift:333–341` · `GrokProbe.swift:23–26`

- **Reproduction, actual result and impact** — Hold a poll, then wake, force refresh or use card Refresh. Sign-in can also add and verify concurrently. Even one Grok probe requests billing and resets in parallel.
- **Cause and recommended change** — Force bypasses the busy flag and entry points schedule independent work. Share a task per account and revision, bound total work and serialize requests within the same account.
- **Verification and expected result** — Synchronize competing triggers with a delayed mock. Measure both probe and transport concurrency, including Grok. Require peak one active request per account while allowing distinct accounts to progress.

### ST-21 · Paused or deleted accounts still receive work

**Nathan Brooks** · [REL-05](08-RELIABILITY-REVIEW.md), [CTO-05](02-CTO-REVIEW.md), [PE07](03-PRINCIPAL-ENGINEER-REVIEW.md), [CISO-03](04-CISO-REVIEW.md), [CISO-07](04-CISO-REVIEW.md), [QA11](05-QA-REVIEW.md), [PERF-02](07-PERFORMANCE-REVIEW.md), [PRD-09](10-PRODUCT-REVIEW.md), [CX10](11-CUSTOMER-SUPPORT-REVIEW.md), [CB09](12-CHIEF-ADVERSARIAL-REVIEW.md)

`UsageMonitorEngine.swift:70–73,127–177,242–257` · `OAuthManager.swift:375–397`

- **Reproduction, actual result and impact** — Disable and save a profile. Another fetch starts. Edit, delete or stop during a slow poll and its late result can restore obsolete quota, samples or a renewed secret.
- **Cause and recommended change** — Update fetches unconditionally, stop cancels only the timer and writes lack ownership checks. Cancel obsolete tasks and recheck membership, enabled state and revision before every durable effect.
- **Verification and expected result** — Pause, edit, remove and stop during separate delayed quota and renewal calls. Release old responses last and restart. Require no disabled dispatch, resurrection or overwrite of newer data.

### ST-22 · One verbose CLI can block a refresh batch

**Nathan Brooks** · [REL-09](08-RELIABILITY-REVIEW.md), [PERF-06](07-PERFORMANCE-REVIEW.md)

`ProviderProbe.swift:123–150` · `MuseProbe.swift:42–53` · `UsageMonitorEngine.swift:112–129`

- **Reproduction, actual result and impact** — Use a fixture producing more output than a pipe can hold or retaining a writer after exit. A timeout or blocked EOF can delay even completed accounts.
- **Cause and recommended change** — The parent waits before draining, does not confirm termination and publishes after all results. Drain both streams concurrently under byte and time bounds, confirm cleanup and publish ready accounts independently.
- **Verification and expected result** — Test large output, late EOF, timeout and cancellation with a fast sibling. Check bounded resource use, prompt sibling publication, process cleanup and no blocked reader.

### ST-23 · Signing failure is reported as bundle success

**Victoria Sterling** · [CTO-10](02-CTO-REVIEW.md), [CISO-12](04-CISO-REVIEW.md), [QA16](05-QA-REVIEW.md), [CB15](12-CHIEF-ADVERSARIAL-REVIEW.md)

`Scripts/build-app.sh:67–69`

- **Reproduction, actual result and impact** — Executed simulation in CTO-10. A stub returning 9 for signing still yielded exit 0 and a build success message. A failed bundle can be mistaken for a good artifact.
- **Cause and recommended change** — Diagnostics are suppressed and the signing error is ignored. Propagate failures and verify the exact bundle. Separate local ad hoc packaging from distribution.
- **Verification and expected result** — Repeat the failing stub and require nonzero exit without success. Verify the successful artifact separately. Check distribution identity, hardened runtime, timestamp, notarization, ticket and Gatekeeper before release.

### ST-24 · Local session counts become verified percentages

**Rebecca Lawson** · [QA08](05-QA-REVIEW.md), [CTO-07](02-CTO-REVIEW.md), [PE08](03-PRINCIPAL-ENGINEER-REVIEW.md), [CISO-05](04-CISO-REVIEW.md), [REL-06](08-RELIABILITY-REVIEW.md), [PRD-07](10-PRODUCT-REVIEW.md), [CX07](11-CUSTOMER-SUPPORT-REVIEW.md), [CB07](12-CHIEF-ADVERSARIAL-REVIEW.md)

`CodexProbe.swift:19–25,252–265` · `UsageSnapshot.swift:85–89` · `UsageMonitorEngine.swift:127–141,220–228,308–332`

- **Reproduction, actual result and impact** — Fail remote Codex usage with one recent session file. Eight percent used becomes 92% remaining and can enter the headline, verification and history.
- **Cause and recommended change** — Local file count is multiplied by eight and local-only qualifies as usable. Present activity as a count and keep it separate from measured quota, authentication and pace.
- **Verification and expected result** — Simulate offline with zero, one and three files. Check no inferred percentage, quota history, warning or verified badge. Restore a valid live response and verify normal recovery.

### ST-25 · Empty responses count as verified quota

**Rebecca Lawson** · [QA10](05-QA-REVIEW.md), [CTO-07](02-CTO-REVIEW.md), [PE08](03-PRINCIPAL-ENGINEER-REVIEW.md), [REL-06](08-RELIABILITY-REVIEW.md), [PRD-08](10-PRODUCT-REVIEW.md), [CX07](11-CUSTOMER-SUPPORT-REVIEW.md), [CB07](12-CHIEF-ADVERSARIAL-REVIEW.md)

`CodexProbe.swift:216–226` · `ClaudeProbe.swift:253–262` · `GrokProbe.swift:224–235` · `MuseProbe.swift:127–136` · `AntigravityProbe.swift:178–211` · `UsageMonitorEngine.swift:220–228`

- **Reproduction, actual result and impact** — Return empty successful JSON or empty models. The app can report Verified with no windows. Grok can even supply an unsupported plan name.
- **Cause and recommended change** — Parsers default to success and verification trusts status alone. Validate meaningful provider evidence, leave unknown plans unknown and distinguish login, billing evidence and measured quota.
- **Verification and expected result** — Use empty, malformed, partial, billing-only and known-good fixtures for all five parsers. Require accurate status, retry on unavailable quota and no invented plan, meter or badge.

### ST-26 · A failed pin silently shows another account

**Rebecca Lawson** · [QA07](05-QA-REVIEW.md), [UX-05](06-UX-UI-REVIEW.md), [PRD-06](10-PRODUCT-REVIEW.md), [CX08](11-CUSTOMER-SUPPORT-REVIEW.md), [CB08](12-CHIEF-ADVERSARIAL-REVIEW.md)

`UsageMonitorEngine.swift:165–178,259–268,308–332` · `AppSettings.swift:54–58` · `StatusBarController.swift:96–113`

- **Reproduction, actual result and impact** — Pin A and then B through Edit. Both can remain pinned. A failed pin can silently yield another account’s unlabeled quota. The default mode ignores pins.
- **Cause and recommended change** — Save bypasses pin normalization and summary selection filters failures before resolving the pin. Enforce at most one pin, clarify the active mode and identify account and window. Preserve an unavailable pin.
- **Verification and expected result** — Pin from each UI, restart, fail the selected account and keep another healthy. Verify the intended account, no substitution, explicit mode and unavailable feedback. Test unpin and pause.

### ST-27 · Expired readings remain eligible for the headline

**Catherine Blackwood** · [CB08](12-CHIEF-ADVERSARIAL-REVIEW.md), [CTO-07](02-CTO-REVIEW.md), [PE08](03-PRINCIPAL-ENGINEER-REVIEW.md), [QA08](05-QA-REVIEW.md), [UX-05](06-UX-UI-REVIEW.md), [REL-06](08-RELIABILITY-REVIEW.md), [PRD-06](10-PRODUCT-REVIEW.md), [CX08](11-CUSTOMER-SUPPORT-REVIEW.md)

`UsageSnapshot.swift:142–144` · `UsageMonitorEngine.swift:54–56,308–332`

- **Reproduction, actual result and impact** — Load a usable snapshot older than 35 minutes or past its window reset. The menu can present the old balance as current, including after wake.
- **Cause and recommended change** — The summary checks usability and windows without age or reset checks. Expire readings as time passes, distinguish last success from latest attempt and show unavailable until fresh.
- **Verification and expected result** — Advance a controlled clock across age and reset boundaries at restart, wake and while open. Verify both pinned and lowest modes suppress expired data and resume only on fresh evidence.

### ST-28 · Remaining labels contradict fill and marker

**Isabella Laurent** · [UX-01](06-UX-UI-REVIEW.md), [PE13](03-PRINCIPAL-ENGINEER-REVIEW.md), [QA09](05-QA-REVIEW.md), [AX-02](09-ACCESSIBILITY-REVIEW.md), [PRD-10](10-PRODUCT-REVIEW.md), [CX09](11-CUSTOMER-SUPPORT-REVIEW.md), [CB12](12-CHIEF-ADVERSARIAL-REVIEW.md)

`PaceBarView.swift:18–29,64–82` · `UsageMonitorEngine.swift:319–340` · `StatusBarController.swift:96–104`

- **Reproduction, actual result and impact** — Rendered evidence in both many-account views shows 33% left over about 67% fill. Label and gauge give opposite signals about available capacity.
- **Cause and recommended change** — Only the text switches unit. Derive label, fill, reference tick and menu gauge from the selected unit, keeping pace calculation based on consumption.
- **Verification and expected result** — Compare light and dark renders at 0%, 33% and 100% in both modes. Measure fill and tick, inspect gauge and verify a matching spoken unit, reset and target.

### ST-29 · Card actions depend on an undisclosed tap

**Isabella Laurent** · [UX-06](06-UX-UI-REVIEW.md), [AX-01](09-ACCESSIBILITY-REVIEW.md), [QA13](05-QA-REVIEW.md), [CX13](11-CUSTOMER-SUPPORT-REVIEW.md), [CB12](12-CHIEF-ADVERSARIAL-REVIEW.md)

`AccountCardView.swift:32–85,131–182`

- **Reproduction, actual result and impact** — Rendered collapsed cards lack a disclosure cue. Refresh, Pin, Edit and details are hidden behind a header gesture with no explicit keyboard action or expanded value.
- **Cause and recommended change** — A stack handles taps in place of a semantic disclosure. Add a named focusable disclosure, visible indicator and exposed expanded state. Retain focus on collapse.
- **Verification and expected result** — Traverse with keyboard and VoiceOver separately, open and close the card, reach each action and verify state announcement and focus return. Static images alone cannot prove traversal.

### ST-30 · Essential small text has weak contrast

**Amelia Foster** · [AX-03](09-ACCESSIBILITY-REVIEW.md), [UX-09](06-UX-UI-REVIEW.md)

`PaceBarView.swift:48–61,90–95` · `PopoverDashboardView.swift:137–140,245–254`

- **Reproduction, actual result and impact** — Baseline render estimates put warning text near 2.04:1 in light mode and provider headings near 1.86:1 light and 2.65:1 dark. Quota, reset, age and context can be hard to read.
- **Cause and recommended change** — Accent and tertiary colors carry essential small text. Use adaptive high-contrast text with redundant warning cues.
- **Verification and expected result** — Repeat the embedded-profile conversion and local sampling on both appearances against the reviewers’ 4.5:1 small-text target. Check Increase Contrast and actual display behavior separately.

### ST-31 · One click can remove the wrong account

**Amelia Foster** · [AX-04](09-ACCESSIBILITY-REVIEW.md), [UX-07](06-UX-UI-REVIEW.md), [QA12](05-QA-REVIEW.md), [CX11](11-CUSTOMER-SUPPORT-REVIEW.md)

`SettingsView.swift:184–191` · `UsageMonitorEngine.swift:242–257`

- **Reproduction, actual result and impact** — With two similar profiles, activate the trash icon beside Edit. It immediately targets local account, history and applicable credentials without confirmation or undo.
- **Cause and recommended change** — The generic control invokes deletion directly. Name the account and local consequences, clarify billing is unaffected, default to Cancel and restore focus.
- **Verification and expected result** — Check action names and confirmation using keyboard and VoiceOver. Cancel, escape and close must preserve all stores. Confirm only the named account and test a denied cleanup under ST-05.

### ST-32 · A batch rewrites all history for every result

**Marcus Chen** · [PERF-03](07-PERFORMANCE-REVIEW.md), [CTO-09](02-CTO-REVIEW.md), [PE11](03-PRINCIPAL-ENGINEER-REVIEW.md), [QA17](05-QA-REVIEW.md), [REL-10](08-RELIABILITY-REVIEW.md), [CB14](12-CHIEF-ADVERSARIAL-REVIEW.md)

`UsageMonitorEngine.swift:6–7,127–141` · `UsageHistoryStore.swift:68–105`

- **Reproduction, actual result and impact** — Twelve usable results yield twelve synchronous whole-map save attempts. At 144 samples each that is 20,736 sample entries processed instead of 1,728 in one pass, by inspection.
- **Cause and recommended change** — Recording a sample immediately encodes the complete map on the main actor. Collect changes and perform one ordered history flush per batch off the UI thread. Surface write failures.
- **Verification and expected result** — Instrument actual flush count independently of snapshot saves. Repeat the 12-account benchmark at equal load and full history depth separately. Require one flush, ordered persistence and at most 10% comparable median regression.

### ST-33 · Temporary failures direct users to sign in

**Isabella Laurent** · [UX-04](06-UX-UI-REVIEW.md), [REL-11](08-RELIABILITY-REVIEW.md), [AX-07](09-ACCESSIBILITY-REVIEW.md), [PRD-11](10-PRODUCT-REVIEW.md), [CX13](11-CUSTOMER-SUPPORT-REVIEW.md)

`ClaudeProbe.swift:23–33,54–61,191–203` · `MuseProbe.swift:42–65` · `ProviderProbe.swift:128–143` · `AccountCardView.swift:101–119,170–179`

- **Reproduction, actual result and impact** — Simulate offline, rate-limited and server responses with valid credentials. The card offers Sign In and hides Refresh. A CLI launch failure can appear as a timeout.
- **Cause and recommended change** — Probe errors collapse into generic states and every unusable card gets the same action. Preserve safe failure categories, honor retry delays and offer inline Retry. Reserve reconnect for authentication errors.
- **Verification and expected result** — Compare network failure, 401, 429, 5xx, CLI launch failure and timeout fixtures. Require correct advice and action, retained account state and one accessible result announcement.

## P2 · Moderate issues

### ST-34 · Paused accounts still trigger cache rewrites

**Marcus Chen** · [PERF-04](07-PERFORMANCE-REVIEW.md)

`UsageMonitorEngine.swift:82–110,141` · `UsageHistoryStore.swift:42–49`

- **Reproduction, actual result and impact** — Leave all accounts disabled for two intervals. The engine still publishes refresh state and rewrites unchanged cache, consuming idle resources.
- **Cause and recommended change** — The timer runs without eligible work and forced batches persist empty changes. Suspend idle polling and skip unchanged saves.
- **Verification and expected result** — Use a controlled timer with empty and paused lists. Require zero periodic dispatches and writes, then resume one account and verify polling restarts once.

### ST-35 · The 48-hour chart misrepresents time and coverage

**Alexander Hayes** · [PE12](03-PRINCIPAL-ENGINEER-REVIEW.md), [UX-10](06-UX-UI-REVIEW.md), [PRD-12](10-PRODUCT-REVIEW.md), [CB14](12-CHIEF-ADVERSARIAL-REVIEW.md)

`UsageHistoryStore.swift:75–92` · `SparklineView.swift:67–79` · `UsageSnapshot.swift:137–140` · `AccountCardView.swift:137–145`

- **Reproduction, actual result and impact** — Samples at 0, 1 and 47 hours place hour 1 halfway across. A changing one-minute series can cover only 143 minutes and steady readings can coalesce indefinitely. The leading window can change.
- **Cause and recommended change** — Index spacing, sliding replacement and a sample cap obscure gaps and metric changes. Use fixed time buckets, position by timestamp and disclose coverage, missing data and the plotted measure.
- **Verification and expected result** — Replay sparse, steady and rapidly changing samples, including a session-to-weekly crossover. Compare positions and displayed span with fixture timestamps and verify gaps and metric identity.

### ST-36 · Paused histories outlive the advertised window

**Evelyn Morgan** · [CISO-14](04-CISO-REVIEW.md)

`UsageHistoryStore.swift:52–76,87–105` · `SettingsView.swift:226`

- **Reproduction, actual result and impact** — Pause an account for three days and reopen. Old samples reload unchanged, retaining activity beyond the 48-hour window.
- **Cause and recommended change** — Only recording another sample for that account applies the cutoff. Prune every series on load and periodically, persist pruning and define separate snapshot retention.
- **Verification and expected result** — Advance time past 48 hours for active and paused profiles, reopen twice and inspect persisted samples. Keep in-range data and preserve unrelated profiles.

### ST-37 · Low balance is described as fast consumption

**Charlotte Bennett** · [PRD-10](10-PRODUCT-REVIEW.md)

`PaceCalculator.swift:22–37` · `PopoverDashboardView.swift:219–229`

- **Reproduction, actual result and impact** — At 90% used and 95% elapsed, the dashboard can warn of high usage pace even though consumption is behind even pace.
- **Cause and recommended change** — A single critical zone combines absolute consumption with pace delta. Distinguish low balance from ahead-of-pace consumption in calculations and copy.
- **Verification and expected result** — Check 90/95, fast early use, exact target and unavailable reset fixtures. Require distinct, accurate messages for balance and pace.

### ST-38 · Paused or filtered accounts look absent

**Rebecca Lawson** · [QA13](05-QA-REVIEW.md), [UX-08](06-UX-UI-REVIEW.md), [AX-08](09-ACCESSIBILITY-REVIEW.md), [PRD-09](10-PRODUCT-REVIEW.md), [CX10](11-CUSTOMER-SUPPORT-REVIEW.md), [CB13](12-CHIEF-ADVERSARIAL-REVIEW.md)

`UsageMonitorEngine.swift:300–305` · `PopoverDashboardView.swift:13–20,42–45,82–85,302–331`

- **Reproduction, actual result and impact** — Disable the last account or remove the last visible account under a filter. The dashboard sends users to setup despite retained profiles.
- **Cause and recommended change** — The empty view depends on the filtered enabled list and the filter can become obsolete. Distinguish first use, paused and filtered states. Reset invalid selection and offer Resume or Clear Filter.
- **Verification and expected result** — Exercise all three states with a second provider present, then remove, resume and restart. Check the next action restores the appropriate list without duplicate enrollment.

### ST-39 · No matches or denied scans look successful

**Rebecca Lawson** · [QA14](05-QA-REVIEW.md), [UX-08](06-UX-UI-REVIEW.md), [AX-08](09-ACCESSIBILITY-REVIEW.md), [CX12](11-CUSTOMER-SUPPORT-REVIEW.md)

`AccountDiscovery.swift:132–139` · `PopoverDashboardView.swift:383–392` · `SettingsView.swift:104–106`

- **Reproduction, actual result and impact** — Scan an empty or unreadable fixture. The popover briefly says all accounts are tracked and Settings discards the result, concealing failures.
- **Cause and recommended change** — Directory errors become an empty list and the UI interprets zero additions as duplicates. Return separate denied, no-match, duplicate and selectable results with durable recovery guidance.
- **Verification and expected result** — Run all four fixtures through both entry points. Check accessible feedback, Retry or Add as appropriate and no silent imports.

### ST-40 · Registration failures lack recovery guidance

**Rebecca Lawson** · [QA15](05-QA-REVIEW.md)

`SettingsView.swift:9,75–87` · `StatusBarController.swift:230–235`

- **Reproduction, actual result and impact** — Reject launch-at-login registration. The switch can revert silently and reopening the same window can leave stale state.
- **Cause and recommended change** — The catch only resets the toggle and the window is reused. Reconcile actual service status on activation and explain denial or pending approval.
- **Verification and expected result** — Simulate registration and removal failures, pending approval and an external status change. Reopen Settings and compare displayed state and guidance with the service.

### ST-41 · Device approval overwrites clipboard before Copy

**Evelyn Morgan** · [CISO-13](04-CISO-REVIEW.md)

`AccountSignInView.swift:246–251,309–313`

- **Reproduction, actual result and impact** — Enter device approval with existing clipboard content. The waiting step clears and replaces it without a Copy action, disrupting the user’s prior selection.
- **Cause and recommended change** — Automatic copy duplicates the explicit button. Write only on request and report successful copy accurately.
- **Verification and expected result** — Use a disposable pasteboard with a sentinel. Verify waiting and cancellation preserve it, then press Copy and verify a single explicit replacement.

### ST-42 · Slow-down responses add too little delay

**Evelyn Morgan** · [CISO-13](04-CISO-REVIEW.md)

`OAuthManager.swift:321–328`

- **Reproduction, actual result and impact** — Return repeated slow_down responses. The polling delay increases by three seconds each time, shorter than the five-second increment cited in the CISO report.
- **Cause and recommended change** — The device loop uses the wrong increment. Add five seconds cumulatively on each slow-down while preserving cancellation and expiry.
- **Verification and expected result** — Use a fake clock and two slow-down replies. Require initial interval plus five, then plus ten seconds, with no calls after cancellation or expiry.

### ST-43 · Warnings, staleness and trend lack text equivalents

**Amelia Foster** · [AX-05](09-ACCESSIBILITY-REVIEW.md), [AX-02](09-ACCESSIBILITY-REVIEW.md)

`AccountCardView.swift:78–80,137–167,210–222` · `SparklineView.swift:14–56` · `PaceBarView.swift:77–82`

- **Reproduction, actual result and impact** — Inspect a warning account, an old successful snapshot and a populated trend. Color or a path carries key information. The pace target relies on hover.
- **Cause and recommended change** — Color and geometry have no complete semantic equivalent. Show visible warning and stale text, expose age and target and summarize the trend with units, direction and actual span.
- **Verification and expected result** — Use monochrome, keyboard and VoiceOver checks with warning, stale, empty and changing fixtures. Verify the same account, age, reset, pace target and trend can be understood without color or hover.

### ST-44 · Icon, selection and pin actions are ambiguous

**Amelia Foster** · [AX-06](09-ACCESSIBILITY-REVIEW.md)

`StatusBarController.swift:96–113` · `PopoverDashboardView.swift:191–215,245–256` · `SettingsView.swift:171–177`

- **Reproduction, actual result and impact** — Choose icon-only mode, select a filter and inspect a pinned Settings row. The gauge loses its title, filter selection relies on styling and Unpin still has Pin help.
- **Cause and recommended change** — Custom controls lack state-specific labels or traits. Provide a stable app name and quota value, expose selected state and headings, and name actions by account and current operation.
- **Verification and expected result** — Inspect the accessibility tree and listen with VoiceOver in each mode. Check filter changes, provider navigation and Pin versus Unpin across similar accounts.

## Unverified hypotheses and test gaps

These remain outside the confirmed count. Validate with isolated fixtures first. Preserve the baseline reports’ separate acceptance and release requirements.

- **Provider contracts and privacy.** Check client approvals and endpoint drift, redirect and cookie isolation, executable identity, inherited environment and supported CLI versions. Verify model-pool ties and inferred Antigravity reset durations. Confirm currency units and the distinction between cap headroom and prepaid credit. See CTO, CISO, PRD, CX and CB.
- **Persistence and recovery.** Measure simultaneous-instance writes, migrations, downgrade recovery, file permissions, backup inclusion and restoration. Review sandbox and privacy disclosures for the intended distribution route. Absence of a manifest alone does not establish a violation. See REL and CISO.
- **Test isolation and performance.** Verify that test constructors never discover host accounts, that wake observers are released, and that large session trees, HTTP buffers, repeated gauge updates and grouped stacks stay within measured budgets. CLI pipe handling itself is tracked under ST-22. See CTO, PE, PERF and REL.
- **Interaction and support.** Test the partially visible Muse filter, long text, localization, hit areas, keyboard traversal, VoiceOver announcements, window focus return and Reduce Motion. Measure support and user comprehension, including accidentally exposing details in screenshots. Contrast estimates and missing semantic controls are already tracked. See QA, UX, AX, PRD, CX and CB.
- **Release evidence.** Independent candidate retests, real supported-provider journeys, permission behavior, OS and device coverage, native launch and resource measurements, and distribution checks remain separate gates. An unavailable environment leaves the corresponding check pending.

## P4 options and preferences

These ideas carry no defect count or verification credit. The full rationale remains with the originating reviewer.

- CTO and PE suggest isolating demo fixtures, generating a shared capabilities table and consolidating transport only when fixture evidence supports it. Preserve the present two-target organization and pure parsers.
- CISO, REL and CX suggest account privacy summaries, local redacted diagnostics, troubleshooting help and optional scoped usage export with coverage gaps. QA suggests including build information in About.
- UX, AX and CB suggest an overflow cue, accessible pace explanation, an optional next-account shortcut and explicit last-success time beside Retry. QA suggests showing tracked span beside each trend.
- PERF suggests profiling before indexing session metadata, flattening sections or deduplicating gauge updates. PRD suggests testing a compact list, screen-sharing privacy and deferring provider expansion until the core decision is reliable.

## Round 2 · New findings and remaining work at `4e7d451`

The 11 reviewers verified **15** original checks and marked **29** partial. Nine distinct failures add **1 P0, 4 P1, 3 P2 and 1 P3**. Of 53 tracked IDs, 38 still need evidence or correction at this revision. Counts describe findings across rounds. They do not establish release readiness.

The first reviewer named on each new entry owns the independent retest. Paths and lines below refer to the frozen candidate. Paths start under `Sources/` except for `Scripts/`. Remaining cases use unique basenames. Simulations used synthetic data. A source trace establishes a code path only.

### ST-45 · P0 · A refresh can erase another account’s recoverable readings

**Rebecca Lawson** · [QA-R2-01](05-QA-REVIEW.md), Victoria Sterling [CTO-11](02-CTO-REVIEW.md), Nathan Brooks [REL-12](08-RELIABILITY-REVIEW.md), Catherine Blackwood [CB16](12-CHIEF-ADVERSARIAL-REVIEW.md)

`ShadowTrackerCore/Engine/UsageMonitorEngine.swift:79–95,110–115,270–296,436–449` · `ShadowTrackerCore/Storage/UsageHistoryStore.swift:47–69,87–110,136–140`

- **Reproduction and impact** — With A active and B paused, corrupt a third history series, restart and refresh A. A warning precedes loss of B’s valid sample. In a second simulation, deny either history or cache reads after interrupted removal of C. Restore access and retry cleanup. B survives on disk until A refreshes, then disappears on reopen.
- **Cause and correction** — A failed read leaves a writable empty map. Retry repairs disk alone. Block replacement per affected store, preserve the original and merge fresh readings only after a valid reload.
- **Verification** — Compare bytes through polling with malformed, denied and future-format stores. After recovery, refresh and reopen twice. Require A’s new reading and B’s original data with C still removed. ST-01 protects a different file and ST-05 covers the removal transaction.

### ST-46 · P1 · A restored cache can show Personal’s quota under Work

**Catherine Blackwood** · [CB17](12-CHIEF-ADVERSARIAL-REVIEW.md)

`ShadowTrackerCore/Engine/UsageMonitorEngine.swift:79–84,236–252,534–541` · `ShadowTracker/StatusBarController.swift:97–117`

- **Reproduction and impact** — Restore Work with a known email and a fresh Personal snapshot sharing its UUID and provider. Before the first poll the tooltip attributes Personal’s capacity to Work, risking a wrong account choice. Source trace.
- **Cause and correction** — Startup checks UUID and provider. Apply the live identity check to restored data before display and isolate incompatible readings.
- **Verification** — Hold the initial probe after a mixed-version restore. Check headline, tooltip, card and history. No conflicting quota should appear. A matching control should remain usable.

### ST-47 · P1 · Two Muse profiles can poll the same source

**Alexander Hayes** · [PE17](03-PRINCIPAL-ENGINEER-REVIEW.md), Catherine Blackwood [CB18](12-CHIEF-ADVERSARIAL-REVIEW.md)

`ShadowTrackerCore/Models/AccountSetupDraft.swift:127–145,171–181` · `ShadowTrackerCore/Providers/AccountDiscovery.swift:117–148` · `ShadowTrackerCore/Providers/MuseProbe.swift:31–67` · `ShadowTrackerCore/Engine/UsageMonitorEngine.swift:183–204`

- **Reproduction and impact** — Add one folder as Profile folder and again under another name as Custom Muse CLI with a blank executable. Simulation accepted both. Source inspection shows two scheduled UUIDs using the same executable and home. Actual process count is pending.
- **Cause and correction** — Different source types bypass duplicate checks and ST-20 shares work by UUID. Compare resolved executable and home during add, import and restore.
- **Verification** — With both aliases and a distinct sibling, count fake CLI starts before and after restart. Require one per effective source per batch and retain the sibling.

### ST-48 · P1 · Invalid measurements become credible percentages

**Charlotte Bennett** · [PRD-13](10-PRODUCT-REVIEW.md), Alexander Hayes [PE16](03-PRINCIPAL-ENGINEER-REVIEW.md)

`ShadowTrackerCore/Providers/` · `CodexProbe.swift:123–134`, `GrokProbe.swift:143–159`, `AntigravityProbe.swift:168–199`, `MuseProbe.swift:185–203` · `ShadowTrackerCore/Models/UsageSnapshot.swift:45`

- **Reproduction and impact** — Parser simulations verified −1% used for Codex and Grok and a remaining fraction of 1.5 for Antigravity as 100% left. Muse CLI’s 500% used became zero left. Either result can reverse an account choice.
- **Cause and correction** — Clamping hides invalid input before verification. Validate finite raw percentages in 0–100 and fractions in 0–1 before conversion or aggregation.
- **Verification** — Exercise invalid values, exact endpoints and mixed valid and invalid windows. Invalid measurements must never supply verification, a displayed balance or history. Preserve valid boundary values.

### ST-49 · P1 · Edit B can raise A’s draft

**Amelia Foster** · [AX-09](09-ACCESSIBILITY-REVIEW.md)

`ShadowTracker/Views/SettingsView.swift:173` · `ShadowTracker/StatusBarController.swift:266–279,285–289,317–331`

- **Reproduction and impact** — Leave A’s editor open and choose Edit B in Settings. The nonmodal route brings A forward without explanation. The source trace shows a risk of editing the wrong account. No wrong-account write was executed.
- **Cause and correction** — Window reuse ignores the requested identity. Match the requested account, preserve the draft and explain any switch before changing context.
- **Verification** — Use similar names and repeat Edit with keyboard and VoiceOver. Verify focused identity, Cancel, retained draft and save destination. Only the explicitly chosen profile may change.

### ST-50 · P2 · Discovery can substitute the default Codex folder

**Evelyn Morgan** · [CISO · inherited source mismatch](04-CISO-REVIEW.md)

`ShadowTrackerCore/Providers/AccountDiscovery.swift:29–33,159–178` · `ShadowTrackerCore/Providers/CodexProbe.swift:32–35`

- **Reproduction and impact** — Trace production discovery with only a synthetic `.codex-/auth.json`. It labels the sibling Default and directs lookup to `.codex`, missing the selected source or potentially reading another one.
- **Cause and correction** — A suffix trimmed for presentation also selects automatic lookup. Reserve automatic lookup for the exact base directory and retain each sibling’s actual path.
- **Verification** — Use isolated system-source doubles with punctuation-only suffixes, ordinary siblings and the base directory present and absent. Confirm the selected path alone is read after import and restart.

### ST-51 · P2 · An inactive Muse plan is reported as local activity

**Sophia Mitchell** · [CX15](11-CUSTOMER-SUPPORT-REVIEW.md), Catherine Blackwood [CB20](12-CHIEF-ADVERSARIAL-REVIEW.md)

`ShadowTrackerCore/Providers/MuseProbe.swift:151–161` · `ShadowTracker/Views/AccountCardView.swift:119–136`

- **Reproduction and impact** — The online inactive-plan fixture reports successful sign-in without a subscription. The card maps that result to “Local activity only” and Retry, steering users toward repeated refreshes.
- **Cause and correction** — The generic local-only branch discards the reason. Preserve a safe inactive-plan state and give relevant guidance.
- **Verification** — Contrast active, inactive, offline and truly local fixtures. Check rendered and spoken advice and actions. Only the inactive fixture should report the missing subscription.

### ST-52 · P2 · A relative build destination changes during packaging

**Catherine Blackwood** · [CB19](12-CHIEF-ADVERSARIAL-REVIEW.md)

`Scripts/build-app.sh:4–21,74–80`

- **Reproduction and impact** — From outside the repository set `SHADOWTRACKER_DIST=simulation-output`. A nonwriting simulation resolved preflight under the caller and the destination under the repository. Packaging can target an unchecked location or leave staging behind.
- **Cause and correction** — Changing directory reinterprets relative paths. Resolve the destination once before staging and derive every check, move and cleanup from it.
- **Verification** — Compare absolute and relative destinations from another directory with success, an existing bundle and simulated signing denial. Only the selected destination may receive a bundle. Preserve existing output and leave no temporary stage.

### ST-53 · P3 · Preview can expand an empty card

**Isabella Laurent** · [UX · empty preview disclosure](06-UX-UI-REVIEW.md)

`ShadowTracker/Views/AccountCardView.swift:48,55–84,153–187` · `ShadowTrackerCore/Engine/UsageMonitorEngine.swift:636–643`

- **Reproduction and impact** — Turn off trends and expand Codex Personal in Preview. Source inspection shows “Expanded” with only a divider, leading users to search for missing details.
- **Cause and correction** — The disclosure is unconditional while credits, trend and actions are conditional. Offer expansion only when detail content exists.
- **Verification** — Toggle trends with and without samples and credits in preview and live-mode fixtures. Expect no empty disclosure or spoken expansion state and retain useful details and controls.

### Round 2 evidence mapped to existing IDs

These cases keep their original acceptance tests and ledger severities. A priority in this table describes the additional symptom. Each report link in the ledger includes the verifier’s evidence and limits.

| Existing ID | R2 source | Evidence and remaining check |
| --- | --- | --- |
| **ST-02** | QA | Legacy and format-2 caches open. Reversing equal-date duplicates changes usage from 10% to 70% (`UsageHistoryStore.swift:63–69`). Isolate conflicting ties or resolve independently of order through two restarts. |
| **ST-03** | QA | Zero and −1 polled twice within 16 seconds including launch. An extreme interval schedules 86,400 seconds (`UsageMonitorEngine.swift:163–173`). Normalize to a picker value before display and scheduling. Preserve unrelated settings. |
| **ST-04, ST-05, ST-12** | PE15, QA-R2-02 · P1 | Cancel during an accepted staged write and deny removal. A key survived restart without a cleanup record (`AccountConnection.swift:114–130`, `AccountSignInView.swift:184–188`, `AddEditAccountSheet.swift:308–324`). Journal before writing, reconcile durable references, expose retry and repeat with close and interruption. QA-R2-01 also limits ST-05 and is counted once at ST-45. |
| **ST-06, ST-07** | CISO · rescan P2 | ST-06 passed for enrollment and polling. Explicit discovery parses Cockpit fields before selection. Open Find Local Accounts, enable preview, then Scan Again in the retained window. Only import checks preview (`LocalAccountsView.swift:58–82`, `AccountDiscovery.swift:56–67,181–201`). Suspend the window and verify zero new scans, secret checks or live actions, including pending approval. |
| **ST-08, ST-13** | CISO, PE | A single restored reassigned profile evades pairwise checks. Legacy provider metadata can be absent (`ProfileStore.swift:52–69`, `ProbeCredentials.swift:11–30`). Require reconnection for ambiguous ownership. Assert zero foreign reads, sends and stale quota. Test separate add, update and renewal denials, protection settings and migration. |
| **ST-09** | PE14 · P1 | Replace an ID-only array entry A with B. Folder mode discarded A’s selector and accepted B (`AntigravityProbe.swift:52–55,83–103`). Persist stable identity independently of email. Verify both file formats and zero requests on absent or ambiguous matches. |
| **ST-10, ST-11** | PE | Manual Muse HTTP routing passed. Count fake CLI invocations for explicit homes and restored file sources (`MuseProbe.swift:37–45,63–67,92–97`). A key name alone still claims a stored session (`AddEditAccountSheet.swift:255–258`). Require positive evidence and test a missing item and browser dismissal. |
| **ST-16, ST-17** | CTO · empty error P2 | An empty matching error returned 200, ended sign-in and blocked valid completion (`LoopbackCallbackServer.swift:208–219`). Reject it with 400 and continue waiting. Separately inject generator failure and require a recoverable stop before browser or transport activity. |
| **ST-19** | CTO, CB | Synthetic stderr and OAuth markers stayed out of results. Legacy redaction passed after two earlier error-message assertions failed (`Evidence/gate/round2.log:96–98`, `retest.log:95`). Preserve safe current recovery messages while testing restored cache privacy. |
| **ST-20, ST-21** | CTO-05, PE07, REL-13, PERF-07, CB · P1 | Ordinary Grok triggers peaked at one per account. Reconnect during held billing produced two billing requests, then two resets. Rapid pause/resume also reached two active probes and cleared busy early, although only the newer 77% survived. Drafts bypass the queue and cancellation drops work before exit (`UsageMonitorEngine.swift:199–233,303–310,402–413`). Serialize by UUID through completion, isolate draft effects and retest transport peaks and delayed renewal across pause, replacement, stop and removal. |
| **ST-22** | PERF-08, REL · P2 | Dual-stream drains, size rejection, sibling progress and the next tick passed. A TERM-ignoring helper wrote a marker after a 200 ms timeout returned at 226 ms (`ProviderProbe.swift:155–157`). Confirm bounded exit and check descendants, cancellation, open descriptors and absence of late writes. |
| **ST-25** | PRD-14 · P1 | A Muse window reset at 100 with 49% used and `contributorMode=false` verified through note-only credits (`MuseProbe.swift:225–238`, `UsageMonitorEngine.swift:334–344`). Require current usage or supported billing evidence. Distinguish balance-only Codex from measured quota. ST-48 covers invalid numbers. |
| **ST-26, ST-44** | PRD-15, UX, AX, CX · P2 | Pin, reorder, restart and failure passed for distinct names. Codex and Claude named Work share a headline and identical Pin commands (`PopoverDashboardView.swift:162–174`, `AccountCardView.swift:93`). Repeated Edit and Sign In also lack context. Include a privacy-safe account distinction in visual and spoken labels. Verify filters, Settings and pin transitions. |
| **ST-27** | UX · P1, CX14 · P2, PRD | A reading ten minutes ahead looks current on cards while the headline rejects it (`AccountCardView.swift:28–31,110–116`). “Checked” moved back 600 seconds after reopening mixed or failed batches (`UsageMonitorEngine.swift:92,255–269`). Share time validity across surfaces and persist attempts separately. Test wake and restart in both modes. |
| **ST-28, ST-29, ST-31** | AX, UX | Hosted disclosure and model checks passed. Verify Used and Remaining at 0, 33 and 100%, including missing versus zero on the actual status item. Traverse live actions by keyboard and VoiceOver. Test duplicate removal rows, Cancel, Return, Escape, close, unchanged stores and focus restoration. |
| **ST-30** | UX, AX | Light footer text measured 4.38:1 and the dark weekly tick 1.89:1 (`PopoverDashboardView.swift:249–262`, `PaceBarView.swift:38–48`). Strengthen contrast and remeasure in both appearances with Increase Contrast. Check hit areas and reduced visible card count separately. |
| **ST-32** | REL-14 · P2 | One save passed at 12 × 144 samples, still on the main thread. Finish A, hold B, start A again and release B. The first batch returned with zero durable rows until A finished again (`UsageMonitorEngine.swift:187–188,208–213`). Use an ordered flush per completed batch and test interruption before global idle. |
| **ST-33** | CX, REL | With a 120-second Retry-After, Refresh All and Retry issued two requests in 0.014 seconds (`UsageMonitorEngine.swift:183–204`). Enforce the deadline across triggers. Distinguish offline CLI exits, launch failures and timeouts from denied authentication (`MuseProbe.swift:63–83`). Check spoken advice. |
| **ST-35, ST-43** | PRD-16, UX · P2 | Minutes 19 and 40 join across an empty 20-minute bucket. A one-hour break is visible but omitted from the spoken summary (`UsageSnapshot.swift:166–177`, `AccountCardView.swift:156–168`). Compare bucket indices and report gaps in both graph and text. |
| **ST-39, ST-40** | CX | Denied or malformed Cockpit data looks like zero matches (`AccountDiscovery.swift:181–185`). Report partial scans alongside readable matches at both entrances. Verify external login approval from another tab and clear resolved errors on return (`SettingsView.swift:75–105`). |
| **ST-43** | AX-10 · P2 | At 60% elapsed, 72% and 72.1% used give different icons but identical spoken warnings (`PaceCalculator.swift:29–37`, `PaceBarView.swift:54–75`). Expose severity in text and speech and retest both sides of the threshold. |

## Round 3 · Independent decisions at `544ba1d`

The 11 reviewers verified **41** of 53 assigned checks within scope and marked **12** partial. Two new findings bring the register to **55** IDs. The **14 partial or open** findings include 1 P0, 8 P1, 4 P2 and 1 P3 at their registered priorities. The upgrade regression blocks release. [Regression results](16-REGRESSION-REPORT.md) and passing fixtures do not confer desktop or distribution approval.

The ledger preserves the assigned decisions. The following evidence includes overlapping reports, narrower passes and failures outside the exact passing fixtures. All paths below refer to the frozen revision. The new findings were reproduced in isolated simulations.

### ST-54 · P0 · Upgrade silently discards a paused account’s history

**Victoria Sterling** · [CTO-12](02-CTO-REVIEW.md#round-3), Catherine Blackwood [CB21](12-CHIEF-ADVERSARIAL-REVIEW.md#round-3)

`Sources/ShadowTrackerCore/Models/AccountProfile.swift:93–103` · `Sources/ShadowTrackerCore/Engine/UsageMonitorEngine.swift:99–119,142–148,257–262,319–331`

- **Reproduction and impact** — Open a paused v1.3 Codex profile with a legacy manual or browser reference, matching email and provider, a readable cached snapshot and a recent sample. Stop without polling or refresh a sibling and reopen. The profile survives but loses its only sample. All four combinations of cache format and reference type failed. The previous revision and the bound-key, folder and absent-cache controls retained the sample.
- **Cause and correction** — Missing provider binding triggers the same history deletion as a confirmed identity conflict. Preserve uncertain series separately within retention. Keep them hidden until verified reconnection and honor explicit removal. ST-45 covers unreadable files. This loss occurs with readable files.
- **Verification** — Repeat both upgrade paths with matching and conflicting owners, both cache formats, start and stop, a sibling refresh, reconnection, two restarts and rollback. Verify durable preservation of eligible history without exposing another account’s data or reading an unbound credential.

### ST-55 · P2 · Storage advice remains wrong after recovery

**Rebecca Lawson** · [QA-R3-01](05-QA-REVIEW.md#round-3), Nathan Brooks [REL-15](08-RELIABILITY-REVIEW.md#round-3)

`Sources/ShadowTrackerCore/Engine/UsageMonitorEngine.swift:85–89,319–335,497–510` · `Sources/ShadowTracker/Views/SettingsView.swift:18–25`

- **Reproduction and impact** — Deny cache or history reads, restore access and choose Retry Cleanup before polling. Cleanup and refresh succeed but Settings still requests a restore. With malformed history, refresh first replaces the filename with generic advice. The warning persists even after a new 22% reading reaches disk. Users can attempt an unnecessary restore.
- **Cause and correction** — A shared message loses the affected filename and cleanup clears only its own generic error. Track each unresolved store and clear its warning after confirmed recovery.
- **Verification** — Deny each store separately and together, repeat with malformed data, and recover in both orders with polling before and after retry. Keep actionable filenames until recovery. Clear only the resolved warning, retain unrelated errors and verify disk content after restart.

### Evidence for all 12 partial decisions

| ID | Round 3 source | Remaining failure and independent retest |
| --- | --- | --- |
| **ST-08** | CISO | Credential reuse stopped. Without a snapshot, reassigning a Codex UUID to an unbound Grok or Claude profile exposed the old 12% and 67% samples until reopen. `UsageMonitorEngine.swift:99–117` checks ownership only while iterating snapshots. Isolate history before loading either map. Test both credential types with and without cache, alongside ST-54. |
| **ST-11** | PE | With a provider-shaped key but no item, the editor still claims a stored session (`AddEditAccountSheet.swift:254–267`). Use neutral wording until the item is verified. Test missing, expired and present sessions. |
| **ST-21** | PERF-09 | In four trials a queued reconnect sent Grok billing and reset requests after pause or deletion. No credential writes occurred. Recheck the original account immediately after acquiring the queue (`AccountConnection.swift:45–54,92–97`, `UsageMonitorEngine.swift:345–348`). Require zero dispatch after invalidation. ST-20’s peak of one still passed. |
| **ST-25** | PRD-17, CX | An expired Grok cap with $2.50 spent of $10 verified one window despite zero current windows and implied $7.50 credit (`GrokProbe.swift:165–184`, `QuotaPresentation.swift:12–17`). Expire derived amounts with the cap, distinguish independent credit and count only current windows. Check verification, Settings and card output. |
| **ST-32** | REL-14 · residual P2 | Explicit Refresh All persisted one completed batch. At startup finish A, hold its next refresh and finish B. Both disk maps remained empty until the later refresh finished (`UsageMonitorEngine.swift:135–159,207–218,241–246,536`). Flush each completed batch and repeat interruption checks for startup, menu refresh and import. |
| **ST-33** | CX, REL | Refresh All and Retry ignored a 120-second Retry-After in 0.010 seconds. Muse treats every nonzero CLI exit as authentication failure (`UsageRequest.swift:14–16,36–37`, `MuseProbe.swift:63–83`). Enforce deadlines across triggers and distinguish offline exits from denied access. |
| **ST-39** | CX | A mixed scan silently omitted denied or malformed Cockpit data while returning Codex (`AccountDiscovery.swift:188–192`). Report incomplete results alongside readable matches. Test both entrances before and after restoration. |
| **ST-43** | UX, AX, PRD | The warning threshold and ST-35 graph gaps passed. Dates and endpoints still omit a one-hour break (`AccountCardView.swift:168–180`). Compare visible and spoken gap counts across continuous and interrupted series. |
| **ST-44** | UX, AX-11, PRD-18 | Codex “Work”, Claude “Work” and Codex “Codex · Work” yield two identical final titles and Edit or Pin commands. Disambiguate after formatting (`QuotaPresentation.swift:76–94`). Test all three rows’ actions, tooltips, editor names and pinned Settings in both privacy modes. ST-26 pin selection passed. |
| **ST-46** | CB, CTO-13 | Email conflict tests passed. An ID-only Antigravity B cache still showed 9% left for A across both formats and headline modes (`UsageRequest.swift:43–47`). With an unreadable Personal cache, Work mixed 95% and 42% history, then lost both after the conflicting cache returned (`UsageMonitorEngine.swift:96–120,288–331`). Check stable selectors and separate unverified history from new samples. Require only Work’s 42% after two restarts. |
| **ST-47** | PE17, CB18 | Blank aliases fail new entry and merge, but restored folder and CLI aliases invoked the same fake source twice and a sibling once on each of two opens. Naming the default binary explicitly also passed setup (`AccountDiscovery.swift:134–154`, `UsageMonitorEngine.swift:229–235,540–551`). Normalize executable and home on commit and restore. Preserve profiles and count one invocation per effective source. |
| **ST-53** | UX | Personal now hides empty details. With trends off, private Muse Preview still expands to a divider because privacy hides its sole credit note (`AccountCardView.swift:21–23,165–215`). Offer disclosure only for visible details and retest both privacy modes. |

### Limits on verified checks

- **ST-06, ST-07, ST-13** — Selection, preview suspension and injected credential denials passed. Explicit discovery still parses Cockpit fields before selection. Verify in-flight scan cancellation, system Keychain protection and migration separately.
- **ST-10, ST-22** — Manual Muse used HTTP with zero CLI launches. A restored file still ran the CLI against its parent folder before rejecting a mismatched key (`MuseProbe.swift:37–45,92–97`). Reject unsupported files before launch. Direct-child cleanup passed. Independent descendants can survive.
- **ST-27, ST-34** — Attempt times survived restart and the headline excluded future readings. Card age can still say “Just now” for a future reading (`PaceCalculator.swift:80–82`). Check clock skew separately. Empty and paused polling stopped. The second resumed poll varied between trials, so cadence needs another measurement.
- **ST-28 through ST-31, ST-49** — Contrast, hosted actions, duplicate-row removal and simulated editor routing passed. Two privacy presses changed state despite false accessibility return values ([controls log](Evidence/verdict/controls.log)). Real keyboard traversal, focus, VoiceOver and save destination remain unverified.
- **ST-45, ST-54** — The unreadable-store recovery test passed. In the reliability reviewer’s separate cache rollback simulation, the original reader saw one record before migration, zero after migration and one after restoring the backup. Preserve the original copy and verify a full rollback.

## Round 4 · Independent decisions at `2ced119`

**Blocked · VERIFICATION INCOMPLETE.** The 11 reviewers verified 54 of 55 assigned cases within scope and left ST-55 open. Further checks exposed failures under ST-33, ST-39 and ST-46. Nine new findings bring the register to **64 IDs**. At this revision **51 have no open case in the register** and **13 require retest**. The latter carry 7 P1, 5 P2 and 1 P3 at registered severity. Five additional checks by Foster and Blackwood corroborate the primary decisions and carry no extra count.

The first name on each entry identifies the independent retest owner. File references use unique basenames under `Sources/` unless a path is shown. The only change after `0216307` through this revision was to the CLI test fixture. The evidence below comes from isolated simulations and source inspection. Later changes receive no credit here.

### Continuing failures under four prior IDs

#### ST-33 · HTTP 503 bypasses the requested wait

**Sophia Mitchell** · [CX16, P2 residual](11-CUSTOMER-SUPPORT-REVIEW.md#round-4) · `UsageRequest.swift:14–20,31–49`

- **Reproduction and impact** — A simulated 503 with a 120-second Retry-After accepted two requests in 0.0015 seconds. Users can repeat a request while the service asks them to wait. The original 429 and CLI classification checks passed.
- **Cause and correction** — The deadline parser handles only 429. Honor valid explicit 503 delays across the same triggers, preserving ordinary recovery for 503 without a delay.
- **Verification** — Try numeric and HTTP-date delays, missing and malformed headers, forced and automatic refresh, verification and reopen. Expect one call before a valid deadline expires, prompt recovery afterward and unaffected siblings. ST-60 covers how waits appear.

#### ST-39 · A denied sibling folder looks absent

**Sophia Mitchell** · [CX17, P2](11-CUSTOMER-SUPPORT-REVIEW.md#round-4) · `AccountDiscovery.swift:74–85,215–234` · `LocalAccountsView.swift:29–36`

- **Reproduction and impact** — Deny access to `.codex-work` beside readable Cockpit data. The scan silently drops Codex. With Cockpit already tracked the view can claim every account is listed. The original malformed and denied Cockpit cases passed.
- **Cause and correction** — Boolean file checks conflate access denial and absence. Report incomplete scans alongside readable results and keep the selection intact.
- **Verification** — Test both entry points with absent, denied and restored sibling files. Show the warning only for an incomplete scan, clear it after repair and prevent automatic enrollment.

#### ST-46 · A discovered folder loses its observed owner during recovery

**Catherine Blackwood** · [original retest](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4), Victoria Sterling [CTO-14](02-CTO-REVIEW.md#round-4), Rebecca Lawson [QA-R4-01](05-QA-REVIEW.md#round-4), Nathan Brooks [REL-16](08-RELIABILITY-REVIEW.md#round-4) · **P1**

`AccountDiscovery.swift:74–85` · `UsageMonitorEngine.swift:121–170,373–388,420–423`

- **Reproduction and impact** — Discover Work without a saved email. While the cache is unreadable, poll Work at 42% used. Restore Personal’s 95% reading under the same UUID. Both restore orders mixed the history. Restoring after stop showed 5% left for Work through two reopens and rejected its next poll. QA independently saw 89% left after restoring 11% over Work’s 28%. The saved-email and known-selector checks passed.
- **Cause and correction** — Recovery tags use the profile identifier, which discovery can omit. Retain independently verified response identity during cache failure and check it before accepting a restored snapshot or series.
- **Verification** — Cross both cache formats, restore before and after stop, with and without a saved email. Through two restarts and another Work poll, require only Work’s samples and headline and retain the unaffected sibling. ST-64 covers a source for which no valid file probe exists.

#### ST-55 · Retry Cleanup still names a repaired file

**Rebecca Lawson** · [QA retest](05-QA-REVIEW.md#round-4), Nathan Brooks [REL-15](08-RELIABILITY-REVIEW.md#round-4) · **P2** · `UsageMonitorEngine.swift:172–180,671–678`

- **Reproduction and impact** — Interrupt removal of C and make both reading files unreadable. Restore either file and retry cleanup. C is pruned from that file, yet both filenames remain in the warning in 12 of 12 QA cases and four of four reliability cases. With all accounts paused even Refresh leaves stale advice. Full recovery and unrelated-error preservation passed.
- **Cause and correction** — The engine reloads stores only after all cleanup succeeds. Reconcile each readable store independently while preserving unfinished cleanup.
- **Verification** — Vary restore order and prior polling with active and paused accounts. Immediately show only the outstanding file, then neither after both recover. Preserve unrelated errors and verify the deletion and surviving readings on disk.

### ST-56 · P1 · Reconnecting a legacy account restores another owner’s tagged samples

**Evelyn Morgan** · [CISO · conflicting trend owner](04-CISO-REVIEW.md#round-4) · `UsageMonitorEngine.swift:148–152,580–593,609–614`

- **Reproduction and impact** — Record 95% during cache failure. Restore a legacy Work profile and matching snapshot with that UUID. Reconnect Work at 42%. Three mismatched provider or email combinations produced 95% → 42% in the card data and on disk until restart. The matching control kept both correctly.
- **Cause and correction** — Reconnection checks the legacy snapshot but reinstates the full withheld series. Apply the owner check to each tagged sample before writing or displaying it.
- **Verification** — Cross provider and email agreement independently. Inspect memory, card data and disk immediately after acceptance and after restart. Only the matching control may retain the older point. Preserve ST-54’s matching legacy history and rejected-save protections.

### ST-57 · P1 · Cockpit charts can cross organizations sharing an email

**Catherine Blackwood** · [CB23](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4) · `UsageSnapshot.swift:160–166` · `UsageMonitorEngine.swift:148–151,167–170,420–423` · `AccountCardView.swift:171–182`

- **Reproduction and impact** — With a damaged cache, record 41% and 42% under selector A. Restore B with the same UUID and email alongside A’s conflicting cache. The tooltip withheld quota but B’s chart received A’s samples on two opens. This was verified at the chart input and display condition.
- **Cause and correction** — Recovery tags include provider and identifier but omit the organization selector. Bind samples to the exact selector and withhold older ambiguous tags.
- **Verification** — Compare matching selectors, shared email with conflicting selectors, different emails and ID-only conflicts. Through two restarts preserve both samples only for the matching owner. Verify headline and trend independently.

### ST-58 · P1 · Refresh queued behind a rejected draft changes saved quota

**Marcus Chen** · [PERF-10](07-PERFORMANCE-REVIEW.md#round-4) · `UsageMonitorEngine.swift:322–351,393–408,447–456,483–486`

- **Reproduction and impact** — Seed a current 18% reading. Hold a manual reconnect, queue Refresh All, then return a draft 429 with a 120-second wait. Both runs reopened with “Last known”, no current quota and a saved deadline. Refreshing after rejection kept the cache unchanged. Neither order polled the saved account or wrote credentials.
- **Cause and correction** — A wait discovered after queue acquisition is recorded as a saved check. Respect the delay and finish queue bookkeeping without recording a synthetic result against the saved account.
- **Verification** — Exercise both orderings in `Tests/ShadowTrackerTests/ProviderRetryTests.swift:134–155`. Check identical saved bytes, unchanged current quota and check time, idle state and zero early calls or credential writes. Verify a real poll after expiry. This adds a queue-ordering failure to the ST-04 and ST-33 checks.

### ST-59 · P1 · An invalid Grok reset field hides a valid expiry

**Charlotte Bennett** · [PRD-19](10-PRODUCT-REVIEW.md#round-4) · `GrokProbe.swift:167–188` · `QuotaPresentation.swift:12–32,43–44`

- **Reproduction and impact** — Set the monthly used and limit amounts to 250 and 1,000 cents with `reset_at=100`. That expired cap failed verification as expected. Adding a null, −1 or malformed `billing_cycle_end` yielded a verified window, $7.50 available, 75% left in the headline and 25% used in history.
- **Cause and correction** — The parser picks a field before decoding. A failed parse becomes an unrestricted date. Parse aliases individually, use the valid fallback and reject wholly invalid supplied dates.
- **Verification** — Test omitted, malformed, expired and current dates alone and in combination. Check the badge, available amount, both headline modes and history. No invalid or expired cap should contribute usage. Retain an independent current weekly pool.

### ST-60 · P2 · Retry and Refresh can silently wait

**Amelia Foster** · [AX-13](09-ACCESSIBILITY-REVIEW.md#round-4), Isabella Laurent [UX · private Retry](06-UX-UI-REVIEW.md#round-4), Charlotte Bennett [PRD-20](10-PRODUCT-REVIEW.md#round-4), Sophia Mitchell [CX18](11-CUSTOMER-SUPPORT-REVIEW.md#round-4)

`AccountCardView.swift:49–53,125–165,197–198` · `UsageMonitorEngine.swift:314–325,447–456,483–486` · `GrokProbe.swift:25–30`

- **Reproduction and impact** — A private 429 hides the deadline but leaves Retry enabled. When only Grok’s optional resets request is limited, billing stays current and Refresh is offered despite a 120-second wait. One probe covered initial, forced, manual and reopened checks. After a throttled edit with no snapshot the idle card says “Checking usage…”. The control states follow from source inspection.
- **Cause and correction** — The card relies on snapshot state while the engine separately enforces the deadline. Expose the next permitted check independently of error text. Keep valid billing visible and disable early actions.
- **Verification** — Run all three cases in both privacy modes. Require privacy-safe visible and spoken timing, no false activity, no early requests and reactivation at expiry. Check an unaffected account and a saved deadline after restart.

### ST-61 · P2 · Open account editors can have identical titles

**Amelia Foster** · [AX-12](09-ACCESSIBILITY-REVIEW.md#round-4), Isabella Laurent [UX · paused editors, P3](06-UX-UI-REVIEW.md#round-4)

`QuotaPresentation.swift:91–121` · `StatusBarController.swift:72–86,274,323–339` · `UsageMonitorEngine.swift:760–762,774–776`

- **Reproduction and impact** — In the three-label ST-44 fixture, open A, move C first, then open C. Both simulated windows say “Edit Account · Codex · Work” or privately “Edit Account · Codex 1”. Raising A keeps the stale title. A separate trace shows two paused private Codex editors both say “Edit Account · Codex”. Routing remains correct, but users cannot distinguish the drafts by window title.
- **Cause and correction** — Titles are set once and numbering excludes paused profiles. Resolve unique names for all open account IDs and refresh them when order, enabled state, names or privacy change.
- **Verification** — Repeat with active and paused duplicates, toggling privacy and reorder while both drafts are dirty. Check distinct visual and spoken titles, preserved drafts and the correct save and close targets.

### ST-62 · P2 · A competing directory can absorb the new app bundle

**Catherine Blackwood** · [CB22](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4) · `Scripts/build-app.sh:9–16,75–81`

- **Reproduction and impact** — Create the final directory and a sentinel during simulated successful verification. With both relative and absolute destinations, the real move nested the app at `ShadowTracker.app/ShadowTracker.app`. The script exited 0 and announced the competing outer directory.
- **Cause and correction** — The destination is checked before signing. A later move into a directory also makes the staged source disappear. Use an atomic operation that fails if the destination exists and report success only for the verified bundle at the exact path.
- **Verification** — Race the move with a competing directory in both path modes, including spaces. Require failure, no success output, an untouched competitor and no nested bundle or abandoned stage. Preserve the ordinary success, existing-output and signing-denial controls from ST-23 and ST-52.

### ST-63 · P3 · Browser help names a hidden action

**Alexander Hayes** · [PE19](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) · `AddEditAccountSheet.swift:50–55,187–189,254–258`

- **Reproduction and impact** — Open an older account with an empty browser reference. Extracted editor logic directs the user to “Sign In Again” while hiding it and displaying “Continue in Browser”. The instructions lead to a missing action.
- **Cause and correction** — Help uses the legacy reconnection flag while button visibility uses the browser requirement. Derive guidance and the action name from the same decision.
- **Verification** — Compare empty, older nonempty, valid and missing-item references. Guidance must name an available action, preserve the draft on dismissal and retain ST-11’s neutral session wording.

### ST-64 · P1 · A rejected Muse file can still supply another account’s cached quota

**Alexander Hayes** · [PE18](03-PRINCIPAL-ENGINEER-REVIEW.md#round-4) · `MuseProbe.swift:19–34` · `UsageRequest.swift:73–89` · `UsageMonitorEngine.swift:118–160` · `ShadowTrackerApp.swift:19–23`

- **Reproduction and impact** — Restore B with its email only in a Muse file selector. Seed A’s same-UUID CLI reading and 53% and 91% samples. Both cache formats showed A’s 9% left under B in pinned and lowest modes. The first poll correctly rejected the file without launching anything. A’s samples remained on another restart. A saved owner email prevented the mix.
- **Cause and correction** — The probe rejects the unsupported file source, but startup admits its cache and only checks file selectors for Antigravity. Apply source eligibility before loading readings or history. Withhold both until a supported connection establishes ownership.
- **Verification** — Test both formats and headline modes before the first poll, after rejection and through two reopens. Expect no file-derived quota, chart or process launch. A matching supported Muse folder should still work. PE18 originally referenced ST-46. This correction concerns eligibility of the source itself, independently of recovering a valid folder’s observed identity.

### Verification limits

- [QA](05-QA-REVIEW.md#round-4) preserved unreadable bytes in 48 recovery cases and checked 96 reopens. [CTO](02-CTO-REVIEW.md#round-4) and [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-4) confirmed ST-54’s legacy series survived the tested upgrades. The original reader required the backup to recover its cached reading. Full installed upgrade and rollback remain open.
- [Qualification failures](Evidence/qualify/) remain part of the record. The positive credential fixture was corrected. The missing descendant marker remains unexplained despite successful retakes with a synchronized fixture. The [four final suites](Evidence/close/) each passed 155 tests. The UI harness recorded two false privacy press results despite state changes. Live keyboard, VoiceOver, system Keychain, provider journeys and distribution checks remain separate gates.
- [Paired warm measurements](Evidence/Performance/close/) at 48 accounts × 144 samples showed a 1.9% refresh increase within budget against Round 3. Construction rose 15.1%, reopening 8.7% and peak process memory 1.11 MiB. These results cover the harness. Cold launch, interactive latency, idle energy and supported hardware remain unverified.


## Round 5 · Independent decisions at `9332820`

**Blocked · VERIFICATION INCOMPLETE.** The 11 reports contain 32 explicit decisions on 21 existing IDs. Eight of the 13 outstanding IDs from Round 4 now have no unresolved case. Five retain failures. Four newly confirmed defects bring the register to **68 IDs**. At this revision **59 have independent verification within scope and 9 remain open**. The 43 IDs without a new decision row retain prior evidence. No new test of those 43 is implied.

| Registered severity | Total | Verified within scope | Open |
|---|---:|---:|---:|
| P0 | 8 | 7 | 1 |
| P1 | 37 | 35 | 2 |
| P2 | 21 | 15 | 6 |
| P3 | 2 | 2 | 0 |
| All | 68 | 59 | 9 |

For each open issue the first named reviewer owns the independent retest. Evidence uses synthetic profiles and isolated failures at the frozen revision. The register retains the original severity for a partially resolved ID. ST-33’s remaining wording failure has a narrower impact than the original incorrect recovery path. No optional enhancements or missing field tests enter the defect count.

### Eight corrections verified in this round

| ID | Independent check and observed result |
|---|---|
| ST-39 | [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-5) separately denied the Codex folder and its file. Both paths warned and kept tracked Cockpit. Restoring access offered Codex without selecting it. [Selection trace](Evidence/finish/discovery.log). |
| ST-56 | [Morgan](04-CISO-REVIEW.md#round-5) tested both legacy credential types. Six conflicts discarded a foreign point and both exact matches kept 95% → 42% before and after restart. ST-65 separates a loss of matching history from this isolation correction. |
| ST-57 | [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-5) checked 40 combinations across formats, headline modes and two restarts. Correct selectors kept both samples. Shared-email mismatches and ambiguous tags stayed hidden from charts and tooltips. |
| ST-58 | [Chen](07-PERFORMANCE-REVIEW.md#round-5) and [Brooks](08-RELIABILITY-REVIEW.md#round-5) tested both queue orders. The 18% saved reading, check time and files survived the wait. No credential operation or early poll occurred. The first allowed poll delivered 42%. |
| ST-59 | [Bennett](10-PRODUCT-REVIEW.md#round-5) passed 30 cap and reset cases. Expired fallback dates could no longer contribute dollars or quota. A valid weekly reading still gave 88% left. |
| ST-62 | [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-5) repeated [16 filesystem cases](Evidence/finish/packaging-race.log) with simulated signing. Competing files, symlinks and directories survived, with no false success or nesting. |
| ST-63 | [Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-5) checked 84 simulated editor states. All three empty-key cases now name the available action. [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-5) checked the browser guidance across Codex, Grok and Muse. |
| ST-64 | [Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-5) replayed both cache formats and headline modes through two reopens. An unsupported Muse file produced neither usage nor CLI activity. A supported folder still worked. ST-46 below applies to supported sources. |

### Remaining cases under earlier IDs

#### ST-33 · Repeat verification describes an outage as rate limiting

**Sophia Mitchell** · [Support](11-CUSTOMER-SUPPORT-REVIEW.md#round-5) · **P1 registered** · `UsageRequest.swift:14–20,33–60` · `UsageMonitorEngine.swift:495–506,511–515`

- **Reproduction and impact** — Simulate a 503 with Retry-After, then verify again before expiry. Only one request went out, yet the advice switched from “temporarily unavailable” to “limiting requests”. A service outage can look like an account problem. Numeric and dated waits, sibling polling and post-expiry dispatch passed.
- **Cause and correction** — Repeat verification constructs the default rate-limit message from the deadline alone. Preserve the safe cause or give neutral timing when the cause is unknown.
- **Verification** — Repeat saved-account and draft verification during 429 and 503 waits, then reopen a saved wait. Expect consistent advice, no raw response details or early request, an unaffected sibling and a successful retry after expiry.

#### ST-46 · A valid balance or failed identity write can restore another owner’s quota

**Catherine Blackwood** · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-5), Victoria Sterling [CTO-15](02-CTO-REVIEW.md#round-5), Alexander Hayes [PE20](03-PRINCIPAL-ENGINEER-REVIEW.md#round-5), Rebecca Lawson [QA](05-QA-REVIEW.md#round-5), Nathan Brooks [REL-16](08-RELIABILITY-REVIEW.md#round-5) · **P1**

`UsageMonitorEngine.swift:118–160,388–396,417–445,748–766` · `CodexProbe.swift:170–199` · `QuotaPresentation.swift:12–20`

- **Reproduction and impact** — Import Work without an email and make its cache unreadable. Return valid Codex credit alone, or report usage while a damaged profile list or cleanup record prevents saving the owner. Repair the file and restore Personal’s 95% cache under Work’s UUID. Restoring before stop mixed old and new samples. Restoring afterward showed 5% left for Work on two opens and rejected the next Work response. Sterling saw 24 failures with no saved email and 24 successful saved-email controls. Hayes reproduced failed writes with a supported Muse folder in both formats. The original percentage case with a writable profile passed.
- **Cause and correction** — Ownership is bound only when adding a window sample, and a failed profile save leaves no reliable constraint on the restored cache. Capture ownership for every verified observation. Reconcile a failed save before trusting unbound data, including after restart. Protect unrelated accounts and original unreadable bytes.
- **Verification** — Repeat both formats and restore orders, balance-only and percentage responses, saved or missing email, unavailable or changed account list, malformed cleanup journal, both headlines and paused siblings. Check disk ownership, chart, tooltip and next poll through two restarts. No Personal reading may appear under Work.

#### ST-55 · Preview keeps naming files after successful repair

**Rebecca Lawson** · [QA](05-QA-REVIEW.md#round-5), Catherine Blackwood [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-5), Nathan Brooks [non-preview controls](08-RELIABILITY-REVIEW.md#round-5) · **P2**

`SettingsView.swift:18–26,84–86` · `UsageMonitorEngine.swift:118–119,449–451,694–702,826–840`

- **Reproduction and impact** — Interrupt account removal, damage both reading files and enter Preview. Restore each in turn and use Retry Cleanup. The journal and files recovered but both warnings remained in all four QA and 16 Chief preview trials. With all accounts paused the surviving readings could stay missing in memory after exit. Brooks verified normal repairs outside Preview.
- **Cause and correction** — Preview suppresses live reconciliation and restores the former in-memory state on exit. Repair the saved live maps separately or defer the action explicitly. Reconcile on exit even if no poll can run.
- **Verification** — Repeat both orders with active and paused survivors, with and without prior polling. Remove each repaired filename promptly, retain unrelated errors and the survivor on disk and in memory, and never write sample data to live stores.

#### ST-60 · Throttling a second edit removes the first account’s retry action

**Amelia Foster** · [AX](09-ACCESSIBILITY-REVIEW.md#round-5), Isabella Laurent [UX reproduction](06-UX-UI-REVIEW.md#round-5), Charlotte Bennett [Product](10-PRODUCT-REVIEW.md#round-5), Sophia Mitchell [Support](11-CUSTOMER-SUPPORT-REVIEW.md#round-5) · **P2**

`UsageMonitorEngine.swift:503–507,790–798` · `AccountCardView.swift:77–81`

- **Reproduction and impact** — Let A’s failed edit wait expire without a saved reading. Start a wait on B. A’s only dashboard entry disappears, leaving “Checking usage…” while idle. The original single-account [37 hosted checks](Evidence/finish/retry.log) passed in both privacy modes.
- **Cause and correction** — Scheduling B prunes A’s expired wait. An absent snapshot is treated as an active request. Keep recovery available on A until a real check or change of account state.
- **Verification** — Cross two independent deadlines, both privacy modes and missing versus retained readings. A must offer Retry after expiry, B must remain blocked until due and unrelated accounts must still refresh. Guard saved check time, credentials and quota files.

#### ST-61 · Preview and literal labels can still produce identical editor titles

**Amelia Foster** · [AX](09-ACCESSIBILITY-REVIEW.md#round-5), Isabella Laurent [UX](06-UX-UI-REVIEW.md#round-5) · **P2**

`StatusBarController.swift:89–92,328–345` · `UsageMonitorEngine.swift:784–785,811–813`

- **Reproduction and impact** — Open two Codex drafts, enter Preview, enable privacy and exit. Both titles remain “Edit Account · Codex” until another presentation. An active literal name “Work · Paused · Row 3” also matches paused Work in row three. The [original reorder and pause tests](Evidence/finish/windows.log) preserved correct routing. Users can still confuse two windows.
- **Cause and correction** — Title resolution uses sample profiles in Preview. Appended status and row text can equal a user-supplied label. Use the saved profiles throughout and ensure distinct final titles across all open editors.
- **Verification** — Hold two drafts across preview, privacy changes in both directions, pause, removal, reordering and literal collisions. Check title clarity, privacy, draft retention and UUID routing. ST-68 covers saving after an order change.

### ST-65 · P0 · Email capitalization can erase the only matching trend point

**Evelyn Morgan** · [CISO](04-CISO-REVIEW.md#round-5) · `AccountConnection.swift:103–108` · `UsageMonitorEngine.swift:148–151,600–616` · `UsageSnapshot.swift:162–168`

- **Reproduction and impact** — Record 95% during cache failure. Reconnect the matching legacy profile at 42% with only the domain capitalization changed. Both manual and browser saves succeeded but left only 42% through two restarts. In mixed history an untagged 11% survived while 95% disappeared. This is loss in a disposable test store.
- **Cause and correction** — Sign-in and cache matching accept case variants of the email. Recovery compares the full tag exactly and commits the filtered history. Apply the same email rule during restoration and reconnection, keeping provider, opaque ID and organization selector exact.
- **Verification** — Compare exact and case-varied emails on both paths with manual and browser credentials, tagged-only and mixed series, unrelated providers, different emails, case-sensitive IDs and selectors. Expect the matching points in memory, on disk immediately and after two restarts. Reject mismatches and preserve the original on failed save.

### ST-66 · P2 · Idle Settings and a failed attempt imply a current reading

**Amelia Foster** · [AX-14](09-ACCESSIBILITY-REVIEW.md#round-5), Charlotte Bennett [PRD-21](10-PRODUCT-REVIEW.md#round-5), Sophia Mitchell [Support](11-CUSTOMER-SUPPORT-REVIEW.md#round-5)

`SettingsView.swift:151–174,206–209` · `AccountCardView.swift:218–225` · `UsageMonitorEngine.swift:790–798`

- **Reproduction and impact** — Throttle an edit for a paused account with no reading, resume and force refresh. Both privacy modes show “Checking…” in Settings while idle. The expanded card supplies “Reading from” before and after expiry despite no observation ([trace](Evidence/finish/retry.log), lines 34 and 54). Users can mistake an attempt for a current measurement.
- **Cause and correction** — Settings reads the saved map without transient waits and assumes absence means work is active. The card dates every snapshot. Show the same wait in both places and date only actual readings.
- **Verification** — Test an empty account and one with a prior observation in both modes before and after expiry. Check the text, accessibility tree and repeat action. Keep the old reading date where one exists. Recheck with VoiceOver separately.

### ST-67 · P2 · Pending work can trigger a false save warning

**Nathan Brooks** · [REL-17](08-RELIABILITY-REVIEW.md#round-5) · `UsageMonitorEngine.swift:176–184,417–419,444–462,694–702`

- **Reproduction and impact** — Hold one sibling during a refresh batch, restore both reading files and retry cleanup. All four trials cleared both filenames but showed “Some readings couldn’t be saved” for 500 ms until release, before a save attempt. The warning invites unnecessary storage repair.
- **Cause and correction** — Pending writes trigger the same feedback as failed writes. Track attempted failures separately from deferred batch work, while retaining unreadable-file diagnostics.
- **Verification** — Hold and release the sibling with repaired files in both orders. Require no failure warning before a save. Deny a real save in an isolated fixture, confirm the warning and then confirm recovery once the write succeeds. Preserve unrelated warnings and batching.

### ST-68 · P2 · Reordering alone blocks saving an open draft

**Isabella Laurent** · [UX](06-UX-UI-REVIEW.md#round-5), Amelia Foster [AX](09-ACCESSIBILITY-REVIEW.md#round-5)

`AddEditAccountSheet.swift:32–37,167–169,308–325` · `StatusBarController.swift:341–345` · `AccountConnection.swift:45–54,93–98,119–124` · `UsageMonitorEngine.swift:492–494,712–719,732–744`

- **Reproduction and impact** — Start a valid rename, move the account in Settings and return to the editor. Save is disabled. The instruction to reopen returns the same invalid draft. Correctly distinct editor titles cannot make the draft savable.
- **Cause and correction** — Comparing the entire original profile treats the new sort index as a competing account edit. Allow order-only changes, preserve the current order and continue to check for substantive changes at the form, verification and save boundaries.
- **Verification** — Rename after a move, verify while moving and move during a simulated credential write. Require the correct UUID, content and order after restart. Confirm that a changed credential, renamed, removed or replaced account still blocks a stale save and that cancellation or denial leaves no unwanted write.

### Evidence limits

The [regression report](16-REGRESSION-REPORT.md) distinguishes 172 XCTest methods in four configurations from hosted assertions and live journeys. The [short run](Evidence/finish/render.log) exceeded the 10% allowance. [Matched repeats](Evidence/Performance/repeat.log) and [paired loads](Evidence/Performance/finish/README.md) did not reproduce the slowdown. Its cause remains unknown. Live accessibility, supported systems, provider and Keychain journeys, signed distribution and installed rollback remain release gates. No score or test above implies customer data was accessed.

## Round 6 · Independent decisions at `efd775d`

**Blocked · VERIFICATION INCOMPLETE.** The board made 26 explicit decisions on 11 existing IDs. Eight of the nine open Round 5 IDs now have independent evidence for the corrected cases. Six reviewers found that ST-46 still fails, including one who marked the same-source correction partial. ST-45 and ST-58 passed repeat checks. The other 57 earlier IDs carry their prior results. The register adds five distinct defects, including two minor gaps in setup and recovery instructions.

| Registered severity | Total | Verified within scope | Open |
|---|---:|---:|---:|
| P0 | 8 | 8 | 0 |
| P1 | 37 | 36 | 1 |
| P2 | 23 | 21 | 2 |
| P3 | 5 | 2 | 3 |
| All | 73 | 67 | 6 |

The first named reviewer owns each retest. File and line references in this section refer to the frozen source at `efd775d`. The Round 5 evidence remains specific to that revision. Assertions from different reviewers can cover the same workflow and are not aggregated into a unique test count.

### Verified Round 5 corrections

| ID | Independent evidence at this revision |
|---|---|
| ST-33 | [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-6) ran six offline simulations. Initial 429 and 503 messages differed. Repeated verification retained the deadline with neutral advice, no response body and no early request. The sibling refreshed and the account returned 37% used after expiry. |
| ST-55 | [Lawson](05-QA-REVIEW.md#round-6) exercised 96 Preview repairs and 96 ordinary controls, including 48 two-file repairs with removal pending. Each cleared only the repaired filename. [Brooks](08-RELIABILITY-REVIEW.md#round-6) and [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-6) also verified active and paused survivors, preview exit, restart and separation of live data from sample readings. |
| ST-60 | [Foster](09-ACCESSIBILITY-REVIEW.md#round-6), [Laurent](06-UX-UI-REVIEW.md#round-6), [Bennett](10-PRODUCT-REVIEW.md#round-6) and [Chen](07-PERFORMANCE-REVIEW.md#round-6) verified two overlapping waits with and without prior readings. A’s expired Retry or saved quota survived B’s wait, B stayed blocked and C refreshed independently. See [hosted controls](Evidence/r6/retry.log). ST-70 covers the age of credit-only readings. |
| ST-61 | [Foster](09-ACCESSIBILITY-REVIEW.md#round-6) ran 22 window and storage checks. [Laurent](06-UX-UI-REVIEW.md#round-6) tested five simulated editors. Active, paused and removed titles stayed distinct across Preview, privacy, reorder and literal collisions. Saving A changed only A and preserved C’s draft. [Routing trace](Evidence/r6/windows.log). |
| ST-65 | [Morgan](04-CISO-REVIEW.md#round-6) verified 20 manual and browser saves. Eight email matches including domain-capitalization variants kept 95% → 42%. Twelve provider or email conflicts excluded 95%. Five comparisons retained exact opaque IDs and selectors. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-6) passed all 48 cases, up from 35 at Round 5, with immediate disk checks, mixed histories, restart and denied saves. [Original failures](Evidence/r6/owner-before.log). |
| ST-66 | [Foster](09-ACCESSIBILITY-REVIEW.md#round-6), [Bennett](10-PRODUCT-REVIEW.md#round-6) and [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-6) confirmed accurate [Settings timing](Evidence/r6/controls.log), no false observation time on the empty card and correct retention of a prior date. ST-72 covers locating the action after expiry. |
| ST-67 | [Brooks](08-RELIABILITY-REVIEW.md#round-6) found no premature warning across eight repairs and a 500 ms hold. Each batch saved history once. Four real write failures in disposable stores warned until the final affected write succeeded. A separate settings error remained. |
| ST-68 | [Laurent](06-UX-UI-REVIEW.md#round-6) passed 17 save simulations and [Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-6) passed 11 engine and connection checks. Order-only changes before save, during verification or at mocked credential write preserved UUID, order and label. Substantive conflicts, denial and cancellation blocked stale commits. ST-69 is a separate stale-list write outside the editor. |

### Repeat checks

- **ST-45** — [Lawson](05-QA-REVIEW.md#round-6) checked 192 repairs and 384 reopens. Damaged bytes survived until repair. The paused sibling retained 73% and removed accounts stayed absent.
- **ST-58** — [Chen](07-PERFORMANCE-REVIEW.md#round-6) intercepted a 429 in both Refresh All orderings. The 18% reading, observation time and all three files survived unchanged. The wait caused no early poll or credential write. The draft deadline did not survive reopening.

### Remaining recovery failure

#### ST-46 · P1 · Recovery still loses or misapplies a pending identity

**Catherine Blackwood** · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-6), Victoria Sterling [CTO-16 and CTO-17](02-CTO-REVIEW.md#round-6), Alexander Hayes [PE21](03-PRINCIPAL-ENGINEER-REVIEW.md#round-6), Evelyn Morgan [CISO](04-CISO-REVIEW.md#round-6), Rebecca Lawson [QA-R6-01](05-QA-REVIEW.md#round-6), Nathan Brooks [REL-18](08-RELIABILITY-REVIEW.md#round-6)

**Resolved scope.** Blackwood passed 240 same-source simulations across Codex percentage and credit-only responses, Muse, both cache formats, repair orders, both headlines, saved or missing email, damaged profile and cleanup files, rename and sibling addition. Sterling’s 40 failures in 96 earlier cases fell to zero. Lawson passed 160 same-source trials and Hayes passed 64. Hayes’ partial decision reflects successful same-source repair with a failing source-change case. Keep this ID open for both recovery paths below.

##### CTO-16 · Opening without the account list erases pending ownership

`ProfileStore.swift:80–84,249–264` · `UsageMonitorEngine.swift:112–158`

- **Reproduction and impact** — Move `accounts.json` aside while Work polls with an unreadable cache. Stop with a verified owner in `pending_owners.json`. Reopen once before restoring the list. Returning the list and Personal’s same-ID cache showed 5% left for Work across two reopens and rejected Work’s next check in all 16 trials. Restoring the ownership file as well passed all 16 controls.
- **Cause and correction** — A missing list decodes to an empty collection. Startup clears unresolved ownership as though all entries had committed. Retain the fallback until a confirmed owner commit or explicit account removal. An interrupted restoration supplies no evidence of deletion.
- **Verification** — Reopen with the list absent, damaged and restored. Check the pending file survives each intermediate start. Restore the conflicting cache in each format and both headline modes. Require only Work’s usage and history through two reopens and its next check. Confirm explicit removal clears the pending identity and leaves unrelated records untouched.

##### CTO-17 · Ownership can cross a replacement folder

`UsageSnapshot.swift:162–176` · `UsageMonitorEngine.swift:129–149,163–198,221–228,472–479` · `ProfileStore.swift:231–246` · `PopoverDashboardView.swift:131`

- **Reproduction and impact** — Start Work with no saved email and an unreadable cache. Replace its folder on disk under the same UUID and provider before a poll saves, or after a damaged journal forces a pending record. Reopen twice with either the old or replacement cache. In all 16 cases without a saved email, Blackwood observed Work’s email written onto Personal. Work’s cached 42% used yielded a misleading 58% left. Personal’s own cache was suppressed and its next valid response rejected. All 16 explicit Personal email controls passed. The other reviewers reproduced credit-only and percentage failures, including old samples reaching the new chart even when no cache was supplied. Sterling’s 32 previous-revision trials and Lawson’s four post-stop restore cases accepted the intended account on `9332820`. Those controls establish a regression.
- **Cause and correction** — Pending ownership carries the provider, identifier and optional selector but omits the original folder. The restart comparison checks the newly restored source against itself. Bind recovery to the actual original connection without copying secrets. Withhold ambiguous ownership, readings and trend points until the replacement verifies. Preserve same-source renames, reordering and unrelated accounts.
- **Verification** — Cross both replacement timings, Codex and Muse, missing versus known email, both formats and headlines, old, new and absent cache, credits and percentages. Verify the saved identifier, chart, tooltip, first headline, next poll and two restarts. Include ambiguous older pending records and exact selector controls. No Work point or identifier may transfer to Personal.

### ST-69 · P2 · Pinning after repair can overwrite newer account metadata

**Alexander Hayes** · [PE22](03-PRINCIPAL-ENGINEER-REVIEW.md#round-6) · `UsageMonitorEngine.swift:139–149,768–773,812–829` · `ProfileStore.swift:165–177,231–246`

- **Reproduction and impact** — Rename and reorder an account independently while the engine has an older list. Repair its owner. The disk merge preserved the name and order. Pinning the original row from the still-open engine immediately restored both old values. A second simulation also erased an independently stored email.
- **Cause and correction** — The owner commit updates the saved list but the engine retains stale metadata. A later save checks count, provider and source without checking those fields. Adopt the actual committed metadata in memory or reject a stale save before changing the file.
- **Verification** — Compare disk and memory before repair, after owner binding, after pinning and on restart. Preserve the independently saved label, order and email. Check a genuine conflicting save is rejected without altering credentials or another account. Retain ordinary pin and ST-68 reorder behavior.

### ST-70 · P2 · A provider wait hides the age of a stale balance

**Amelia Foster** · [AX-15](09-ACCESSIBILITY-REVIEW.md#round-6) · `AccountCardView.swift:65–74,85–86,165–170` · `UsageSnapshot.swift:149–151`

- **Reproduction and impact** — Host two collapsed Codex cards with only a $7.50 balance, one ten minutes old and one an hour old. Throttle edits to both with the same deadline. In both privacy modes the accessibility tree presented the same amount and wait, losing the hour-old reading’s age until expiry. Users cannot tell which balance is stale.
- **Cause and correction** — The waiting branch omits age for successful snapshots or empty windows, bypassing normal freshness logic for credits. Keep the stale reading warning alongside the deadline while preserving the existing amount and privacy.
- **Verification** — Host credit-only cards just below, at and above 35 minutes in both modes. Compare visible and accessible age and deadline before and after expiry, including a no-reading control. Recheck the actual VoiceOver announcement separately.

### ST-71 · P3 · Every healthy reading publishes a redundant draft change

**Marcus Chen** · [PERF-11](07-PERFORMANCE-REVIEW.md#round-6) · `UsageMonitorEngine.swift:54,472–483`

- **Reproduction and impact** — Across two healthy batches per size with no drafts, Chen measured Combine change notifications rising from 38 to 50 at 12 accounts and 146 to 194 at 48. One additional empty-map publication occurred per reading. The extra notifications are measurable. Frame, battery and latency effects are unknown.
- **Cause and correction** — The engine assigns nil to an absent key in a published dictionary on every observation. Clear only an existing wait.
- **Verification** — Repeat the 12- and 48-account counts with zero drafts. Expect zero empty-map publications and no change to the readings or batch flushes. Then set an actual wait, verify one effective removal when a permitted check returns, and recheck the second-account case.

### ST-72 · P3 · Settings gives a retry instruction without its destination

**Sophia Mitchell** · [Support · recovery guidance](11-CUSTOMER-SUPPORT-REVIEW.md#round-6) · `SettingsView.swift:172–205,217–226` · [Hosted row](Evidence/r6/controls.log), line 143

- **Reproduction and impact** — Let a failed check’s wait expire in Accounts. The hosted tree exposes “Retry now” as static text with the same help. That row supplies no Retry action or indication of where to find it. A customer can search the wrong window for the next step.
- **Cause and correction** — The status describes availability without identifying the dashboard control. Give a concise destination in the row’s guidance, including the accessible text.
- **Verification** — Check before and after expiry with and without an old reading in both privacy modes. Confirm users can identify the available dashboard action, no early check starts and the row’s controls still fit. No new Settings command is required.

### ST-73 · P3 · Claude setup omits the helper’s Python requirement

**Sophia Mitchell** · [Support · helper prerequisite](11-CUSTOMER-SUPPORT-REVIEW.md#round-6) · `AddEditAccountSheet.swift:234–265` · `AccountSetupDraft.swift:157–162` · `README.md:31–33`

- **Reproduction and impact** — Select Claude in the bundled setup form and compare Copy Command’s instructions with the generated command. It invokes `python3`. Only the README explains that Claude Code must be able to run Python 3. A first-time user following the in-app instructions could wait indefinitely for a usage file on a machine without that prerequisite.
- **Cause and correction** — The helper instructions omit a required runtime. State the prerequisite beside the command and retain the guidance for protecting an existing formatter. The documentation gap is confirmed by source. A live failure on an unequipped Mac has not been demonstrated.
- **Verification** — Check the bundled form, copied command, missing-resource message and both folder choices against the README. Confirm the prerequisite is visible and accessible before copying, that copying remains deliberate and that no interpreter installation or configuration change occurs automatically.

### Evidence limits

The [Round 6 logs](Evidence/r6/) contain 182 distinct XCTest methods per configuration. [Performance comparisons](Evidence/Performance/r6/README.md) recorded a 14.68% increase against Round 5 for 12 accounts at 144 samples. [Three repeats](Evidence/Performance/r6/recheck/README.md) rose 3.56%, 1.92% and 0.74%. The pooled increase was 3.83%. Retain the initial miss. There is no evidence attributing it to ST-71. The [controls log](Evidence/r6/controls.log) retains two false accessibility press results despite observed privacy changes. Live assistive input, provider approval, system credential protection and migration, older systems, sustained performance, installed upgrade and rollback and signed distribution remain separate gates.

## Round 7 · Independent decisions at `4c8e2c8`

**Blocked · VERIFICATION INCOMPLETE.** The eleven reports contain **24 decisions on six existing IDs**. Fifteen were Verified, five Partial and four Open. Different scopes explain the split on ST-46 and ST-69. Four IDs now pass all assigned offline checks. The 67 previous closures retain their original evidence. Two new findings bring the register to **75 confirmed defects**. Four remain unresolved, including the linked hold on ST-69.

| Registered severity | Total | Verified within scope | Partial | Open |
|---|---:|---:|---:|---:|
| P0 | 9 | 8 | 0 | 1 |
| P1 | 37 | 36 | 0 | 1 |
| P2 | 23 | 22 | 1 | 0 |
| P3 | 6 | 5 | 0 | 1 |
| All | 75 | 71 | 1 | 3 |

All line references here use the frozen source at `4c8e2c8`. Each reviewer tested an isolated scenario. Counts from different reports may overlap. The first named reviewer owns the independent recheck. Results describe synthetic data and do not establish that a customer lost data.

### ST-74 · P0 · Reconnecting one account overwrites newer readings on disk

**Catherine Blackwood** · [CB24](12-CHIEF-ADVERSARIAL-REVIEW.md#round-7) · `AccountConnection.swift:93–132` · `UsageMonitorEngine.swift:712–750,883–889` · `ProfileStore.swift:174–184` · `UsageHistoryStore.swift:26–27,100–103`

**Reproduction.** Open two engines on the same disposable store. In the second, refresh a sibling from 11% to 73% and confirm both points on disk. Run once with a sibling rename and once without it. In the first, verify a folder change for Work and save. Compare the profile list, snapshot cache and 48-hour history immediately, then reopen before polling. Also repeat with an independently replaced Work profile.

**Expected and actual.** Rejection must leave the latest saved state intact. Success must preserve unrelated readings. Blackwood’s four rejected saves and four accepted saves lost the 73% point across Codex, Muse and both initial cache formats. All 16 pin and metadata controls preserved it. The same loss occurred on `efd775d`, which accepted the conflicting edit. A customer following the current advice to reopen can see another account’s allowance and lose completed work from an unrelated account.

| Independent reviewer | Additional evidence for the same write path |
|---|---|
| Victoria Sterling · [CTO-18](02-CTO-REVIEW.md#round-7) | All 24 rejected folder, manual-token and browser replacements reverted a paused account from 78% and [55, 61, 68, 78] to 55% and [55]. Account metadata and credential rollback were correct. All 16 rejected pin and rename controls retained the newer data. |
| Alexander Hayes · [PE23](03-PRINCIPAL-ENGINEER-REVIEW.md#round-7) | All six denied replacements lost the newer 61% point and reopened at 7%. All six pin and rename controls kept both points. |
| Rebecca Lawson · [QA-R7-01](05-QA-REVIEW.md#round-7) | Four rejected folder saves per revision replaced Personal’s 11% with Work’s 28%. Known-email rows reopened blank. Rows without an email showed 72% left instead of 89% and rejected the next Personal poll. Rename controls passed. |
| Nathan Brooks · [REL-20](08-RELIABILITY-REVIEW.md#round-7) | Independent rename, reorder, note or identity changes each triggered a rejection, reverting a sibling from 19% to 73% through two reopens. Four label-only controls passed. No credential calls occurred. |
| Charlotte Bennett · [PRD-22](10-PRODUCT-REVIEW.md#round-7) | Claude showed 89% left instead of 9%. Refresh fixed the headline, but [11, 91] remained after restart. Matched three-file restores passed. A list-only restore reproduced the mixed history separately under ST-46. |
| Sophia Mitchell · [CX19](11-CUSTOMER-SUPPORT-REVIEW.md#round-7) | After the conflict, pinned Personal showed 88% left instead of 28% and Other fell back from 74% to 14% on two reopens. A rejected rename left all three files byte-identical. |

**Root cause and priority.** The connection edit replaces both reading files from older in-memory maps before checking the expected profile list. It restores the same stale maps after rejection. Even a correct profile comparison cannot detect a completed poll that changed only the readings. PE23, QA-R7-01, REL-20 and PRD-22 describe P1 impact. CB24, CTO-18 and CX19 demonstrate the same path destroying persisted samples. The board records one P0 for confirmed loss, separate from ST-69’s profile conflict.

**Open.** Coordinate the revision check and commit across `accounts.json`, `snapshot_cache.json` and `history_48h.json`. Check for stale data before the first write. On success merge only the intended account into the current stores. On failure restore actual precommit contents. Protect staged credentials and existing cleanup state.

**Independent verification required.** Repeat all seven reviewers’ cases with current and legacy caches, both headline modes and independent changes to the target or sibling. Test conflicts and successful reconnects without metadata changes. On rejection compare all three files byte for byte. On success assert the expected target and exact sibling series. Inject each write failure, check credential rollback, then inspect disk, visible state, two reopens and a later refresh. Retain the pin, ordinary rename and unchanged-source controls.

### Linked holds and residuals

#### ST-69 · P2 · Repaired profile metadata passes, unrelated readings remain at risk

**Alexander Hayes** · [PE22](03-PRINCIPAL-ENGINEER-REVIEW.md#round-7) · `ProfileStore.swift:174–180,234–257` · `UsageMonitorEngine.swift:883–889`

**Partial.** The saved baseline advances only for the engine’s own owner binding. A later stale pin, move, rename or deletion now rejects competing edits without reverting independently saved account data. Hayes passed 140 conflict cases plus fresh pins and 12 local reorder saves. [Sterling](02-CTO-REVIEW.md#round-7) passed 114 profile cases, [Lawson](05-QA-REVIEW.md#round-7) 60, [Brooks](08-RELIABILITY-REVIEW.md#round-7) 16 and [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-7) 96. See [X183–X186](14-TEST-MATRIX.md#round-7-test-supplement).

Hayes, Lawson and Brooks marked the full ID Partial. Sterling and Blackwood kept it Open. All five reproduced the separate reading loss now assigned ST-74. ST-69’s original safeguard also requires a rejected edit to leave other accounts intact. Hold closure until an independent ST-74 retest verifies that requirement and repeats the successful metadata controls. No second data-loss defect is counted here.

#### ST-46 · P1 · Restored local readings can still belong to the wrong account

**Catherine Blackwood** · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-7) · `UsageMonitorEngine.swift:119–151,164–167,188–239,253–271,490–497,506–522` · `UsageSnapshot.swift:162–179`

**What passed.** The pending record now retains the original source fingerprint for local connections. An incomplete list no longer implies deletion. [Sterling](02-CTO-REVIEW.md#round-7) passed 144 list and removal trials and 192 replacement trials. [Lawson](05-QA-REVIEW.md#round-7) passed 48 list cases, 108 replacements and six removals. Both verified the Round 6 reproductions. [Brooks](08-RELIABILITY-REVIEW.md#round-7) recorded 240 replacement passes versus 192 failures previously and 48 list passes versus 12. The [focused logs](Evidence/r7/source-after.log) cover the corrected cases after the [earlier failures](Evidence/r7/source-before.log). [Morgan](04-CISO-REVIEW.md#round-7) observed mode 0600 within 0700, with no raw folder, plan or label in new pending files. Their identifiers may still enter backups.

**Open.** Four recovery paths remain even without a failed reconnect. A legacy or missing source association can admit an unrelated snapshot or chart point. The dashboard passes the recovered series directly to the card at `PopoverDashboardView.swift:127–132`.

| Scenario and reviewer | Observed failure and distinguishing control |
|---|---|
| Older pending record, shared email · [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-7) | Create the pending file with the actual `efd775d` core while Work’s cache is damaged. Replace its folder under the same UUID before the poll saves, then restore Work’s cache and open at `4c8e2c8`. All four explicitly shared emails admitted 58% left and 11 → 42 twice. A correct Personal 96% still retained Work’s 11%. Twelve absent or different emails and the new fingerprint controls passed. A missing fingerprint accepts a matching identifier. |
| Replacement after binding · [Hayes, PE24](03-PRINCIPAL-ENGINEER-REVIEW.md#round-7) | Once binding clears the pending file, restore Personal’s folder without email and keep Work’s 42% cache. All 24 cases showed 58% left twice and rejected Personal’s next poll. Replacing only the list failed 12 more cases including an $8 balance. All 48 known-email or still-pending controls passed. The next check trusts the cache email after the source evidence is gone. [Bennett](10-PRODUCT-REVIEW.md#round-7) also reproduced mixed Claude trends on a list-only restore. |
| Same Cockpit selector, different files · [Morgan](04-CISO-REVIEW.md#round-7) | Keep `Org` and the saved identifier while switching files before polling or after shutdown, then restore Work’s cache. All four trials exposed Work’s 97%. After an offline poll the card retained the old email and usage. Two trials retained 97 → 35 through two reopens. All four `org` controls excluded Work. A simulated older tag also admitted 41 → 42 without a cache. Existing selectors skip pending binding and can match across files. See `AntigravityProbe.swift:45–63`. |
| Absent or sibling-only cache · [Brooks, REL-19](08-RELIABILITY-REVIEW.md#round-7) | Restore Work over Personal’s 95% series. Damage the cache, interrupt list repair and reopen. Leave the cache absent or restore only a sibling row. After an offline attempt and Work’s successful poll all 48 cases kept [95, 42] across two reopens despite the correct headline. A late conflicting cache cleared 24 additional cases only after exposure. An absent file decodes to an empty map at `UsageHistoryStore.swift:47–52`. An absent row supplies no conflict, which admits untagged points. |

**Correction and retest.** Keep source evidence with local snapshots and samples after binding, including identified profiles. Withhold unmatched or ambiguous data until the current connection verifies. Require the correct first headline, card, chart, tooltip and persisted history before and after an offline check, the first successful response and two restarts. Repeat both restore orders, old and current formats, exact selectors, matching emails, absent rows and balance-only cases. Preserve valid same-source history, authorized removals, token migration and rename or reorder controls. Check the actual older writer and distinguish missing evidence from a known match.

### ST-75 · P3 · The single-account dashboard hides the balance during a wait

**Sophia Mitchell** · [CX20](11-CUSTOMER-SUPPORT-REVIEW.md#round-7) · `PopoverDashboardView.swift:127–160` · `AccountCardView.swift:60–86`

- **Reproduction and impact** — Show one collapsed balance-only account during a wait. The 110-point scroll area hid the amount in both privacy modes. Scrolling 51 points revealed it. A returning user cannot see the balance alongside the warning at first glance.
- **Cause and correction** — The single-row height counts quota windows. A credit-only card has zero windows but still needs space for the warning, age and amount. Size the collapsed viewport for its content within the popover’s limit.
- **Open · verification required** — Inspect the complete popover at the initial scroll position with fresh, stale and empty readings, with and without waits, in both privacy modes and appearances. Require the amount, applicable age and deadline together when space permits. Retest expansion, filtering, ordinary quota windows and multi-account scrolling. A standalone card test cannot establish viewport fit.

### Four corrections verified in this round

| ID | Independent evidence |
|---|---|
| ST-70 | [Foster](09-ACCESSIBILITY-REVIEW.md#round-7), [Laurent](06-UX-UI-REVIEW.md#round-7), [Bennett](10-PRODUCT-REVIEW.md#round-7) and [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-7) checked balance age in both privacy modes. The $7.50 card withheld the warning through 2,100 seconds, then showed 35m at 2,101 and 1h at 3,600, including after expiry. Empty cards claimed no age. [Hosted retry](Evidence/r7/retry.log) passed 71/71. See `AccountCardView.swift:65–69,163–170`. ST-75 concerns the surrounding viewport. |
| ST-71 | [Chen](07-PERFORMANCE-REVIEW.md#round-7) and [Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-7) measured 50 → 38 and 194 → 146 change events for 12 and 48 accounts. Empty wait-map publications fell to zero during healthy polling. Each batch saved history once. An eligible refresh cleared one wait without disturbing another. See `UsageMonitorEngine.swift:524`. Chen observed that creating a wait may still republish an unchanged filter result at lines 623–628. Its impact is unmeasured. |
| ST-72 | [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-7), [Foster](09-ACCESSIBILITY-REVIEW.md#round-7), [Laurent](06-UX-UI-REVIEW.md#round-7) and [Bennett](10-PRODUCT-REVIEW.md#round-7) verified the deadline and [“Retry in dashboard” text and help](Evidence/r7/controls.log) for expired errors. Early presses sent no request. Enabled retry refreshed only the selected account once and restored Tracking. See `SettingsView.swift:172–185,220–227`. |
| ST-73 | [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-7), [Laurent](06-UX-UI-REVIEW.md#round-7) and [Bennett](10-PRODUCT-REVIEW.md#round-7) verified “Requires Python 3” before Copy Command. Default and custom paths retained previous-command advice. Eight deliberate presses produced correctly quoted commands in Laurent’s simulated clipboard. A blank custom path disabled copying. See `AddEditAccountSheet.swift:234–251`. |

### Enhancement and evidence limits

**P4 · Unbundled helper guidance.** [Laurent](06-UX-UI-REVIEW.md#round-7) observed that a missing Claude helper correctly hides Copy Command and directs users to the bundle. The footer still invites copying at `AddEditAccountSheet.swift:123–125,249–251,264–265`. Optionally condition that instruction on the helper’s presence. Compare both resource states and appearances. This is outside the confirmed defect count.

Each [candidate suite](Evidence/r7/) recorded 188 passing methods. The [paired warm runs](Evidence/Performance/r7/README.md) were within the refresh budget at −4.0% to +2.0% versus Round 6. Reopening at 48 × 144 rose 6.7%. The earlier AX-15 images used a different core. Candidate logs confirm the hosted checks and retain two false privacy AXPress results in [controls](Evidence/r7/controls.log) at lines 119 and 121. Live keyboard, VoiceOver, platform and provider compatibility, Keychain protection, energy, installed upgrade and rollback, signing and notarization remain open.

## Round 8 · Independent decisions at `306b2da`

**Blocked · VERIFICATION INCOMPLETE.** The eleven reports record 29 decisions on eight existing IDs. Fifteen were Verified, seven Partial and seven Open. ST-75 closes. ST-70 through ST-73 retain verified status. The other 67 prior closures retain their earlier scope. Two new findings bring the count to **77 confirmed defects, 72 verified within scope and five unresolved**, including one partial correction.

| Registered severity | Total | Verified within scope | Partial | Open |
|---|---:|---:|---:|---:|
| P0 | 10 | 8 | 0 | 2 |
| P1 | 37 | 36 | 0 | 1 |
| P2 | 24 | 22 | 1 | 1 |
| P3 | 6 | 6 | 0 | 0 |
| All | 77 | 72 | 1 | 4 |

Source lines below refer to `306b2da`. The first named reviewer owns the independent retest. Reviewers used isolated stores, simulated providers and synthetic credentials. Their counts can overlap. No real customer incident is inferred.

### Open or partial corrections

#### ST-74 · P0 · A stale refresh, shutdown or expiry can erase newer readings

**Catherine Blackwood** · [CB24 follow-up](12-CHIEF-ADVERSARIAL-REVIEW.md#round-8) · `UsageMonitorEngine.swift:361–367,384–429,447–454,490–513,589–614,758–786` · `ProfileStore.swift:62–69` · `UsageHistoryStore.swift:104–106,136–156,204–210`

**What passed.** Reconnect checks the expected list before editing the reading stores. It changes the target row and can restore the actual precommit bytes. The [new conflict tests](14-TEST-MATRIX.md#round-8-test-supplement) include both cache formats and a partially completed batch. [Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-8) passed all six PE23 cases, six controls and 60 further trials. [Lawson](05-QA-REVIEW.md#round-8) passed 16 editor checks and 40 reconnects including 24 write denials. [Morgan](04-CISO-REVIEW.md#round-8) observed eight correct retirements and 64 exact rejections, including simulated credential rollback. Those passes cover the save and immediate recovery.

**Reproduction.** Open two engines with a sibling at 11%. In the second, rename the sibling, refresh it to 73%, stop and verify [11, 73] on disk. Reject a Work reconnect in the first engine. All three files still match. Refresh Work there before quitting. Both reading files revert to 11% and two reopens confirm the lost sample. Blackwood reproduced this after all eight rejections. All 32 pin or metadata controls and 16 no-edit controls also lost 73 on refresh. All 64 trials without that refresh preserved it. Eight accepted reconnects preserved both points through refresh and two reopens.

| Reviewer | Further evidence of the same stale write |
|---|---|
| Victoria Sterling · [CTO-19](02-CTO-REVIEW.md#round-8) | Refresh All reverted [55, 61, 68, 78] to [55] in 40 conflict cases and eight without edits. Refreshing one stale target lost the sibling’s 78 in all 48 two-engine cases. All 48 reopen-first controls preserved it. |
| Evelyn Morgan · [CISO](04-CISO-REVIEW.md#round-8) | Work alone lost the sibling’s 73 in all 24 trials. Refresh All with the sibling offline repeated all 24 losses. No-edit controls failed on both revisions. |
| Nathan Brooks · [REL-22](08-RELIABILITY-REVIEW.md#round-8) | Releasing a third account’s held poll after the second engine saved [73, 19] left [73] through two reopens in eight rejections and eight no-edit cases. All eight accepted replacements retained both. |
| Charlotte Bennett · [PRD-23](10-PRODUCT-REVIEW.md#round-8) | Work’s newer export replaced Personal’s [73, 91] with [11, 27] with or without an attempted edit. Personal’s later refresh restored only [91]. |
| Sophia Mitchell · [CX19](11-CUSTOMER-SUPPORT-REVIEW.md#round-8) | Releasing an unrelated poll after replacing pinned Work with Personal rewrote both files. Older seeds reopened at 88% left instead of 28% and retained [12, 91]. Current seeds withheld the old quota but recovered only [91]. The controls retained [72, 91]. |

**Additional baseline probes.** The follow-up [baseline log](Evidence/r9/baseline-final.log) records four failing tests with 41 failed assertions, separate from the 198-test Round 8 suite. In `testExpiryDoesNotPruneFreshSiblingSavedByAnotherEngine` (lines 10–12), one engine saved a fresh 19% reading. The stale engine ran expiry with its clock advanced 47 hours. The fresh point was still inside the 48-hour window, yet reopening returned no series. The same log captures a held poll, a rejected edit followed by poll and expiry, and stopping an unfinished batch after another engine replaced the source. The last case lost the replacement’s 91% reading. These are baseline failures only.

**Cause and correction.** Only a successful replacement reloads the latest sibling data. Poll completion and shutdown still flush entire dictionaries from memory. Expiry writes the pruned in-memory history over the current store. Serializing individual writes cannot detect superseded rows. Revalidate source and saved revisions before any commit. Merge only genuine observations with current data under the same lock, reject superseded sources and prune only expired points from the latest series.

**Open.** Repeat accepted, rejected, metadata-only and no-edit controls with an overlapping poll, single refresh, Refresh All, a timer tick, cancellation, stop and expiry. Include a freshly updated paused sibling, a changed target and both cache formats. Check the actual files immediately and after two reopens, including an offline first poll. Preserve a valid unfinished batch and the direct rollback cases. A rejected save followed by immediate quit covers only one ordering.

#### ST-69 · P2 · The profile correction passes, with a linked recovery hold

**Alexander Hayes** · [Principal engineer](03-PRINCIPAL-ENGINEER-REVIEW.md#round-8) · `ProfileStore.swift:62–69` · `UsageMonitorEngine.swift:779–786`

**Partial.** Hayes passed 140 stale metadata checks and 12 local reorder saves. [Sterling](02-CTO-REVIEW.md#round-8) passed 114 checks plus 16 rejected pin and rename controls. [Lawson](05-QA-REVIEW.md#round-8) passed 60 stale changes and the immediate sibling check. All three marked their scopes Verified. [Brooks](08-RELIABILITY-REVIEW.md#round-8) and [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-8) passed metadata checks but retained Partial because a pending poll can finish before reopening. Keep the linked requirement open until ST-74 demonstrates that newer sibling readings survive that ordering. The loss is counted once under ST-74.

#### ST-46 · P1 · Older caches can still assign quota to the wrong folder

**Catherine Blackwood** · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-8) · `UsageMonitorEngine.swift:202–210,228–247,285–295,529–536` · `ReadingRecoveryTests.swift:844`

**What passed.** The new writer binds local caches and series to their source. Blackwood passed 16 genuine `efd775d` pending migrations and 16 offline-first repeats, 16 absent or sibling-only cache cases, eight Cockpit file switches and four tagged controls. [Brooks](08-RELIABILITY-REVIEW.md#round-8) passed all 96 REL-19 cases. The unpaired history stayed on disk. These results establish isolation for changed sources in the tested cases. ST-76 covers retention when the original source is unchanged.

**Reproduction and impact.** Use `4c8e2c8` to bind Work after an unreadable cache and a failed owner write. Wait until the pending record clears. Restore only the profile list, pointing the same UUID to Personal’s folder, then open at `306b2da`. Twelve of Blackwood’s 16 cases showed 58% left and Work’s old 11% point. After an offline attempt, eight shared-email cases kept 11 → 96 and four without a saved identifier rejected Personal’s response. Four explicitly distinct saved emails and 16 stores written by the current core passed.

| Reviewer | Independent migration evidence |
|---|---|
| Victoria Sterling · [CTO-20](02-CTO-REVIEW.md#round-8) | Old Codex readings crossed folders in 16/24 ordinary and 16/24 repaired stores. All 48 current-writer cases passed. |
| Alexander Hayes · [PE24](03-PRINCIPAL-ENGINEER-REVIEW.md#round-8) | All 12 genuine upgrades without saved email admitted 58% left or $8, then rejected the correct reply. Offline-first repeated all 12. Both formats also failed all 24 untagged fixtures. |
| Evelyn Morgan · [CISO](04-CISO-REVIEW.md#round-8) | Both older writers admitted 97% and 97 → 35 in 16 Cockpit restores with the same selector and ID-only or shared-email entries. Eight Codex replacements rejected Personal’s 35%. |
| Rebecca Lawson · [QA-R8-01](05-QA-REVIEW.md#round-8) | After pending cleanup, 12 Codex and Muse trials exposed 72% left or $8 and rejected the next check. Twelve Claude and Cockpit trials mixed 28 → 11. Selector case changes excluded Work. |
| Nathan Brooks · [REL-21](08-RELIABILITY-REVIEW.md#round-8) | All 16 older absent or shared-email cases showed 58% left offline. Eight unnamed accounts rejected the next poll and eight shared emails persisted [95, 18]. |
| Charlotte Bennett · [Product](10-PRODUCT-REVIEW.md#round-8) | Claude showed 89% left instead of 9% in both headline modes. The combined [11, 91] survived two reopens. Matched restores passed. |

**Open.** A missing source tag can satisfy the legacy cache check, authorize an untagged trend and supply the email used to judge a later live response. Withhold ambiguous local data until verified. Begin a separate series where continuity cannot be established. Retest actual `efd775d` and `4c8e2c8` files alongside current files, pending and completed repairs, both formats, selectors, absent, shared and distinct emails, matching sources, both headline modes, offline-first, successful poll and two restarts. Preserve token migration rules and fingerprinted same-source history.

### ST-76 · P0 · A missing cache discards matching history on the next successful check

**Charlotte Bennett** · [PRD-24](10-PRODUCT-REVIEW.md#round-8) and Evelyn Morgan · [CISO](04-CISO-REVIEW.md#round-8) · `UsageMonitorEngine.swift:228–247,593–605` · `UsageHistoryStore.swift:50–55`

- **Reproduction and impact** — Use one engine, the same account, the same folder and a matching source fingerprint. Remove the cache or replace it with an empty map. Reopen and refresh. Bennett observed Personal’s [73, 91] reduced to [91] on disk in both headline modes. Morgan added an offline check and reopen. Four Codex and Cockpit cases lost 55%, leaving only 61%. The earlier revision and intact-cache controls retained both points. This loss needs neither a competing writer nor a change of identity.
- **Expected behavior and cause** — A valid series should survive loss of a separate snapshot. The recovery filter still requires a matching cache row for ordinary samples. Without it the engine withholds the series, marks the source replaced and clears the withheld samples once a valid response arrives, even when the stored source matches.
- **Open · correction and verification** — Reconcile history with proven matching source and account evidence before clearing withheld data. Retest absent, empty, sibling-only, delayed and intact caches, including failed first checks, offline restarts and both headline modes. Verify each in-window point on disk, on the chart and after two reopens. Reject unrelated or ambiguous history under ST-46 and retain the 48-hour limit.

### ST-77 · P2 · Repeated warm refresh exceeds the 10% limit

**Marcus Chen** · [PERF-12](07-PERFORMANCE-REVIEW.md#round-8) · [Trial protocol](Evidence/Performance/r8/README.md) · [Seven paired trials](Evidence/Performance/r8/recheck/comparison.log) · `UsageMonitorEngine.swift:298–308,331–335,555–579,603–614` · `UsageHistoryStore.swift:104–106,204–210`

- **Reproduction and impact** — Compare alternating warm debug processes at `4c8e2c8` and `306b2da` with 48 accounts × 24 samples. A single initial trial improved 5.30%. The seven-trial median rose from 4.455 to 4.983 ms, **+11.86%**, slower in 34/42 process pairs. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-8) recomputed the result. Chen’s independent 12 alternating pairs reproduced +11.24% across 96 cycles per build. Reopening rose 16.55%. The other refresh comparisons stayed within budget at +8.53% for 12 × 24 and +0.32% and +3.59% for 12 and 48 × 144.
- **Cause and limits** — Source calculation, additional stored fields, serialization and restore checks changed together. Their individual costs remain unisolated. The matched refresh fixture did not reconnect. Chen’s separate synchronous reconnect median rose from 25.102 to 52.591 ms at 48 × 144. This identifies a profiling target. The measurements establish no release-build latency, visible frame drop or battery impact.
- **Open · correction and verification** — Measure source comparison, encoding, merge and write costs separately. Remove demonstrated duplicate work while preserving source isolation, rollback and one history save per ordinary batch. Repeat all four loads with identical seed data and alternating builds. Report medians, paired direction, CPU, memory and reopening costs. Require the 10% refresh gate and independently verify saved usage, complete history and bindings.

### Verified correction and repeated checks

- **ST-75 · Sophia Mitchell.** [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-8) passed 32 full popovers. [Laurent](06-UX-UI-REVIEW.md#round-8) and [Foster](09-ACCESSIBILITY-REVIEW.md#round-8) each passed 16 balance layouts. [Bennett](10-PRODUCT-REVIEW.md#round-8) passed 160 offscreen assertions across filtering, scrolling, expansion and controls. The [measured 161-point card](Evidence/r8/credit.log) fits the new 170-point viewport at initial scroll zero, up from 110. Amount, age and deadline fit in both privacy modes and appearances. See `PopoverDashboardView.swift:149–169`. Laurent recorded six exact-zero scroll misses after interaction. Foster recorded eight in 624 assertions after collapse. Neither observed clipping. Keep those misses separate from initial fit.
- **ST-70 and ST-72.** [Foster](09-ACCESSIBILITY-REVIEW.md#round-8) repeated all 156 earlier checks. Credit age still appeared only above 2,100 seconds and enabled Retry checked the intended account once.
- **ST-71.** [Chen](07-PERFORMANCE-REVIEW.md#round-8) reproduced 38 and 146 change notifications for 12 and 48 accounts, zero empty wait-map publications and one history save per healthy batch. The performance budget miss remains separate under ST-77.
- **ST-73 and optional helper guidance.** [Laurent](06-UX-UI-REVIEW.md#round-8) passed 24 form states and ten simulated copies. [Foster](09-ACCESSIBILITY-REVIEW.md#round-8) verified [eight hosted sheets](Evidence/r8/helper.log). Without the helper, the form describes the existing export folder and omits copying. When bundled it retains Python 3 and previous-command advice. The prior P4 recommendation is resolved outside the confirmed count. See `AddEditAccountSheet.swift:233–270`.

### Evidence limits

The [archive audit](Evidence/check_results.py) matched all 198 test methods to each of four [suite logs](Evidence/r8/), 53 Round 8 performance hashes and a common debug core across eight hosted receipts. The audit checks existing logs. The four additional failing probes are outside those suites. The [controls log](Evidence/r8/controls.log) retains two false privacy press returns at lines 119 and 121. Live keyboard and VoiceOver, real services and Keychain, energy and sustained use, older systems, installed upgrade and rollback, distribution signing and notarization remain open.

## Round 9 · Independent decisions at `7e5526a`

**Blocked · VERIFICATION INCOMPLETE.** The eleven reports contain 42 decisions on ten IDs. Twenty-five were Verified, twelve Partial and five Open. ST-77 clears the pooled refresh gate. Five previously verified IDs passed repeat checks. The other 67 closures carry their earlier evidence. The new failures extend existing cases, leaving **77 confirmed defects, 73 verified within scope and four unresolved**.

| Registered severity | Total | Verified within scope | Partial | Open |
|---|---:|---:|---:|---:|
| P0 | 10 | 8 | 0 | 2 |
| P1 | 37 | 36 | 0 | 1 |
| P2 | 24 | 23 | 1 | 0 |
| P3 | 6 | 6 | 0 | 0 |
| All | 77 | 73 | 1 | 3 |

Source lines refer to `7e5526a`. The first named reviewer owns the independent retest. The board keeps each reviewer’s scoped decision in the index. A reproducible loss in another ordering keeps the issue open. Reviewers’ simulation counts can overlap. No customer incident is inferred.

### Unresolved corrections

#### ST-74 · P0 · A stale observation can still replace a newer saved reading

**Catherine Blackwood** · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-9) · `UsageMonitorEngine.swift:395–415,568–575,593–620,810–815,838–863` · `UsageHistoryStore.swift:32–38`

**Verified scope.** Poll completion, stop and expiry now check the saved connection and reload changed reading files. Blackwood passed 256 ordinary and 120 additional overlapping cases. [Sterling](02-CTO-REVIEW.md#round-9) saw 48/48 Refresh All losses fall to zero. [Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-9) passed 168 two-engine cases plus 32 source replacements. [Morgan](04-CISO-REVIEW.md#round-9) passed 160 sibling trials and 72 credential controls. [Lawson](05-QA-REVIEW.md#round-9) passed 396 cases and [Bennett](10-PRODUCT-REVIEW.md#round-9) passed eight pinned or tightest cases. The four [earlier failures](Evidence/r9/baseline-final.log) now have passing regressions [X199–X202](14-TEST-MATRIX.md#round-9-test-supplement). Two distinct orderings still fail.

**REL-23 · P0 · Timestamps within one second.** [Nathan Brooks](08-RELIABILITY-REVIEW.md#round-9) passed all 240 REL-22 trials. He then held a third poll, left a 27% observation pending at +0.1 s and committed 19% from another engine at +0.9 s. The saved timestamp decoded to +0.0 s. Completion, stop or expiry followed by release restored 27% through two reopens in 27/27 cases. Actual pruning changed [73, 19] to [27] before release in 9/9 cases. Eighteen real-clock simulations also lost the newer observation. All 27 controls separated by more than two seconds kept 19%. Comparing the precise pending value to a whole-second disk value reverses their order.

**CX21 · P1 · Late export after successful sibling reconnect.** [Sophia Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-9) passed all eight original CX19 cases, 16 save controls, 36 later-action cases and a 30-second timer. Hold a Claude export at 24% used while another engine saves 74% for that account. Reconnect its sibling successfully, then release the older export. The pinned headline changed from 26% to 76% left through two reopens even though the trend ended at 74% used. No-edit and rename controls kept 26%. The reload refreshes the disk revision, then a late response can replace the current snapshot without the recency check applied to the trend.

**Open.** Use the same observation order for the snapshot and series across late replies, reload and pruning. Preserve time precision through storage and prefer the durable observation on ambiguous ties. Compare subsecond, equal, adjacent-second and real-clock timings with both cache formats. Include successful and rejected reconnects, a rename, no edit, actual pruning, stop and release in both orders. Require the newest applicable point, headline and chart to agree immediately and after two reopens. Preserve older valid in-window points. Both failures concern the same obligation to protect newer saved readings, so CX21 adds a distinct check under ST-74.

#### ST-69 · P2 · The profile itself is protected, with a linked hold on pending observations

**Alexander Hayes** · [Principal engineer](03-PRINCIPAL-ENGINEER-REVIEW.md#round-9) · `ProfileStore.swift:86–115` · `UsageMonitorEngine.swift:593–614,838–852`

**Partial.** Hayes passed 140 stale metadata cases, 12 reorder saves and 60 additional controls. [Sterling](02-CTO-REVIEW.md#round-9) passed 114 checks plus 16 rejected metadata saves. [Lawson](05-QA-REVIEW.md#round-9) verified 220 rejections and [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-9) passed 80 stale edits and 16 unchanged controls. [Brooks](08-RELIABILITY-REVIEW.md#round-9) passed 16 conflicts and two reorder controls but reproduced REL-23 after rejected reconnect. Repeat that rejection with a pending observation inside the same second, then verify profile bytes, order, owner and the latest sibling reading before and after restart. The linked loss remains counted under ST-74.

#### ST-46 · P1 · Restored history can identify the wrong account

**Catherine Blackwood** · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-9) · `AccountProfile.swift:21–32` · `UsageMonitorEngine.swift:204–219,237–252,530–542` · `AccountCardView.swift:223–232`

**Verified scope.** Local snapshots without the expected source tag are held until verification. Blackwood passed 384 prior-writer cases, [Morgan](04-CISO-REVIEW.md#round-9) 312 and [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-9) 360 migrations and 336 tagged controls. [Laurent](06-UX-UI-REVIEW.md#round-9) verified that untagged automatic and custom Codex readings stayed hidden offline. A successful check started a fresh 41% series. The previous quota migration case passes. Historical data still has two paths to misattribution.

| Scenario | Independent evidence |
|---|---|
| A different person signs in at the same source | [Sterling, CTO-21](02-CTO-REVIEW.md#round-9) polled Work at 73% without a saved email, removed the cache row and returned Personal at 91% in a later bucket. All 24 unchanged-profile cases joined [73, 91]. Round 8 kept only [91]. All 40 changed-folder controls passed. [Hayes, PE25](03-PRINCIPAL-ENGINEER-REVIEW.md#round-9) reproduced 23 → 95 in 36 Codex/Muse cases. Twelve intact-cache controls rejected the change and 48 same-owner controls kept both points. Morgan also reproduced this after an offline poll with Cockpit. |
| A replacement email or provider keeps the same source | Blackwood observed Work’s 55% before and after an offline check, then [55, 61] under Personal in all 36 trials, including 12 automatic connections. All 12 intact-cache controls excluded Work. [Brooks, REL-24](08-RELIABILITY-REVIEW.md#round-9) reproduced 11 → 91 in 36 cases. Morgan observed 18 changed-email and 12 changed-provider failures. Sterling reproduced 48 combined failures. |
| The chart and its accessible description mislead | [Foster, AX-16](09-ACCESSIBILITY-REVIEW.md#round-9) reproduced 11 → 91 in eight offline-first and four direct cases. The headline correctly showed 9% left, yet the expanded chart and “Highest usage trend” accessibility value included both accounts. [Mitchell, CX22](11-CUSTOMER-SUPPORT-REVIEW.md#round-9) reproduced 12 → 91 with automatic and custom folders after two reopens. This is accessibility-tree evidence. Live speech remains untested. |
| Only an older history file is restored | [Bennett, PRD-25](10-PRODUCT-REVIEW.md#round-9) restored Work’s Round 7 history under Personal’s verified 9%-left snapshot. Both modes displayed [11] then [11, 91] through two reopens. [Lawson, QA-R9-02](05-QA-REVIEW.md#round-9) reproduced 28 → 11 in all 20 older-writer cases. Twenty newer controls excluded Work. Changing the email with no cache also mixed 73 → 11 in 8/8 cases. |

**Open.** A matching local source can admit an ordinary series even when the provider or account changes. Conversely, a current snapshot can authorize unrelated older history without its own source evidence. Require independent evidence for the series, including provider, verified account or selector and source. Withhold uncertain samples separately. Retest direct and offline-first polling, switched and unchanged owners, history-only restore, both older writers, changed providers, automatic folders and Cockpit. Inspect disk, chart endpoints and accessible text through two reopens. Require only the replacement’s verified points while preserving ST-76’s matching history.

#### ST-76 · P0 · A successful poll before cache repair can erase an earlier verified series

**Charlotte Bennett** · [Product](10-PRODUCT-REVIEW.md#round-9), Catherine Blackwood · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-9) · `UsageMonitorEngine.swift:237–269,575–586,628–638` · `UsageHistoryStore.swift:197–221`

**Verified scope.** Bennett passed PRD-24 in both headline modes and all six offline retries. [Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-9) passed 80 matching cases, [Laurent](06-UX-UI-REVIEW.md#round-9) confirmed 33 → 62 → 41 on the chart and [Foster](09-ACCESSIBILITY-REVIEW.md#round-9) verified 11 → 91 through two reopens. [Sterling](02-CTO-REVIEW.md#round-9) passed 80 unchanged-account trials but rated the broader correction Partial because of CTO-21, counted under ST-46.

**Reproduction and impact.** Keep the account unchanged. Save 55%, damage the snapshot cache, then poll successfully at 61%. Confirm [55, 61] on disk. Remove the damaged cache or replace it with an empty or sibling-only map. Run Retry Cleanup. Blackwood’s 96 trials immediately shrank to [61] and stayed there through two reopens on both revisions. Restoring a matching cache preserved both points in 32 controls. All 160 original recovery cases passed.

- [Lawson, QA-R9-01](05-QA-REVIEW.md#round-9) observed all 40 delayed removals or empty replacements lose 73 from [73, 91] on cleanup or quit. The other 100 cases passed and the paused sibling retained 73.
- [Brooks, REL-25](08-RELIABILITY-REVIEW.md#round-9) saw [8, 9, 11, 91] shrink to [91] in all 96 delayed partial repairs. All 32 complete repairs and 192 original controls passed.
- [Morgan](04-CISO-REVIEW.md#round-9) passed 60 unchanged-owner controls. When reopening already hid 55%, another refresh from 61 to 62 in the same interval erased 55 from disk in six cases per revision. Repair before 61 or restoring the original cache preserved 55 on this build.

**Open.** Recovery uses the last sample to identify the whole series. A reading taken while the cache is damaged identifies only itself. Once a current reading exists, cleanup discards the withheld earlier points. Validate the older series independently before merging the recovery point. Replay both repair orders, both sides of a 20-minute boundary, offline checks, retry, stop, two reopens and genuine expiry. Verify all unexpired matching samples on disk and in the chart. Repeat ST-46’s owner changes to exclude foreign samples.

### Verified correction and repeat checks

**ST-77 · Marcus Chen.** [Chen](07-PERFORMANCE-REVIEW.md#round-9), [Sterling](02-CTO-REVIEW.md#round-9) and [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-9) verified the pooled warm debug refresh limit across all four loads. The engine now reuses source fingerprints at `UsageMonitorEngine.swift:298–308`. The [matched trials](Evidence/Performance/r9/README.md) use identical tagged stores to keep starting readings visible on every build. The earlier untagged miss remains recorded separately. No isolated timing gain is assigned to one change.

| 48 accounts × 24 samples | Paired trials | Median refresh | Change | Slower pairs |
|---|---:|---:|---:|---:|
| Against Round 7 | 10 | 3.628 → 3.716 ms | +2.42% | 38/60 |
| Against Round 8 | 4 | 3.831 → 3.499 ms | −8.67% | 6/24 |

Chen’s separate 12 alternating pairs per comparison measured +1.79% and −6.64%. The [archived trials](Evidence/Performance/r9/comparison.log) retain three individual misses versus Round 7 at 24 samples, one with 12 accounts and two with 48. Chen’s separate 48 × 144 trial also missed at +13.87% before repeats of +3.16%, +1.40% and −0.11%. Pooled reopening at 48 × 24 rose 8.76% against Round 7. The [store audit](Evidence/Performance/r9/audit.log) and Chen’s report cover 5,184 stores and 62,208 candidate source bindings. These results concern warm debug refresh, with release memory, interactive stalls and energy still unmeasured.

- **ST-70, ST-72 and ST-73.** [Foster](09-ACCESSIBILITY-REVIEW.md#round-9) passed 156 retry checks and eight helper states. [Laurent](06-UX-UI-REVIEW.md#round-9) repeated the bundled and absent helper checks across both folders and appearances.
- **ST-71.** Chen reproduced 38 and 146 changes with one history save per ordinary batch. Changing a folder still published one empty map. No customer impact was measured for that separate action.
- **ST-75.** Laurent passed 16 initial balance views with 161 points of content in 170. Foster verified all 64 initial layouts. Eight of 624 exact-zero assertions missed by less than 0.26 points after collapse. Laurent also saw offsets after collapse and the missing top inset after search clear. Neither reported clipping.

### Recommendations and evidence limits

[Laurent](06-UX-UI-REVIEW.md#round-9) recommends mentioning automatic launch checks and ⌘R for enabled accounts. [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-9) recommends advising users to restore the profile, cache and history files from one backup while closed. Both apply to `README.md:23,41–42` and stay outside the confirmed count.

The [initial trial](Evidence/r9/trial.log) had five failed assertions across two methods before the positive fixtures supplied source tags. The [rerun](Evidence/r9/trial2.log) and [four final suites](Evidence/r9/) each recorded 204 passing methods. The archive check matched all four suites and 72 performance hashes. Comparing against later working files stopped at the changed accessibility harness. A separate read of the `7e5526a` source and archived `2bb8742` harnesses matched all 41 source and harness hashes and one debug core across eight receipts. The [controls log](Evidence/r9/controls.log) retains two false privacy press returns. Actual keyboard and VoiceOver input, provider and Keychain access, backup rollback, supported systems, distribution signing and notarization remain unverified.

## Round 10 · Independent decisions at `0579243`

**Blocked · VERIFICATION INCOMPLETE.** The eleven reports contain 36 decisions on eight prior IDs. Twelve were Verified, thirteen Partial and eleven Open. Four prior closures passed repeat checks. The other 69 retain their earlier scope. One new defect, ST-78, brings the total to **78 confirmed, 73 verified within scope and five unresolved**.

| Severity | Registered | Verified within scope | Partial | Open | Active failures and holds by current impact |
|---|---:|---:|---:|---:|---:|
| P0 | 10 | 8 | 0 | 2 | 1 |
| P1 | 37 | 36 | 0 | 1 | 2 |
| P2 | 25 | 23 | 1 | 1 | 2 |
| P3 | 6 | 6 | 0 | 0 | 0 |
| All | 78 | 73 | 1 | 4 | 5 |

ST-74 retains its original P0 classification in the index. Its earlier data-loss cases passed this round. Its remaining tied-export error is P1. The active P0 is ST-76. ST-46 is P1, ST-69 is a linked P2 hold and ST-78 is P2. Source lines below use `0579243`, with evidence archived at `64f4110`. The first named reviewer owns each independent recheck. Independent simulations can overlap and counts are not added across reports.

### Unresolved corrections

#### ST-76 · P0 · A replacement within the same 20-minute interval erases earlier verified history

**Charlotte Bennett** · [Product](10-PRODUCT-REVIEW.md#round-10) and Catherine Blackwood · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-10) · `UsageMonitorEngine.swift:237–271,339–344,596–609` · `UsageHistoryStore.swift:240–258`

**What passed.** Bennett retained [73, 91] in eight damaged-cache cases. [Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-10) passed 192 delayed repairs, [Morgan](04-CISO-REVIEW.md#round-10) passed 18 reproductions and 144 expanded cases and [Laurent](06-UX-UI-REVIEW.md#round-10) confirmed seven chart and disk cases. Blackwood’s 96 original failures cleared. A new point in a later interval retained the previous series in all 384 comparisons across four providers.

**Reproduction and impact.** Save 55% and then 59% in the next 20-minute interval. Damage the snapshot cache and poll 61% three seconds after 59%. Disk correctly holds [55, 61]. Repair the cache and retry or quit. All 384 of Blackwood’s same-interval cases lost 55 and stayed at [61] through two reopens. Even restoring the original cache failed. The newest value should replace only 59.

| Independent reviewer | Additional evidence |
|---|---|
| Victoria Sterling · [CTO-22](02-CTO-REVIEW.md#round-10) | All 48 same-interval repairs after polling lost 31 from [31, 91]. A later 92 left [92]. All 16 before-poll repairs and 64 later-interval cases passed. |
| Rebecca Lawson · [QA-R10-01](05-QA-REVIEW.md#round-10) | All 256 damaged cases reduced [73, 91] to [92] on the next check. All 64 intact controls retained [73, 92]. The 400 earlier repair cases passed. |
| Nathan Brooks · [REL-28](08-RELIABILITY-REVIEW.md#round-10) | All 256 same-interval cases lost earlier points across both stop orders and four repair choices. All 256 cross-interval repairs passed. Four additional Codex and Muse cases lost 11 from [11, 91] after full restoration. |
| Amelia Foster · [Accessibility](09-ACCESSIBILITY-REVIEW.md#round-10) | All 24 same-interval cases lost an earlier point. In ten expanded failures both the chart and “Highest usage trend” disappeared. Forty other cases passed. |

**Open.** The newest ordinary sample carries the source and identity for the preceding series. The merge drops this sample when a recovery point replaces its interval. The recovery point identifies only itself. At the next read, the older samples lack ownership evidence. Transfer the verified identity and source to the last surviving ordinary point before discarding its successor. Repeat both interval orderings, repair before or after stop, full, missing, empty and sibling-only cache repairs, cleanup, expiry and two reopens. Require the correct disk series, visible chart and accessible endpoints. Exclude changed owners and unverified older series under ST-46.

#### ST-46 · P1 · The first verified owner can remain unset after upgrade

**Catherine Blackwood** · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-10) · `UsageMonitorEngine.swift:237–267,579–609,651–681`

**What passed.** Blackwood passed 304 account and source controls and 24 history-only restores. [Bennett](10-PRODUCT-REVIEW.md#round-10) verified independent series checks across three writer generations. [Foster](09-ACCESSIBILITY-REVIEW.md#round-10) cleared all 12 AX-16 cases. [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-10) passed 904 polled restores and 16 history-only cases. The known-owner chart, accessible description and earlier restore cases pass within those fixtures.

**Upgrade and second cache loss.** Start with an unnamed Codex or Muse profile from `efd775d` or `4c8e2c8`. Poll Work at 73%. The new reading replaces the unverified series but the saved identifier remains empty. Remove the snapshot row and poll Personal at 91% from the same folder. Blackwood’s 32 direct and offline-first cases persisted [73, 91] through two reopens. Keeping the cache prevented mixing.

- [Sterling, CTO-23](02-CTO-REVIEW.md#round-10) found 32 unbound profiles from the original writer and 24/24 mixed series after cache removal. Eight intact controls rejected Personal. [Brooks, REL-27](08-RELIABILITY-REVIEW.md#round-10) confirmed 36 missing bindings and 12 mixed switches.
- [Hayes, PE25](03-PRINCIPAL-ENGINEER-REVIEW.md#round-10) found 96 unbound upgrades from Round 9 when the initial cache was absent. A second loss mixed 42 → 95 in 36/36 switches. Twelve intact controls rejected the switch and 48 same-owner controls retained both readings. His 96 upgrades with intact initial cache passed. Initial cache state explains the difference between writer controls.
- [Lawson, QA-R10-02](05-QA-REVIEW.md#round-10) confirmed 12 older-writer failures. [Laurent](06-UX-UI-REVIEW.md#round-10) saw B’s correct 59% left alongside A’s 33 → B’s 41 in the chart and accessibility text in both appearances, including automatic and custom folders.
- [Morgan](04-CISO-REVIEW.md#round-10) reproduced 24 mixed upgrades after cache removal and an offline poll. All 24 intact controls rejected Personal. She also reproduced **Cockpit selector reuse** with an intact cache. Directory discovery saved `Org` as the identifier. Switching the email behind that same selector in the same file joined 55 → 61 in 12/12 trials. All 36 blank, email-bound or matching controls passed. See `AccountDiscovery.swift:111–117` and `AntigravityProbe.swift:45–63`. ST-57’s earlier case used different selectors sharing one email. This check concerns an unchanged selector with a different owner.

**Open.** Marking an uncertain series for replacement suppresses recording its first verified owner. Cleanup then clears the guard without committing that owner. Persist the new binding independently of removing old observations. For discovered Cockpit profiles, check the verified email as well as the exact selector when both are available. Retest two successive cache losses across the original and intermediate writers, retained or missing initial cache, offline-first, direct, paused and denied-write cases. Require durable Work identity and a rejected unexpected switch. Check same-selector email changes separately even with intact caches. Verify the profile bytes, chart, accessible value and disk after two restarts.

#### ST-74 · Registered P0 · Remaining P1 · Equal capture times split the headline from the chart

**Catherine Blackwood** · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-10) · `claude-statusline.py:74` · `UsageMonitorEngine.swift:519–524,589–594,862–870` · `ProfileConflictTests.swift:560–581`

**What passed.** Blackwood passed all 120 REL-23 comparisons covering subsecond, tied, adjacent-second and real-clock pending observations, stop and pruning. [Brooks](08-RELIABILITY-REVIEW.md#round-10) passed 288 and [Morgan](04-CISO-REVIEW.md#round-10) passed 192. [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-10) verified that an older CX21 response kept 26% left and a newer one updated to 8%. Disk merge ordering now passes those checks.

**Remaining failure.** Hold a Claude export at 24% used, commit 74% for the same capture second, reconnect a sibling and release the first response. Both cache formats and headline modes showed 76% left alongside 74% used through two reopens. Blackwood passed 76/80 export cases. All four failures were ties. The bundled helper records whole seconds, so separate exports can share a timestamp.

- [Sterling, CTO-24](02-CTO-REVIEW.md#round-10) found 24 forced and 24 real-clock ties among 300 exports, including expiry as the intervening event. [Hayes, PE26](03-PRINCIPAL-ENGINEER-REVIEW.md#round-10), Morgan and [Brooks, REL-26](08-RELIABILITY-REVIEW.md#round-10) each reported four failed ties.
- [Lawson, QA-R10-03](05-QA-REVIEW.md#round-10) passed all 48 older/newer controls. Ten of 24 ties failed, including rejection followed by expiry. [Mitchell, CX23](11-CUSTOMER-SUPPORT-REVIEW.md#round-10) reproduced the pin change four times. Tightest selected Personal at 58% instead.
- [Bennett, PRD-26](10-PRODUCT-REVIEW.md#round-10) reproduced the error during ordinary polling. An 11% export tied with committed 91% yielded 89% left alongside a chart ending at 91% used. This overstates remaining capacity by 80 percentage points.

**Open.** Delivery rejects strictly older successes but admits equal captures. Chart updates require a newer capture. Disk merge already prefers the committed successful reading on ties. Use that same rule before publishing either value. Keep failure reporting intact. Retest direct and held exports, both menus, both formats, success, rejection plus expiry and no edit. Include identical, conflicting, adjacent-second and subsecond values. Require 26% left and 74% used for the original tie through two reopens.

#### ST-69 · P2 · Metadata passes, linked verification remains partial

**Alexander Hayes** · [Principal engineer](03-PRINCIPAL-ENGINEER-REVIEW.md#round-10) · `UsageMonitorEngine.swift:810–818,862–870`

[Brooks](08-RELIABILITY-REVIEW.md#round-10) verified 16 conflicts, two reorder saves and 72 rejected reconnects. Hayes passed 140 metadata conflicts plus reorder, removal and edit controls. [Sterling](02-CTO-REVIEW.md#round-10) passed 114 checks. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-10) passed 80 stale edits, 16 unchanged controls and 30 rejected REL-23 edits. [Lawson](05-QA-REVIEW.md#round-10) also preserved metadata in 150 stale edits and 30 rejected reconnects, but a tied export after rejection and expiry failed. Keep the wider check **Partial** until the linked ST-74 retest verifies both the original profile and the latest committed reading. The display failure is counted once.

### ST-78 · P2 · Account-switch instructions lead to an edit that cannot switch owners

**Sophia Mitchell** · [CX24](11-CUSTOMER-SUPPORT-REVIEW.md#round-10) and Isabella Laurent · [UX](06-UX-UI-REVIEW.md#round-10) · `README.md:23` · `AccountSetupDraft.swift:145–152,190–197` · `AccountConnection.swift:94–111`

- **Reproduction and impact** — Bind Work on the first automatic or custom Codex folder check. Switch the local sign-in to Personal and follow the upgrade advice to edit. Saving the same folder preserves Work’s identifier. A changed folder with another email fails owner verification. Adding the same source fails duplicate validation. A returning user cannot complete the recommended recovery. Mitchell succeeded by adding Personal from a separate folder.
- **Cause and severity** — The guidance treats a local sign-in change as an editable property of an existing verified account. The product deliberately preserves ownership. Laurent identified a P3 documentation problem. Mitchell demonstrated a blocked recovery path in both folder modes, supporting one P2 usability defect.
- **Open · correction and verification** — Explain how to sign back into Work or add Personal with its own profile folder. Preserve the duplicate and identity checks. Repeat both discovery modes, confirm the revised advice matches the available controls, and verify the two profiles retain separate readings through restart. Retain the accurate three-file restore guidance.

### Verified repeat checks and evidence limits

- **ST-71 and ST-77.** [Chen](07-PERFORMANCE-REVIEW.md#round-10) reproduced 38 and 146 notifications at 12 and 48 accounts, one history save per healthy batch and no empty wait publications. The first identity binding added two notifications once. All [pooled warm debug refreshes](Evidence/Performance/r10/README.md) met the 10% limit. At 48 × 24, refresh rose 8.28% versus Round 7 and 5.90% versus Round 9. Chen’s separate seven-trial comparison rose 8.07% versus Round 7. Seven archived individual workload medians missed the limit. CPU rose 13.43% and reopening rose 19.16% at 48 × 24 versus Round 7. Production latency and frame impact remain unmeasured.
- **ST-73 and ST-75.** [Laurent](06-UX-UI-REVIEW.md#round-10) passed eight Claude setup checks and 16 initial balance layouts. The 161-point content fit 170 points. Minor scroll offsets after collapse and search clearing did not clip content.
- **Archive.** The [first trial](Evidence/r10/trial.log) recorded 113 failed assertions in 209 tests and [trial two](Evidence/r10/trial2.log) recorded two in 210. [Trial three](Evidence/r10/trial3.log) passed. The [four final logs](Evidence/r10/) each match all 210 distinct methods in the [test matrix](14-TEST-MATRIX.md#round-10-test-supplement). A frozen comparison verified 77 performance hashes, 41 source and harness hashes and a shared debug core across eight receipts. The [controls log](Evidence/r10/controls.log) retains two false privacy press returns. Live assistive input, provider and Keychain access, platform coverage, energy and endurance, installed rollback, distribution signing and notarization remain open. No later revision receives credit here.

## Round 11 · Independent decisions at `1f4a040`

**Blocked · VERIFICATION INCOMPLETE.** The eleven reports contain 41 decisions on seven IDs. Twenty were Verified, fourteen Partial and seven Open. The register maps CX24 and CX-24 to ST-78. That correction passes. Of **78 confirmed defects, 74 have scoped independent verification and four remain unresolved**. The separate Round 12 observation below is excluded.

| Severity | Registered | Verified within scope | Partial | Open | Active failures and holds by current impact |
|---|---:|---:|---:|---:|---:|
| P0 | 10 | 8 | 0 | 2 | 1 |
| P1 | 37 | 36 | 0 | 1 | 2 |
| P2 | 25 | 24 | 1 | 0 | 1 |
| P3 | 6 | 6 | 0 | 0 | 0 |
| All | 78 | 74 | 1 | 3 | 4 |

The current P0 is ST-76. ST-74 retains its original P0 in the index and a P1 residual for the contradictory display. ST-46 is P1 and ST-69 remains a linked P2 hold. The index preserves individual decisions, including passes with narrower fixtures than the failing cases. Counts from different simulations may overlap. The first named reviewer owns the independent retest.

### Unresolved corrections

#### ST-76 · P0 · An earlier export or a second cache outage can erase a valid interval

**Charlotte Bennett** · [PRD-28](10-PRODUCT-REVIEW.md#round-11) and Nathan Brooks · [REL-31](08-RELIABILITY-REVIEW.md#round-11) · `UsageMonitorEngine.swift:247–269,283–288,347–364,682–684`

**What passed.** Transferring the ownership marker protects the preceding ordinary series when a newer poll replaces the latest 20-minute interval. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-11) verified 384 former failures and 384 controls, [Lawson](05-QA-REVIEW.md#round-11) passed 352 repair cases and [Morgan](04-CISO-REVIEW.md#round-11) passed 288 overlapping repairs. [Foster](09-ACCESSIBILITY-REVIEW.md#round-11) verified the 24 earlier failures, 40 controls and all 36 expanded chart descriptions. These checks establish correct handling of newer readings in a single outage.

**Earlier and tied captures.** Save [73, 80] across a 20-minute boundary, damage the snapshot and replay the original 73. Bennett’s 12 variants all reopened with only [73]. [Sterling, CTO-25](02-CTO-REVIEW.md#round-11) delivered 24% captured before the first point of [31, 74]. All 24 cases retained only [24], including full cache restoration. Another 48 earlier or tied captures displaced the committed 74. All 24 newer controls correctly retained [31, 24]. [Hayes, PE28](03-PRINCIPAL-ENGINEER-REVIEW.md#round-11) lost 55 in 36 older, tied or preceding-interval cases across three reopens. All 12 newer controls passed. A replay cannot establish that a committed observation is obsolete.

**Second outage.** Brooks recovered 12% during a first cache failure, repaired it, saved 53% in the next interval, then damaged the cache and recorded 92% in a third interval. All 64 cases immediately lost the middle 53% on disk and retained [12, 92] through repair and two reopens. Both first-repair orders failed. All 192 controls passed, as did his original 256 overlapping and 256 separate-interval trials.

**Open.** The merge keeps only stored intervals preceding the first incoming one. A retained recovery point can precede a valid ordinary point, and arrival order can differ from capture order. Merge by interval and compare actual capture times within each interval. Prefer the verified committed point on conflicting ties. Retain each later interval and its ownership evidence. Replay both failures with one and two outages, before and after stop, every cache repair choice, changed owners, both formats and real expiry. Require [73, 80] and [12, 53, 92] respectively on disk, chart and restart, with no foreign points.

#### ST-74 · Registered P0 · Remaining P1 · An interrupted export can contradict the latest verified sample

**Catherine Blackwood** · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-11) · `ClaudeProbe.swift:14–33` · `UsageMonitorEngine.swift:228–229,287–298,539–546,588–615,882–897`

**What passed.** A usable saved snapshot now wins on an equal capture time. Blackwood passed all 80 original held exports, 120 ordering checks and 160 expiry controls. [Morgan](04-CISO-REVIEW.md#round-11) verified 256 timing and 160 stale-write controls. [Sterling](02-CTO-REVIEW.md#round-11) cleared CTO-24 in 600 checks. These controls kept the current snapshot available at comparison time.

**Reproduction.** Save 14% then 74% used. Remove the cache and reopen or simulate an unavailable export. Return 24% with the same capture time as 74% or one second earlier. All 36 of Blackwood’s interrupted cases persisted 24% alongside [14, 74] through two reopens. Remaining mode showed 76% left instead of 26%. All 16 uninterrupted controls and 12 genuinely newer recoveries agreed. Another 48 held responses reproduced the split after unavailability and expiry, including 12 rejected reconnects.

| Reviewer | Distinguishing evidence |
|---|---|
| Charlotte Bennett · [PRD-27](10-PRODUCT-REVIEW.md#round-11) | Both menu modes persisted 89% left beside a 91%-used trend after an invalid export or snapshot removal. The original six file checks and 30 timing controls passed. |
| Nathan Brooks · [REL-29](08-RELIABILITY-REVIEW.md#round-11) | All 64 interrupted older or tied exports contradicted history. All 40 newer controls advanced. The original 96 delayed exports and 288 pending checks passed. |
| Victoria Sterling · [CTO-26](02-CTO-REVIEW.md#round-11) | Forty interrupted cases failed and 32 direct or newer controls passed. Eight older-after-stale cases regressed from Round 10. |
| Alexander Hayes · [PE26](03-PRINCIPAL-ENGINEER-REVIEW.md#round-11) | All eight conflicts failed after an invalid export and sibling reconnect. Eight identical or newer controls passed. A single account reproduced the split after cache loss. |
| Rebecca Lawson · [QA-R11-01](05-QA-REVIEW.md#round-11) | All 44 interrupted cases failed, including 12 rejected sibling edits. Forty intact-cache or newer controls agreed. |
| Sophia Mitchell · [CX25](11-CUSTOMER-SUPPORT-REVIEW.md#round-11) | All four interrupted exports failed. Eight uninterrupted or newer controls passed. The earlier 48 export cases still passed. |
| Isabella Laurent · [UX](06-UX-UI-REVIEW.md#round-11) | The card showed 89% left while its chart and accessible description ended at 91% used. Two delayed restores also showed an older 55% snapshot beside a newer 91% sample. All 24 interval sets survived. Her ST-76 Partial records the restore ordering. The displayed contradiction belongs here, separate from loss of a point. |

**Open.** Delivery compares times only with a usable snapshot, while recording a chart point requires a newer capture. Restoration can also admit an older snapshot beside later history. Compare incoming and restored values with the latest verified observation for that owner and applicable quota window. Withhold contradictory quota until a consistent update. Preserve the failed-check state and any valid independent window. Retest missing, empty, invalid and stale responses, tied, older and genuinely newer captures, expiry, both menu modes and two reopens. Inspect the saved files, card, menu and accessible trend together.

#### ST-69 · P2 · Metadata survives rejection, but an interrupted poll can still mislead after it

**Alexander Hayes** · [Principal engineer](03-PRINCIPAL-ENGINEER-REVIEW.md#round-11) · `UsageMonitorEngine.swift:539–546,610–615,882–897`

**Partial.** [Sterling](02-CTO-REVIEW.md#round-11), [Morgan](04-CISO-REVIEW.md#round-11) and [Brooks](08-RELIABILITY-REVIEW.md#round-11) verified the original profile and sibling checks. Hayes passed 140 metadata conflicts and his local controls. [Lawson](05-QA-REVIEW.md#round-11) passed 150 stale changes and 30 rejected reconnects. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-11) passed 80 stale edits and 16 unchanged saves. Interrupted checks after rejection still triggered ST-74 in both reviewers’ follow-ups. [Laurent](06-UX-UI-REVIEW.md#round-11) preserved the renamed pin but saw 89% pinned and a switch to Other in Tightest. Both controls selected Work at 9%. Repeat interrupted polling after rename and rejection with expiry, checking the profile bytes, saved reading and both headlines. Keep the shared reading failure counted under ST-74.

#### ST-46 · P1 · A Cockpit upgrade can assign the previous owner’s series to a reused key

**Catherine Blackwood** · [Chief](12-CHIEF-ADVERSARIAL-REVIEW.md#round-11) and Evelyn Morgan · [CISO](04-CISO-REVIEW.md#round-11) · `UsageMonitorEngine.swift:150–165,247–259,575–581,603–627` · `AccountProfile.swift:108–112`

**What passed.** Blackwood passed 288 prior-writer cases and 108 additional cache-loss cases. [Sterling](02-CTO-REVIEW.md#round-11) passed 72 upgrade reproductions and 144 Cockpit trials. [Lawson](05-QA-REVIEW.md#round-11) passed 120 migration and 104 ownership cases. [Laurent](06-UX-UI-REVIEW.md#round-11) passed 48 cases and [Foster](09-ACCESSIBILITY-REVIEW.md#round-11) confirmed the earlier accessibility cases plus 24 switches. [Bennett](10-PRODUCT-REVIEW.md#round-11) passed four generations of history-only restores. Binding an identified first poll and upgrading a record containing only a selector exercise different states.

**Failure condition.** Use the actual `0579243` development writer to discover Work under `Org` and save 55% used. Keep the key and file but return Personal at 61% on the first check after upgrade. Morgan’s 12 cases bound Personal’s email and persisted 55 → 61 across two reopens with intact, absent or empty caches. Checking Work first prevented mixing. This is a confirmed prior-writer migration defect. Exposure in a publicly distributed version has not been established.

- [Hayes, PE27](03-PRINCIPAL-ENGINEER-REVIEW.md#round-11) observed 16/16 switches retain 23 → 95, including four with Work’s email still cached. All 16 matching controls kept 23 → 57.
- [Brooks, REL-30](08-RELIABILITY-REVIEW.md#round-11) reproduced [11, 91] in eight intact or missing-cache cases. All 96 earlier-writer controls passed.
- [Mitchell, CX26](11-CUSTOMER-SUPPORT-REVIEW.md#round-11) upgraded `4c8e2c8` through `0579243`, recorded Work at 42% and switched to Personal before the first new check. In 64 of 80 cases Work showed 9% left and 42 → 91. The 16 selector-only variants carried forward unproven history. Her 80 direct upgrades with an identified first poll passed.

**Open.** A selector alone can admit a saved series before binding the newly reported email. The next ordinary point then identifies the whole series as the new owner’s. Check any previously verified email before binding. Keep selector-only history separate when continuity is unknown. Repeat direct and staged upgrades from the actual writer, with intact, absent and empty cache rows, switching before the first check and after a same-owner check. Verify email, exact selector, series and visible account across two reopens. Keep valid histories with the proven owner, including after denied writes and repeated repairs.

#### ST-78 correction verified

**Sophia Mitchell** · [CX24](11-CUSTOMER-SUPPORT-REVIEW.md#round-11) · `README.md:23`

Following the revised advice, Mitchell signed back into Work and used Add Account with a separate Personal folder. The two accounts retained 88% and 9% left through two reopens in automatic and custom modes. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-11) confirmed both recovery routes and duplicate and cross-owner rejection in eight cases. [Brooks](08-RELIABILITY-REVIEW.md#round-11) verified 48 switches. [Laurent](06-UX-UI-REVIEW.md#round-11) checked that the text names the observed actions. The Cockpit migration failure above concerns state inherited before this recovery flow.

### Performance and verification limits

[Marcus Chen](07-PERFORMANCE-REVIEW.md#round-11) verified ST-71 and ST-77 using frozen executables and a separate build of the 25 core files. Healthy batches produced 38 and 146 changes at 12 and 48 accounts, zero empty wait emissions and one history save. The first identity binding added two notifications once. The [pooled warm debug comparisons](Evidence/Performance/r11/README.md) at 48 × 24 showed +8.75% against Round 7 and −0.46% against Round 10. Chen’s independent repeats measured +9.80% and +3.78% respectively. Three of his seven Round 7 comparisons exceeded the limit. Reopening rose 15.04% and CPU rose 11.72% in the archived comparison against Round 7. These timings do not establish user-perceived latency.

**Excluded comparisons.** Both original-build trials at 144 samples failed timestamp checks. Across 5,760 stores, three baseline stores had 108 history timestamps one second later than their snapshots. All 69,120 candidate bindings and fractional timestamps matched. Keep the [interrupted results](Evidence/Performance/r11/README.md#interrupted-original-comparisons) separate from the qualifying pairs. No passing original 144-sample timing comparison is claimed.

The [four archived suites](Evidence/r11/) each match 213 distinct methods in the [matrix](14-TEST-MATRIX.md#round-11-test-supplement). A separate audit compared 41 source and harness hashes to `1f4a040` and the archived fixtures at `6891409`, confirmed a shared core across eight receipts and verified 86 performance hashes. The [controls log](Evidence/r11/controls.log) retains two false privacy press results despite state changes. Live keyboard and VoiceOver, actual providers, Keychain protection and migration, device and OS coverage, sustained load, installed rollback and release signing remain unverified.

## Round 12 · Independent decisions at `c5bc2be`

**Blocked · VERIFICATION INCOMPLETE.** The eleven reports record 39 table decisions on seven existing IDs. There were 28 Verified, ten Partial and one Open. Across all rounds, **82 confirmed defects have 77 scoped independent verifications and five open findings**. Four earlier defects passed their targeted retests, ST-77 reopened and ST-79 through ST-82 entered the count.

| Severity | Registered | Verified within scope | Partial | Open | Open IDs |
|---|---:|---:|---:|---:|---|
| P0 | 10 | 10 | 0 | 0 | None |
| P1 | 38 | 37 | 0 | 1 | ST-79 |
| P2 | 26 | 24 | 0 | 2 | ST-77, ST-80 |
| P3 | 8 | 6 | 0 | 2 | ST-81, ST-82 |
| All | 82 | 77 | 0 | 5 | Five distinct causes or correction scopes |

**How the register resolves Partial decisions.** The index preserves every reviewer’s original result. ST-69 and ST-74 passed the earlier edit and ordering failures. Eight Partial decisions concerned a valid surviving quota window after a reset, tracked once as ST-79. Laurent’s two Partial decisions concern the Muse label under ST-80 and Claude advice under ST-81. ST-76 passed both the replay and second-outage history failures. Distinct cases and reviewer counts may overlap across simulations. Do not total them as unique customers or tests. ST-77 measures recurring refresh time. ST-82 measures redundant first-binding notifications. The two require separate verification.

### Verified corrections and related holds

#### ST-46 · P1 · Cockpit history stays with its verified owner

**[Evelyn Morgan](04-CISO-REVIEW.md#round-12)** reproduced 12 mixed histories on Round 11. All 60 replay cases passed on this candidate. In 120 mismatched edits the files remained unchanged and 60 matching edits succeeded. [Sophia Mitchell, CX26](11-CUSTOMER-SUPPORT-REVIEW.md#round-12) went from 64 failures in 80 trials to zero. The 16 selector-only trials, 80 direct controls and 80 same-owner controls passed.

**Boundary checked.** [Victoria Sterling](02-CTO-REVIEW.md#round-12) exercised 96 upgrades from the actual `0579243` writer. [Alexander Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-12) checked 64 direct and 32 staged cases. [Catherine Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12) checked 48 direct and 64 staged cases. A cached Work email prevented Personal from inheriting the series under the same Org key. Empty, absent and key-only records started a separate series when no owner could be verified. A second cache loss and two restarts retained the binding. These are synthetic development upgrades. Installed migration and Keychain behavior remain untested.

#### ST-69 · P2 · Sibling edits and pending observations

[Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-12) passed 140 metadata conflicts, 12 reorders, six removals and 60 edit controls. [Rebecca Lawson](05-QA-REVIEW.md#round-12) passed 150 metadata edits and 30 rejected reconnects, checking the files at rejection and ownership and order at restart. Both gave Partial because a valid sibling window disappeared in eight and four affected cases respectively. The same loss occurs without any edit and has one reset-dependent cause under ST-79. [Nathan Brooks](08-RELIABILITY-REVIEW.md#round-12) passed 288 pending readings including 72 rejected reconnects. No stale edit displaced an accepted change in these trials.

**Separate availability observation.** In [Blackwood’s 320 held-response cases](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12), 24 advanced the trend but a more recent failed check kept the headline unavailable. An unchanged retry restored all 24. Rejection, rename and no edit each exhibited it. `UsageMonitorEngine.swift:957–974` compares snapshots and samples separately. Preserve both clocks in the next test. A later failure can withhold a number without overwriting history. The board has no evidence here of a wrong percentage, lost edit or lost observation. This remains a recovery check outside the verified ordering result.

#### ST-74 · Registered P0 · Interrupted exports and delayed replies

[Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12) reproduced 36 prior failures. Every corrected case withheld the conflicting 24% used, kept [14, 74] through two reopens and later accepted 95%. All 16 intact and 12 newer controls passed. [Charlotte Bennett, PRD-27](10-PRODUCT-REVIEW.md#round-12) verified eight conflicts, 30 controls and the subsequent 5% left in both menu modes. [Brooks, REL-29](08-RELIABILITY-REVIEW.md#round-12) passed 120 exports, 120 subsequent checks including 64 interruptions, and 96 delayed exports. [Lawson](05-QA-REVIEW.md#round-12) took 44 failures in 84 trials to zero and passed 240 pending-poll checks. [Sterling, CTO-26](02-CTO-REVIEW.md#round-12) corrected an expectation that every interrupted tie must show a number. She verified the waiting state, retained 74% trend and later 95% reading. An unavailable conflicting tie and a valid surviving window are different inputs. The latter still fails under ST-79. The missing-file advice is ST-81.

#### ST-76 · P0 · Earlier captures and repeated outages

[Brooks, REL-31](08-RELIABILITY-REVIEW.md#round-12) passed 64 two-outage cases, 192 controls, 512 interval repairs and 480 replays. Both stop orders kept [12, 53, 92] through two reopens. [Bennett, PRD-28](10-PRODUCT-REVIEW.md#round-12) checked [73, 80] on disk through 36 replays and 12 both-file repairs. Her 24 repeat outages kept 53 when 95 replaced 92. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12) passed all 288 cases, including the 240 that failed previously. [Amelia Foster](09-ACCESSIBILITY-REVIEW.md#round-12) checked the middle point on disk. Her 48 expanded captures exposed endpoints and gap counts only. [Isabella Laurent](06-UX-UI-REVIEW.md#round-12) retained 33 between 12 and 91 and marked Partial for the separate inactive-plan message under ST-80.

#### ST-78 · P2 · Recovery instructions retained

[Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-12) kept Work and Personal separate at 88% and 9% left. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12) checked duplicate and cross-owner rejection and two reopens in eight automatic or custom simulations. This is repeat evidence for the existing correction.

### Open failures

### ST-79 · P1 · A reset before the first read can hide a valid weekly allowance on restart

**Independent engine reviewer** · [Synthetic Claude test](Evidence/r12/IndependentSeriesCheck.swift) lines 12–31 · [Independent run](Evidence/r12/independent.log) lines 21–30 · [Hosted Codex check](Evidence/r12/ax.log) lines 190–208 · archive `90cc40b`

- **Reproduction and impact** — A two-minute-old Claude export reports 80% used in the five-hour window, which reset one minute ago, and 32% used in a weekly window that remains valid for another hour. The first refresh correctly shows 68% left and records 32. On reopen and on rereading the same export, the summary is empty. Users lose a valid weekly figure while the export is unchanged.
- **Evidence scope** — The independent second-draft run passed its unrelated ownership and outage method. Its two assertions on relaunch and reread failed within one mixed-window test. The frozen `c5bc2be` hosted dashboard separately failed one of 40 assertions. The expired Codex fixture showed “Local activity only. Live quota unavailable.” and retained Retry. It supplied an expired session, a live weekly window and a history point for the expired session. The two fixtures exercise different points in the reset sequence. Neither is a live provider or speech test.
- **Cause at `c5bc2be`** — `QuotaPresentation.swift:35–45` selects the highest current window. `UsageMonitorEngine.swift:689–699` records that selection at read time. On restore and on subsequent delivery, `UsageMonitorEngine.swift:304–307,393–415,591–600` compares the stored percentage against the highest window at the original capture time. When those windows differ, the conflict branch clears all windows. The Claude parser retains both intervals at `ClaudeProbe.swift:65–80`.
- **Open · independent verification required** — Make the consistency check account for the applicable window and its reset. Keep a valid weekly reading while excluding an expired fast limit. Replay a reset before first read, between reads and on restart, with remaining and used modes, a genuinely conflicting tie and a newer export. Check the menu, card, accessible labels, history and unchanged export after two reopens. Assign the independent engine reviewer and accessibility reviewer to retest.

**Independent reproduction.** [Hayes, PE29](03-PRINCIPAL-ENGINEER-REVIEW.md#round-12) failed all 16 affected trials with both window orders, automatic and custom folders and two headline modes. All 24 controls passed and the previous revision passed 40/40. [Lawson, QA-R12-01](05-QA-REVIEW.md#round-12) failed all 12 affected cases and passed 36 controls. [Brooks, REL-32](08-RELIABILITY-REVIEW.md#round-12) reproduced all 48 failures, passed 96 controls and 144 newer updates, and reproduced the loss in four real-time helper trials with simulated input. [Sterling, CTO-27](02-CTO-REVIEW.md#round-12), [Morgan](04-CISO-REVIEW.md#round-12) and [Mitchell, CX27](11-CUSTOMER-SUPPORT-REVIEW.md#round-12) independently saw the same loss in eight, sixteen and four affected cases. All corresponding Round 11 comparisons passed.

**Customer impact.** [Foster, AX-17](09-ACCESSIBILITY-REVIEW.md#round-12) lost the menu percentage, dashboard windows and accessible text in both privacy modes while the trend still showed 11 → 32. The 14% expired control and a newer update passed. In [Blackwood’s two-account cases](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12), Tightest switched from Work at 68% left to Other at 90% and Pinned went blank. All eight affected cases failed and all eight unexpired controls passed. `UsageMonitorEngine.swift:1156–1163` excludes an account without a current window. Require the exact selected account and percentage. Optional comparisons in `SeriesRecoveryTests.swift:152–159` can pass if the headline is empty.

### ST-80 · P2 · Repairing an active Muse account can report an inactive subscription

**Sophia Mitchell** · [CX28](11-CUSTOMER-SUPPORT-REVIEW.md#round-12) · [Isabella Laurent](06-UX-UI-REVIEW.md#round-12) · `UsageMonitorEngine.swift:304–307,406–415,757–766` · `QuotaPresentation.swift:4–9` · `AccountCardView.swift:176–179` · `SettingsView.swift:218–225`

- **Reproduction and impact** — Interrupt a simulated active Muse Power save after writing history and before replacing the cache. Browser and CLI cards reported no active subscription through two reopens. Laurent restored a 55% cache after a 91% reading. Both appearances showed the same warning as the inactive control while polling, and Settings said “Inactive plan”. A fresh 92% reading restored 8% left. A customer could change the wrong account or question a paid subscription. Uninterrupted and genuinely inactive controls passed.
- **Cause and expected behavior** — A conflicting cache becomes `localOnly` with a waiting reason. The card and Settings infer subscription status from the provider and state, discarding that reason. The missing current reading warrants a retry. Only confirmed inactivity warrants plan advice. The history remained intact.
- **Open · independent verification required** — Give a conflicting reading a distinct retry state. Mitchell and Laurent should repeat the interrupted browser and CLI cases, active and inactive controls, both appearances and privacy modes, Settings, two reopens and successful refresh. Verify the retry text, absence of an unconfirmed plan claim and preservation of the genuine inactive warning.

### ST-81 · P3 · A missing Claude Code export suggests signing in

**Isabella Laurent** · [Independent offscreen check](06-UX-UI-REVIEW.md#round-12) · `ClaudeProbe.swift:13–17,28–30` · `AccountCardView.swift:172–179` · `PopoverDashboardView.swift:158–169`

- **Reproduction and impact** — Remove the simulated local export from the selected folder and open a single-account dashboard. Private mode says “Sign-in required.” The public instructions took 149 points in a 110-point viewport. Scrolling revealed the folder advice. The customer may search for an unrelated login even though the local helper needs attention.
- **Cause and expected behavior** — The probe uses an authentication state for unavailable local files. The privacy fallback replaces all such messages with generic login advice. The compact height assumes a short message. The first visible instruction should name the Claude Code helper and folder in either mode without revealing the path.
- **Open · independent verification required** — Use concise local setup guidance and retain privacy redaction. Laurent and Foster should inspect visible and accessible text at the initial scroll position, private and public, with missing and invalid exports. Confirm Edit Connection and Retry recover from a corrected folder and verify real authentication prompts remain available for providers that need them.

### ST-82 · P3 · Binding a new local identity publishes an unchanged history map

**Marcus Chen** · [PERF-13](07-PERFORMANCE-REVIEW.md#round-12) · `UsageMonitorEngine.swift:10,593–595,626–630`

- **Reproduction and impact** — Use 12 or 48 unnamed local profiles with no history and deliver their first valid emails. Combine publications rose from 40 to 52 and from 148 to 196. The extra work occurs once per newly bound account. No frame, latency or energy effect has been established.
- **Cause and expected behavior** — Starting a separate series clears a missing key in the published history dictionary, causing a notification despite identical contents. Preserve the separate-series decision and clear only an existing history. ST-71 concerns the draft wait map on ordinary refreshes. Chen independently confirmed 38 and 146 notifications, no empty wait publications and one history save per ordinary batch. One real wait cleared while another stayed active.
- **Open · independent verification required** — A guard on the assignment in Chen’s scratch experiment restored 40 and 148. Both versions passed 15 interrupted replays, two successive cache outages and six legacy Cockpit cases through two reopens. This experiment is outside the frozen application. Require an independent count on the corrected application and verify removal of an existing foreign series, one save per ordinary batch and preservation of unrelated accounts. Hayes should check the unmodified replay controls.

### Reopened correction

#### ST-77 · P2 · Warm refresh again exceeds the 10% budget

**[Marcus Chen](07-PERFORMANCE-REVIEW.md#round-12)** · [Paired measurements](Evidence/Performance/r12/README.md) · [Sensitivity analysis](Evidence/Performance/r12/sensitivity.log) · [Catherine Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-12)

**Reopened.** In seven alternating warm debug trials at 24 samples versus `4c8e2c8`, the 12-account median rose 1.942 → 2.211 ms (+13.84%) and the 48-account median rose 4.629 → 5.239 ms (+13.18%). Omitting any one trial still exceeded the limit. Chen independently measured +13.74% and +13.21%. At 48 accounts, 37/42 of his pairs were slower. The archived 12 × 144 result (+10.16%) fell to +3.38% in his repeat. The short-history miss is independently reproducible. The full-history 12-account miss remains sensitive to trial selection.

**Comparator and limits.** Versus `1f4a040`, the archived 24-sample medians rose 1.97% and 0.78%. Chen’s repeats rose 3.74% and 4.88%. This comparison does not clear the Round 7 budget. The first original-build 24-sample comparison had 48 timestamp mismatches and remains excluded. Its replacement passed. The [independent audit](Evidence/Performance/r12/audit.log) included 5,760 stores and confirmed all 69,120 candidate bindings and fractional timestamps. CPU rose 4.20 → 4.85 s, reopening rose 16.71% and peak RSS rose 0.60 MiB at 48 × 24 versus Round 7.

**Next check.** Time validation, merge, serialization and file writes separately on matched source and stores. The source of the accumulated cost remains unisolated. The first-binding notification issue alone cannot explain a recurring warm miss. Repeat both comparison groups at both depths and sizes, verify on-disk observations and recheck the 10% limit using the same pooled protocol. Chen and Blackwood should independently verify the result. App launch, live interaction, hardware range, sustained energy and release performance remain open.

### Coverage and exclusions

For `c5bc2be`, the [four archived suites](Evidence/r12/) each contain the exact 218 distinct methods listed through X218 in the [matrix](14-TEST-MATRIX.md#round-12-test-supplement). All passed once per configuration. I independently matched the method names and verified all 87 [performance hashes](Evidence/Performance/r12/SHA256SUMS). The separate ST-79 method and hosted assertion still failed. These outcomes test different cases. The offscreen evidence excludes live keyboard and VoiceOver completion. Real providers, protected credentials, supported OS and device coverage, installed upgrades and rollback, signing for distribution, notarization and Gatekeeper remain unverified.

## Round 13 · Independent decisions at `0f08842`

**Blocked · VERIFICATION INCOMPLETE.** Across eleven reports there are 68 table decisions on ten IDs, comprising 51 Verified, ten Partial and seven Open. The register contains **82 confirmed defects, 78 independently verified within scope and four unresolved**. ST-79 and ST-81 passed. ST-74 reopened. ST-80 retains a confirmed failure after a narrower correction. ST-77 and ST-82 remain open.

| Original severity | Registered | Verified within scope | Partial | Open | Unresolved by current impact |
|---|---:|---:|---:|---:|---|
| P0 | 10 | 9 | 0 | 1 | 0 |
| P1 | 38 | 38 | 0 | 0 | 2 · ST-74 and ST-80 |
| P2 | 26 | 24 | 1 | 1 | 1 · ST-77 |
| P3 | 8 | 7 | 0 | 1 | 1 · ST-82 |
| All | 82 | 78 | 1 | 3 | 4 |

The index keeps original severities and individual verdicts. The last column uses current customer impact. ST-74 now concerns a wrong quota with a preserved historical point. ST-80 now concerns an incorrect subscription claim after reactivation. No new loss of a committed interval or profile was demonstrated in these cases. Three ST-69 Partial decisions concern the same display failure as ST-74. Its independent reproduction without an edit keeps the count at one. The competing-write availability observation below remains separate.

### Reopened and unresolved corrections

#### ST-74 · Registered P0 · Current P1 · A matching expired percentage can admit a changed weekly allowance

**[Victoria Sterling, CTO-28](02-CTO-REVIEW.md#round-13)** · [Rebecca Lawson, QA-R13-01](05-QA-REVIEW.md#round-13) · [Sophia Mitchell, CX29](11-CUSTOMER-SUPPORT-REVIEW.md#round-13) · `UsageMonitorEngine.swift:396–426,607–612,701–714,1168–1176`

- **Reproduction and impact** — Read a Claude export captured two minutes ago, with 74% used in both windows. The short window reset a minute ago. Weekly correctly supplies 26% left. Interrupt the next read with malformed data, a missing cache or an empty one. Restore the same capture second with weekly usage changed to 24%. Lawson’s nine tied cases and six direct file reproductions all gave 76% left while history kept 74% used. Two restarts and repeated polls preserved the contradiction. A fresh 35% reading restored 65% left. All 27 intact or adjacent-second controls passed.
- **Distinct timing paths** — Mitchell’s two of 36 extra cases jumped from 62% to 76% left after a missing file. [Evelyn Morgan](04-CISO-REVIEW.md#round-13) repeated six failures with both 36 → 35 and 75 → 74. [Isabella Laurent](06-UX-UI-REVIEW.md#round-13) saw a red 9% warning become a green 89% bar. Tightest selected Other at 24% despite Work’s previous 9%. Sterling also reproduced four failures twice in 36 extra trials when the initial reading preceded expiry. A matching expired 80% let weekly usage change from 32% to 74%, reducing the displayed balance from 68% to 26%. Both real local parsing and injected input reproduced this.
- **Independent counterexamples** — [Marcus Chen, PERF-14](07-PERFORMANCE-REVIEW.md#round-13) kept the capture second, changed the expired value to 32% and the weekly value to 11%, and got 89% left against 32% used on both builds. [Catherine Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) found 12 failures in 256 cases across both percentage and menu modes. Eight offscreen inspections showed 91% left while the accessible trend ended at 32% used. The [V08 fixture](Evidence/V2/Edges.swift) replaces the two windows with one conflicting live window. Its [passing result](Evidence/r13/v2.log) cannot resolve a replay where a matching expired window is also present.
- **What still passed** — [Alexander Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) verified 16 interrupted sibling cases, 48 single-account cases, 120 ordering cases and 168 stale-engine controls. [Nathan Brooks](08-RELIABILITY-REVIEW.md#round-13) verified 120 interruptions and ordering checks, 120 fresh checks and 96 delayed exports. [Amelia Foster](09-ACCESSIBILITY-REVIEW.md#round-13) passed 72 replays and eight additional interrupted cases. [Charlotte Bennett](10-PRODUCT-REVIEW.md#round-13) confirmed 30 timing controls. These passes preserve the earlier correction. They do not cover both conflicting windows after interruption.
- **Cause** — On a near tie, the engine accepts a lower current percentage if an expired window happens to match the last sample. The stored percentage alone cannot prove which window originally supplied it or that the other window is unchanged. An intact current snapshot wins a tie. After interruption the weaker fallback can publish the changed value, while only a strictly later sample can update history.
- **Reopened · independent verification required** — Retain the identity, amount and reset of each observed window. On an ambiguous legacy tie preserve a proven current value or wait for a newer reading. Sterling, Lawson and Mitchell should repeat both expiry paths with reversed roles, equal and unequal values, both menu modes, separate accounts, intact and missing caches and ±1 second controls. Check the actual selected account, visible percentage, accessible output and history through two reopens. Retain identical replays and genuine later updates.

#### ST-69 · P2 · Sibling edit outcome remains verified within scope

Lawson’s three rejected edits kept the files byte-for-byte at rejection. Laurent’s rename and pin survived. Both marked Partial because the conflicting tie changed the displayed figure or account. The same contradiction occurred without an edit, so its customer impact is counted under ST-74. Hayes restored all 40 sibling cases from 24 passes and verified 140 conflicts, 12 reorders, six removals and 60 edit controls. Morgan checked 128 linked cases. Brooks passed 288 pending-reading cases. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) verified all 24 rejections preserved profile bytes. Ten of her 96 held replies reproduced ST-74, including two rejections after expiry. Twelve newer replies required another poll. Retain that availability observation with the earlier 24/320 cases until capture and failure times are checked separately. Keep the failed linked workflow in the ST-74 retest. These results do not establish availability after every concurrent failure.

#### ST-80 · Registered P2 · Current P1 · Reactivated Muse accounts can still appear inactive

**[Nathan Brooks, REL-33](08-RELIABILITY-REVIEW.md#round-13)** · `UsageMonitorEngine.swift:304–308,396–398,418–426,769–779` · `AccountCardView.swift:180–184` · `QuotaPresentation.swift:4–8` · `SettingsView.swift:224`

- **Verified correction to CX28** — Hayes reproduced 24 failures and passed all 24 on this revision. An older active cache behind 91% history now prompts a retry. Laurent saw Settings move from “Check failed” to “Tracking”. Foster verified both public and private messages and a 7% remaining result through two reopens. Mitchell saw 14% remaining on her retry fixture. [The interruption fixture](Evidence/V2/Billing12.swift) starts with 12% usage and deliberately exits with status 27 after saving newer history. Its [browser and CLI results](Evidence/r13/v2.log) demonstrate active-to-active recovery. The inactive control still showed plan advice.
- **Counterexample and impact** — Begin with an explicitly inactive account. Save verified 91% usage 59.75 seconds later and exit before the snapshot update. Both simulated browser and token accounts reported inactivity through two reopens. A fresh poll recovered. A genuine newer inactive response correctly showed plan advice. Reporting a paid account as inactive after reactivation is an incorrect result and raises the current severity to P1.
- **Upgrade counterexample** — Blackwood reopened the interrupted save in `c5bc2be` first, so the previous build persisted a waiting state as `localOnly`. Browser, CLI and custom-folder simulations all still showed inactive in both cards and Settings through two reopens on `0f08842`. The old state survived even when the direct upgrade controls passed. New data cleared it. Actual distribution of that development state is unknown.
- **Cause and expectation** — The conflict check now distinguishes an old active reading from subscription status, but its initial state guard skips the prior inactive record. Check whether a verified observation from the same account and source postdates that response. Withhold contradicted inactivity and offer Retry. Migrate the previous waiting reason to a retry. Preserve a genuine later inactive state.
- **Partial · independent verification required** — Brooks and Mitchell should repeat the intentional interruption with both initial states and a saved Round 12 warning, all three access routes, the reverse ordering, a different owner, two launches, Retry and another restart. Laurent and Foster should confirm dashboard, Settings and accessible labels in both privacy modes.

#### ST-77 · P2 · Repeated warm refresh still misses the 10% budget at 48 accounts

**[Marcus Chen](07-PERFORMANCE-REVIEW.md#round-13)** · [Sterling](02-CTO-REVIEW.md#round-13) · [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) · [Paired workload](Evidence/Performance/r13/README.md) · [Trial sensitivity](Evidence/Performance/r13/sensitivity.log)

- **Open.** With 48 accounts and 24 samples, pooled warm debug refresh against `4c8e2c8` rose 5.970 → 6.821 ms (+14.25%). Four of seven trials exceeded the limit. All seven omissions still exceeded it (+10.90% to +15.85%). Process CPU rose 5.16 → 5.94 seconds. Chen independently reproduced +12.56% with 37/42 slower pairs. At 12 accounts the archived +6.97% passed.
- **Comparison limits.** Against `c5bc2be`, the archived changes at 12 and 48 accounts were −2.89% and +5.90%. Three 48-account trials missed and one omission produced +11.06%. Chen’s 48-account repeat gave −2.90%. At 48 × 144, the initial +13.70% and +17.99% against R7 and R12 fell to +8.13% and +1.35% when both trials were pooled. Retain both trials. These differing comparisons cannot clear the reproducible 48 × 24 miss against R7.
- **Attribution and next check.** In three instrumented runs Chen measured additional save time of 0.205–0.460 ms. A scratch encoder lowered refresh from 7.264 to 6.947 ms but increased reopen time from 5.850 to 6.331 ms. No overall benefit or single cause is established. Profile both directions and require identical histories, source identity, fractional times and one ordinary batch save. Repeat the four loads against both controls with independent recomputation. Release latency, sustained load, hardware variation and energy remain open.

#### ST-82 · P3 · Redundant first-binding publications persist

[Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) and [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) independently measured 12 and 48 unchanged history publications on first email binding at the corresponding account counts. One history save occurred per batch. [Chen, PERF-13](07-PERFORMANCE-REVIEW.md#round-13) restored 40/148 changes from 52/196 in a scratch experiment. Avoiding redundant binding checks as well still left +11.25%. These measurements separate first-binding work from the recurring ST-77 miss. ST-71 remains verified with 38/146 ordinary changes, zero empty wait publications and one save.

**Open.** `UsageMonitorEngine.swift:604–606` clears an absent history key. Guard the assignment without changing the account boundary. Hayes and Chen should repeat first binding, subsequent refreshes, disposal of a foreign history, interrupted recovery and the unaffected-sibling checks. No measured frame impact is inferred.

### Verified corrections and repeated checks

#### ST-79 · P1 · Valid weekly quota survives a reset

All eleven reviewers verified unchanged data in their tested scopes. [Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) reproduced 16 failures in 40 cases before the change and passed all 40 after it. [Brooks](08-RELIABILITY-REVIEW.md#round-13) passed all 48 REL-32 cases, 96 controls, 144 newer updates and four real-time helper checks. [Foster](09-ACCESSIBILITY-REVIEW.md#round-13) passed 324 checks, including 24 prior failures. Her offscreen tree distinguished an expired 16% remaining from the current weekly 68% left. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) verified 80 single and paired cases, including 24 prior failures, plus 12 resets during observation. [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-13) verified the change from 10% to 62% left when the short window expired between checks.

`UsageMonitorEngine.swift:406–416` compares the surviving window and accounts for a previously higher expired window. The [six earlier failed assertions](Evidence/r13/reset-before.log) belong to one method. The [retest](Evidence/r13/reset-after.log) and [40 hosted assertions](Evidence/r13/ax.log) passed. This verifies unchanged export recovery. An altered same-second export remains ST-74.

#### ST-81 · P3 · Claude helper guidance visible on first opening

[Laurent](06-UX-UI-REVIEW.md#round-13) saw helper and folder advice next to Edit Connection in both appearances and privacy modes. Only nine points of padding scrolled. [Foster](09-ACCESSIBILITY-REVIEW.md#round-13) verified the expected action and redacted name, email and path. [Lawson](05-QA-REVIEW.md#round-13) observed one callback per press and a corrected file restoring 68% left. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) passed 16 action checks including a Codex sign-in control. The public invalid-export text frame extended one point below the viewport in both appearances. Visible glyph loss remains unconfirmed. Retain a direct rendering check for that separate state.

`ClaudeProbe.swift:28–30` supplies a short public instruction. `AccountCardView.swift:176–179` preserves the helper advice privately. The [earlier checks](Evidence/r13/messages-before.log) include four Muse restart failures and one Claude message-length failure. All methods passed on [retest](Evidence/r13/messages-after.log). The [independent hosted run](Evidence/r13/independent-hosted.log) passed 24 offscreen checks. Live assistive use remains outstanding.

#### ST-46 and ST-76 · Ownership and interval preservation

[Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) verified 32 direct and staged upgrades from `0579243` through another cache loss and two reopens, and 144 replay and repair cases including 72 second outages. [Morgan](04-CISO-REVIEW.md#round-13) verified 60 migrations, 120 rejected wrong-owner edits and 60 accepted matching edits. [Brooks](08-RELIABILITY-REVIEW.md#round-13) preserved [12, 53, 92] in 144 repeated outages. All 144 retained 12 exactly at 48 hours and removed it one second later while retaining 53 and 92. These simulated results carry forward the two corrections.

### Version 2 evidence and limits

The [additional challenge](01-PROJECT-OVERVIEW.md) preserves the original criteria, points and weights. All 49 requested domain checks across eleven roles have reported outcomes, including partial results and failures. They do not equal 49 additional passes. The register cross-links the six review areas below. Each count is scoped to the named report and may overlap another review.

| Area | Additional checks and limits |
|---|---|
| Architecture and engineering | [Sterling, 3](02-CTO-REVIEW.md#round-13) checked the macOS 14 deployment target, core-only build, five-file bundle and saved readings across upgrades. [Hayes, 5](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13) passed cancellation, two-ID concurrency, damaged writes and reset ordering. Publication remained partial under ST-82. |
| Consent and retention | [Morgan, 4](04-CISO-REVIEW.md#round-13) passed 32 opt-in trials, 48 redaction checks, 18 retention cases and 32 deletions. These used synthetic identities and compiled output. |
| Workflow and presentation | [Lawson, 6](05-QA-REVIEW.md#round-13) passed repair, pause, two Muse and two Claude workflows. [Laurent, 6](06-UX-UI-REVIEW.md#round-13) checked two Claude states, Muse, weekly quota, long names and setup in light and dark. [Foster, 4](09-ACCESSIBILITY-REVIEW.md#round-13) verified hosted public and private actions, reset text and interrupted Muse recovery. |
| Reliability and performance | [Brooks, 5](08-RELIABILITY-REVIEW.md#round-13) passed save-order, repeat damage, cutoff and expiry tests. Reactivation failed. [Chen, 4](07-PERFORMANCE-REVIEW.md#round-13) measured budget, repeatability, first binding and storage. The two performance findings remain open. |
| Product and support | [Bennett, 4](10-PRODUCT-REVIEW.md#round-13) checked setup, opt-in discovery, interrupted Muse and account selection. A reused fixture invalidated discovery’s first attempt. A clean run passed 17/17. [Mitchell, 4](11-CUSTOMER-SUPPORT-REVIEW.md#round-13) checked CX27, CX28, inactivity and private setup and added hypothetical complaints 11 and 12. |
| Independent challenge | [Blackwood, 4](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) checked replay, plan interruption, setup and provenance before comparing reports. Her counterexamples remain under ST-74 and ST-80. |

**Evidence audit.** The [matrix](14-TEST-MATRIX.md#version-20-additional-customer-scenarios) adds 16 scenarios to 63 (+25.4%). I matched nine input hashes in the [run log](Evidence/r13/v2.log), 48 unique timing combinations with 240 observations in both that run and the [independent edge run](Evidence/r13/independent-edges.log), and the [independent 90-method subset](Evidence/r13/independent-verified.log). An [earlier isolated run](Evidence/r13/independent-retest.log) omitted the helper from its source copy. The [reproduction notes](Evidence/V2/README.md) document the correction. The hosted harness emitted a deprecation warning. The [controls](Evidence/r13/controls.log) include two privacy presses that toggled despite returning false.

I verified all 87 [performance hashes](Evidence/Performance/r13/SHA256SUMS) and recomputed the 12 pooled workload comparisons from the raw stage files, including each omission at 24 samples. The [store audit](Evidence/Performance/r13/audit.log) covered 5,760 stores and 69,120 candidate account instances. The [observation checks](Evidence/Performance/r13/observation.log) use a single quota window. They cannot settle multi-window substitution. The source, tests and manifest match between `0f08842` and archive `7029ccb`. The chair independently checked those trees after the provenance script stopped at a changed revision. Later edits are excluded.

### CLI shutdown interruption and remaining verification

**Unresolved test observation · no new defect ID.** At `0f08842`, the [first debug run](Evidence/r13/cli-interruption.log) archived at `7029ccb` passed 220 methods and failed `CLIShutdownTests.swift:32` after 5.779 seconds. The cooperative shell’s marker read as an empty string. Its TERM trap opens that file to write “stopped”. The file existed, which supports entry into the handler. The missing text does not establish why the write did not complete. The duration covers the entire test.

`CLIShutdownTests.swift:22–32` sets a 200 ms deadline. `ProviderProbe.swift:152–159,177–187,235–251,275–282` collapses typed failures to nil, creates the deadline inside the dispatched work before launching the child, and allows 100 ms after TERM before attempting KILL for a still-running child. Neither file changed since `c5bc2be`. The log lacks launch timing, trap readiness, signal and wait results, write status and typed failure. It cannot attribute the delay to process cleanup, host load, a handler interruption or a regression in ST-22.

All [20 isolated repetitions](Evidence/r13/cli-repeats.log) passed in 0.220–0.310 s. The unchanged [debug retry](Evidence/r13/debug.log), [release](Evidence/r13/release.log), [Address Sanitizer](Evidence/r13/address.log) and [Thread Sanitizer](Evidence/r13/thread.log) logs each match all 221 methods through X221 exactly once.

[Sterling](02-CTO-REVIEW.md#round-13), [Hayes](03-PRINCIPAL-ENGINEER-REVIEW.md#round-13), [Lawson](05-QA-REVIEW.md#round-13), [Chen](07-PERFORMANCE-REVIEW.md#round-13), [Brooks](08-RELIABILITY-REVIEW.md#round-13) and [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-13) also reported 12, seven, 12, eight, 20 and ten successful repeats respectively. Blackwood separately observed TERM, a complete marker and child reaping without KILL in six instrumented runs. Those runs do not recover the missing timing or write evidence for the first failure. Retain it and capture the same events on recurrence. Live providers, Keychain, keyboard and VoiceOver, OS and hardware coverage, login and wake, physical faults, installed rollback and distribution checks remain open.

## Round 14 · Independent decisions at `86c73a2`

**Blocked · VERIFICATION INCOMPLETE.** Eleven reports give 53 decisions on eight existing IDs, with 31 Verified, 20 Partial and two Open. **83 confirmed defects, 80 independently verified within scope, three unresolved.** ST-80 and ST-82 passed. ST-83 covers a distinct subtitle error. Current impact is **P0 0, P1 1 (ST-74), P2 2 (ST-77 and ST-83), P3 0**. Original severities remain in the index. Both ST-74 variants can change the displayed balance while preserving history.

### Unresolved findings

#### ST-74 · P1 residual · Interrupted Claude replays

**Reset-only change.** [Lawson, QA-R14-01](05-QA-REVIEW.md#round-14) read 80% expired session usage and 32% live weekly usage. After invalid input or cache loss, replaying the same capture with only the session reset moved forward switched 68% left to 20%. All 24 interrupted ties failed and 66 controls passed. Eight direct-file trials remained wrong through two restarts. [Blackwood](12-CHIEF-ADVERSARIAL-REVIEW.md#round-14) reproduced both directions with the actual helper. [Hayes, PE30](03-PRINCIPAL-ENGINEER-REVIEW.md#round-14) passed 96/96 on R13 but failed 16 interrupted ties on R14. [Foster, AX-18](09-ACCESSIBILITY-REVIEW.md#round-14) traced all 24 failures in 2,156 checks to the same defect. CTO-29, PERF-15, REL-34, Morgan and Laurent corroborate it.

**R13 upgrade.** [Bennett, PRD-29](10-PRODUCT-REVIEW.md#round-14) passed 24 current-writer cases. After upgrading and rereading an actual R13 store, all 12 older captures were withheld but all 12 conflicting ties escaped. Weekly usage changed from 38% to 24%, showing 76% left. [Sterling, CTO-28](02-CTO-REVIEW.md#round-14) failed 8/48 upgrades, Blackwood 8/24. [Mitchell](11-CUSTOMER-SUPPORT-REVIEW.md#round-14) verified CX29 for new histories and reproduced the upgrade failure. Exposure on released 1.3 remains unknown.

**Open.** `UsageMonitorEngine.swift:395–397,423–435,722–736` compares window IDs and amounts without reset times and never enriches equal-time peak-only samples. Include reset times, migrate from trustworthy matching snapshots and withhold unsupported ties. Qualify `README.md:41`. Lawson and Bennett should repeat both routes, including identical natural expiry, reversed windows, intact cache, ±1 second, both menus, corrected export and two reopens.

**ST-69 remains verified for edit preservation.** Six Partial decisions follow ST-74. Blackwood’s 36 rejected edits preserved profile bytes. Ten of 144 held responses reproduced the reset conflict. Laurent observed an unintended account switch. The same failure occurs without an edit. Retest sibling edits with ST-74.

#### ST-77 · P2 · Refresh budget still missed at 12 accounts

**Open.** At 24 samples against R7, [pooled refresh](Evidence/Performance/r14/README.md) rose 2.402 → 2.651 ms (+10.35%) at 12 accounts and +8.06% at 48. Removing one trial gave +9.26% to +12.22% at 12. [Chen](07-PERFORMANCE-REVIEW.md#round-14) independently measured +10.22% and +8.42%. Against R13 the archive gave +2.44% and −7.90%. At 48 × 144, encoding fell 13.64% initially and 13.36% pooled. At 12 × 24 the trials changed direction. Keep the 10% gate and repeat both controls, account counts and history depths with independent disk checks.

### ST-83 · P2 · Disputed Muse plan name survives a retry warning

**[Isabella Laurent](06-UX-UI-REVIEW.md#round-14)** · `UsageMonitorEngine.swift:437–445` · `AccountCardView.swift:152–158`

**Open.** Restore inactive Starter data seven seconds older than active Pro usage. Public cards in both appearances still showed Starter beside the conflict warning through two reopens. Privacy hid it. Retry restored Pro. The warning correctly avoids claiming inactivity, but clearing windows and credits leaves the old plan name in the subtitle. Withhold disputed plan metadata. Laurent and Foster should verify both appearances, privacy modes, visible and accessible text, true inactivity, Retry and two restarts.

### Verified corrections and evidence

- **ST-80.** [Brooks](08-RELIABILITY-REVIEW.md#round-14) passed 14 reactivation simulations. Blackwood verified 48 card and Settings checks including R12’s persisted waiting state. Older and tied inactive records prompted Retry. Newer inactivity survived. Laurent’s Partial concerns ST-83.
- **ST-82.** Guarding absent history at `UsageMonitorEngine.swift:623–627` restored 40/148 first-binding publications from 52/196. Hayes checked 64 upgrades. Brooks verified 108 first checks with one change and save each. ST-71 ordinary counts held at 38/146. ST-76 retained both repair orders and ST-79 retained natural expiry.
- **Audit at `fda88ee`.** I matched [X01–X225](14-TEST-MATRIX.md#round-14-test-supplement) once each in [debug](Evidence/r14/debug.log), [release](Evidence/r14/release.log), [ASan](Evidence/r14/address.log), [TSan](Evidence/r14/thread.log) and [encoder integration](Evidence/r14/encoder-integration.log). The earlier window, Muse and binding runs recorded 42, eight and one assertion failures across three methods. I verified 91 [hashes](Evidence/Performance/r14/SHA256SUMS) and recomputed refresh and encoding medians. [V2](Evidence/r14/v2.log) passed 240 observations and [hosted AX](Evidence/r14/ax.log) passed 40. The R13 CLI interruption, live accessibility, providers, Keychain, hardware, installed rollback and distribution gates remain open.

## Evolution follow-up

ST-74 and ST-83 have corrections at 8cf78de and 3d8753d with automated coverage. Retain the earlier open classifications until the original full independent matrices are reconciled. ST-77 still requires the previous comparison controls. [New checks and limits](EVOLUTION.md).

- **ST-84 · P2 · Data recovery · independent integrity pass.** In UsageMonitorEngine.record, polling the same Claude export overwrote checkedAt while history was inaccessible. Restore the legacy peak after two offline launches. The weekly balance vanished on both reopens instead of showing 76%. Preserve firstCheckedAt in UsageSnapshot. Fixed at 90a7b70. The independent integrity reviewer matched four [failing assertions](Evidence/Evolution/red.log) and both positive and negative tests across four passing suites.
- **ST-85 · P2 · Recovery action · independent product pass.** AccountCardView.notice offered browser sign-in when a legacy Muse file required folder selection. Provider-only routing could switch connection method. Use AccountProfile.repairsInEditor for the button, private prompt and Settings. Corrected at 69b0386. Product review confirmed the routing. AccountSetupTests covers the Muse file and [hosted AX](Evidence/Evolution/ax2.log) confirms the shared editor callback. Actual service reconnection remains pending.
- **ST-86 · P3 · Setup guidance · independent product pass.** AddEditAccountSheet omitted the Claude status line type and response requirement. ProviderKind advertised a key or email in the Antigravity folder field. Both could strand a new user. Corrected in 69b0386. Product review confirmed both source changes. [Helper](Evidence/Evolution/Helper2.log) verifies bundled and absent guidance in two appearances. First-use completion remains pending.

## Preview 1 follow-up

- **ST-87 · P1 · Incorrect balances · integrity review.** With a depleted model at its reset boundary and another model still current in the same Antigravity pool, the expired minimum masked the valid quota. Equal fractions selected arbitrary resets. See AntigravityProbe.parseFetchAvailableModelsResponse and [six regression cases](../Tests/ShadowTrackerTests/AntigravityPoolTests.swift). Reproduced on 6278795 with four failing cases and 18 assertions. Corrected at 49403ca by preferring live limits and then the tightest balance and earliest known reset. Independent source review confirmed both groups, missing and expired-only dates, and [four configurations](Evidence/Preview7/tests.log) passed. Requires a new response to select another model after expiry. No live provider comparison.
- **ST-88 · P2 · Restore advice · independent product review.** Troubleshooting previously directed users to mix three backed-up files with the current support folder. Pending owner, cleanup and settings records could come from another snapshot. Updated the [instructions](../README.md#troubleshooting-and-privacy) to set the current folder aside, restore a single complete backup and use the matching app. The [upgrade harness](Evidence/Preview7/distribution.log) compares entire restored directories for a synthetic paused profile. Recovery of real Keychain items remains open.
