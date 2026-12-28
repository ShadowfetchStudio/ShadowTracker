# ShadowTracker · Engineering review

## 1.4.0 Preview 1 (7) · testing only

[Build 7 evidence and recovery](EVOLUTION-V2.md) supersedes the publication instructions for older candidates. The owner authorized a public prerelease at `v1.4.0-preview.1` while **1.3.0 (4) remains stable**. Retain the older build 6 draft separately. Do not promote either version to stable on the strength of synthetic or same-host checks. The replacement endurance run uses the older core. Require build-specific endurance, provider and Keychain checks, physical keyboard and VoiceOver, energy, OS and clean-machine verification and a fresh board decision. General release remains **VERIFICATION INCOMPLETE**.

[Public download and recovery](Evidence/Preview7/recovery.log) passed for the signed app, fresh Git clone and separate source ZIP at ff79d29. All 243 tests passed in each local configuration and both public source rebuilds. GitHub still lists 1.3.0 as latest stable.

## Historical record

## 1.4.0 (6) · VERIFICATION INCOMPLETE

[Build 6 gate review](BUILD6.md) supersedes the historical release status below. Apple notarization, Gatekeeper, both hosted privacy presses and a paused-profile upgrade and rollback passed. ST-74, ST-77 and ST-83 passed their isolated rechecks. The release remains blocked by live qualification, endurance and a fresh board decision.

## Earlier evidence

## Prior · 1.4.0 (5) · VERIFICATION INCOMPLETE

[Evolution results](EVOLUTION.md) and [release decision](20-FINAL-RELEASE-DECISION.md) supersede the historical status below. Code through a3b3d55. Use the review branch and preserve main at the last release pending certification. 237 tests × 4 passed, plus a clean release suite. Two fixture and packaging failures were resolved. Gatekeeper rejected the signed ZIP’s extracted app pending notarization checks. The recovery callback and restart correction passed. Live accounts, Keychain, accessibility and hardware gates remain open. See the register for three new corrected findings and three inherited holds. Resume with the original ST-74, ST-77 and ST-83 comparison matrices. The R16 benchmark scripts are incomplete historical work and have no final receipts. Use Evidence/Evolution/check.py for the new run.

## Historical review snapshot

**Phase 7 · Round 14 · Protocol 2.0 · VERIFICATION INCOMPLETE** · 27 December 2026

83 confirmed, 80 verified. One P1 (ST-74) and two P2 (ST-77, ST-83) remain. No open P0 or P3. Additional tests and corrections in progress.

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

## Evidence at 86c73a2

- 225 distinct XCTest cases passed in debug, release and both sanitizers. 900 executions, zero failures. The clean release build passed. [V2 replay](Evidence/r14/v2.log) includes 240 checks of quota and history and 24 offscreen observations.
- 303 hosted checks, three negative controls, 16 packaging races and four starts passed. Two false privacy press returns need live verification. See [performance trials](Evidence/Performance/r14/) for timing and tradeoffs.
- The initial 63-scenario survey includes 6 directly exercised, 14 simulated, 35 partial and 8 blocked. The V2 supplement passed 16 additional isolated scenarios. See the [updated matrix](14-TEST-MATRIX.md). Check counts are separate from release acceptance.
- [Release gates](19-REMAINING-IMPROVEMENTS.md) include real service and credential tests, live accessibility, target hardware and OS, recovery on an installed build, responsiveness, energy, soak and signed distribution. No install, upload or submission.

[Chair’s decision](20-FINAL-RELEASE-DECISION.md) · [Overview](01-PROJECT-OVERVIEW.md) · [Defects](13-DEFECT-REGISTER.md) · [Changes](15-CORRECTION-LOG.md) · [Test results](16-REGRESSION-REPORT.md) · [Scores](17-BEFORE-AFTER-SCORES.md) · [Challenges](18-CROSS-EXAMINATION.md) · [Continuity](21-SESSION-CONTINUITY.md)
## Changes customers can see

| Job | Previous experience | Reviewed behavior and verification boundary |
|---|---|---|
| First visit | A scan could populate an empty account list. | [Start with no accounts](Evidence/r14/screens/welcome-light.png), choose a connection or inspect sample data. [Preview](Evidence/r14/screens/demo-dark.png) keeps sample actions separate from live accounts. Four disposable launches passed. |
| Add and compare accounts | Import decisions and similar names could obscure the intended account. | Select discoveries, verify before replacing a saved connection, [search, expand and pin](Evidence/r14/screens/many-light.png). The dashboard distinguishes the tightest limit from an unavailable pinned account. Provider testing used fixtures. |
| Decide whether to wait or retry | A prior measurement could look current. | [Last reading and recovery actions](Evidence/r14/screens/failure-dark.png) distinguish an offline check from a fresh observation. Time limits, pace, stale credits and unavailable values are named. |
| Share a screen | Users could expose account details on the dashboard. | [Privacy mode](Evidence/r14/screens/private-light.png) hides account identifiers from the dashboard and tooltip. It leaves setup and Settings visible. Two ambiguous press results require live retesting. |
| Pause, remove or repair | A partial write could leave recovery unclear. | [Account controls](Evidence/r14/screens/accounts-dark.png), explicit removal confirmation and retryable cleanup protect the user’s choice. Restore the account list, snapshot and history from one backup. No provider subscription is cancelled. |

The [setup guide](../README.md) lists supported methods and upgrade restrictions. Claude uses an opt-in local status-line export, with Python 3 required for the included helper. Existing sign-ins can need reconnection. Dashboard privacy does not encrypt the store. Real approvals, Keychain migration, assistive access and installation remain separate [release checks](19-REMAINING-IMPROVEMENTS.md).
