# 17 · Scores and coverage

The initial build is 3dea6f5. R2–R14 correspond in order to 4e7d451, 544ba1d, 2ced119, 9332820, efd775d, 4c8e2c8, 306b2da, 7e5526a, 0579243, 1f4a040, c5bc2be, 0f08842 and 86c73a2. Each reviewer reused their original five criteria worth up to 20 points each. See the respective report for the evidence and rationale of every score.

| Reviewer | Weight | Original | R2 | R3 | R4 | R5 | R6 | R7 | R8 | R9 | R10 | R11 | R12 | R13 | R14 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Victoria Sterling · CTO | 10% | 42 | 67 | 75 | 79 | 79 | 79 | 78 | 77 | 80 | 78 | 79 | 81 | 81 | 81 |
| Alexander Hayes · Engineering | 15% | 46 | 76 | 86 | 90 | 91 | 92 | 93 | 93 | 94 | 93 | 93 | 94 | 95 | 94 |
| Evelyn Morgan · Privacy and security | 15% | 31 | 69 | 79 | 82 | 84 | 85 | 86 | 85 | 86 | 87 | 88 | 88 | 89 | 89 |
| Rebecca Lawson · Quality assurance | 15% | 35 | 70 | 87 | 85 | 85 | 86 | 86 | 88 | 86 | 85 | 87 | 88 | 89 | 89 |
| Isabella Laurent · UX and UI | 10% | 53 | 80 | 88 | 90 | 91 | 93 | 93 | 94 | 94 | 88 | 90 | 92 | 91 | 91 |
| Marcus Chen · Performance | 10% | 33 | 64 | 74 | 74 | 74 | 74 | 74 | 72 | 74 | 74 | 74 | 72 | 72 | 72 |
| Nathan Brooks · Reliability | 10% | 32 | 69 | 84 | 88 | 90 | 91 | 92 | 93 | 93 | 94 | 94 | 95 | 94 | 94 |
| Amelia Foster · Accessibility | 5% | 40 | 72 | 78 | 79 | 80 | 82 | 83 | 83 | 81 | 81 | 83 | 80 | 83 | 80 |
| Charlotte Bennett · Product | 5% | 39 | 72 | 82 | 85 | 88 | 91 | 90 | 89 | 92 | 93 | 92 | 95 | 95 | 94 |
| Sophia Mitchell · Support | 5% | 34 | 77 | 85 | 88 | 90 | 93 | 89 | 91 | 92 | 92 | 92 | 93 | 94 | 95 |
| Catherine Blackwood · Chair | Veto | 29 | 66 | 72 | 77 | 77 | 79 | 77 | 77 | 79 | 78 | 80 | 80 | 80 | 80 |
| Weighted | 100% | 38.45 | 71.30 | 82.15 | 84.25 | 85.30 | 86.45 | 86.55 | 86.65 | 87.25 | 86.45 | 87.25 | 87.90 | 88.35 | 88.05 |

The weighted score sums the ten non-chair scores multiplied by their weights. The chair has an independent score and veto. The board requires 95 in every domain, at least 97 weighted and at least 97 from the chair alongside all mandatory evidence. The score measures reviewer judgment. Coverage counts are independent observations.

| Review | Defects known by round | Independently verified without a remaining case | Outstanding | Coverage milestone |
|---|---:|---:|---:|---|
| Original | 44 | 0 | 44 | 13 baseline cases with automatic discovery isolated. Clean release build repeated from pristine source. |
| R2 | 53 | 15 | 38 | Draft isolation, consent, setup, callback checks and first recovery simulations. Nine new failures. |
| R3 | 55 | 41 | 14 | 134 distinct automation cases, four local launch checks. A paused upgrade and incomplete recovery guidance remained. |
| R4 | 64 | 51 | 13 | 155 distinct cases. Additional conditions reopened three nominal passes. |
| R5 | 68 | 59 | 9 | 172 distinct cases. Credit-only observations and a failed account save exposed incorrect ownership. Four further defects including one loss of a matching trend. |
| R6 | 73 | 67 | 6 | 182 distinct cases. A changed folder could inherit an earlier identity. An independent metadata repair, stale balance ages, unnecessary refresh notifications and two guidance gaps were identified. |
| R7 | 75 | 71 | 4 | 188 distinct cases. Quota provenance after a partial restore and rejected and accepted reconnects remained unsafe. One single-card layout clipped credits until scrolling. |
| R8 | 77 | 72 | 5 | 198 cases. Reconnect passed but an older engine could overwrite a later trend. An empty cache lost verified history, unbound folders exposed previous readings and 48 accounts missed the short refresh limit. |
| R9 | 77 | 73 | 4 | 204 cases. Pooled refresh passed. Delayed cache repair, history-only restores, subsecond ordering and a delayed export still failed independent trials. |
| R10 | 78 | 73 | 5 | 210 cases. Replacing an observation within its own interval lost the prefix. Equal capture times, upgraded and selector-only profiles and account-switch advice still needed work. |
| R11 | 78 | 74 | 4 | 213 cases. Guidance passed. Multiple outages and earlier exports still erased intervals, stale polls diverged from the chart, and a Cockpit upgrade could mix users. |
| R12 | 82 | 77 | 5 | 218 cases. Interleaved trend repairs passed. Weekly quota after a reset, false inactive plan text, helper guidance, first-owner publication and warm refresh remained open. |
| R13 | 82 | 78 | 4 | 221 cases. V2 revealed a tied second window and interrupted Muse reactivation. First binding still notified observers about empty history. One of the pooled refresh workloads missed budget. |
| R14 | 83 | 80 | 3 | 225 tests. First binding and inactive-plan state verified. The plan subtitle, changed reset on an equal capture and the 12-account short run remain open. |

## Reading the changes

- The largest initial shift followed explicit selection, connection verification before mutation, safer callback handling, accurate quota displays and a single batch history save. The first independent retest still found major data integrity problems. R3 added durable recovery and verified cases at higher loads.
- R4 added more evidence for migration, measured rollback, in-flight selection and provider waits. QA dropped two points after partial recovery exposed further failure modes. R5 scored gains for provider eligibility and recovery controls, while repeated identity failures limited further credit. Performance stayed flat because cold launch and system costs lacked evidence.
- R6 preserved case-equivalent recovery history, wait actions and reordered editors. Six reviewers still challenged recovery across replacement folders. R7 added direct restart and stale-write cases and tested private and public balances at the 35-minute boundary. R8 reduced excess notifications but revealed a performance miss. R9 improved the measured result, while R10 and R11 exposed exact-time and interrupted writes. R12 cleared repeated outages and the upgrade error. R13 restored valid quota after a reset. Its expanded tests also found a conflicting second window and an interruption after a subscription was reactivated. R14 checks the individual limits and the order of subscription updates. Reviewers reproduced reset-only conflicts, an incomplete upgrade and a stale Muse tier at R14.
- The [workspace assessment](../.ai-learning/PRODUCT_EXCELLENCE.md) uses independent category caps and gives 35 → 71. Crucible is 64/100, blocked. Neither score is averaged into the board decision. Live service approval, distribution and real desktop workflows are [external gates](19-REMAINING-IMPROVEMENTS.md).
