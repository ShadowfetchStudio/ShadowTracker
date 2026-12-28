# ShadowTracker project overview · 27 December 2026

ShadowTracker is an MIT-licensed native quota monitor for people who move between AI services and multiple accounts. Its job is to show what is left, whose quota it is, and when it resets. It does not sell a subscription or change billing. A model pool supplied by Antigravity is part of that account.

## Discovery and scope

- The previous uninstall left no project folder. The reviewed checkout began clean from ShadowfetchStudio/ShadowTracker main at 3dea6f52e15929b12e6a5cce02ea5dd8dd383955 (v1.3.0 build 4). Local branch checkpoint/pre-review-20261227 retains that state. No pre-existing local changes. No new installation, upload or publication is authorized.
- SwiftPM tools 5.10, minimum macOS 14, native architecture. SwiftUI views are hosted by an AppKit accessory app with a status item, popover, right-click menu and settings, account and authorization windows. ServiceManagement handles login items. Combine coordinates refresh. Foundation, Network, Security and CryptoKit back credential access, HTTP requests, browser callbacks and persistence. No external package dependencies. The CLI option relies on locally installed provider software.
- Sources/ShadowTrackerCore contains account and quota models, discovery, five probes, pace calculations, poll coordination, OAuth, profile, history and Keychain storage. Sources/ShadowTracker contains the shell, dashboard, forms, settings, pace bars and trend rendering. Tests/ShadowTrackerTests is the XCTest target. Scripts builds the icon and bundle from Resources. Run swift test, swift build -c release and Scripts/build-app.sh from the repository root.
- Five jobs cover first connection or preview, local account selection, comparing and pinning quota, recovering after a failed refresh, and pausing or removing an account. Also review filters, settings, cadence, wake, hotkeys, trends, account isolation, migration, accessibility, privacy and packaging.
- Baseline environment was Apple silicon, macOS 27.3.1, Swift 6.4. A disposable baseline export substituted empty discovery for the operator's home, Keychain and executable search. The original 13 tests passed (0.028 s XCTest, 13.89 s wall including build, no compiler warnings). Isolated AppKit images are in Evidence/baseline. The median of 11 sequential mock refreshes with 12 same-provider profiles was 3.628 ms. This is a local processing measurement, not network or launch latency.
- Work had begun under a five-perspective brief before the formal board expanded the assignment. For round one, use the frozen original sources only. Keep corrected work separate. Broken paths do not authorize access to the owner's credentials or accounts.

## Acceptance criteria across rounds

Each reviewer defines five concrete aspects of their domain, 20 points each, awards only evidenced credit and retains the same tests and anchors across rounds. Score partial success proportionately, specify unknowns and separate coverage from quality. A score of 95 per role, weighted 97, chief 97 and every release gate are jointly necessary. Unperformed mandatory checks mean VERIFICATION INCOMPLETE.

1. An empty profile must open without account discovery, outbound provider traffic or fake balances. Preview and cancel must leave real connections untouched. First use needs an identifiable next action and a path back after failure.
2. Only selected accounts may be polled. No cross-account substitution, empty success, duplicate polling or stale percentages in the headline. Pin, pause, delete, edit and restart must agree. Invalid storage must remain recoverable.
3. Quota text, fill, pacing, reset, provider and sign-in state must agree across compact light and dark views. All controls need semantic keyboard and assistive paths, including error recovery. Check actual renders, keyboard and VoiceOver separately.
4. Build debug and release, run all automated tests and verify the native bundle. Repeat mock refresh at equal load with no more than 10% median regression, at most one active request per account and one history flush per batch. Keep cold launch, idle CPU, energy, peak memory and older-device results separate.
5. Protect credentials using system services, isolate drafts, make discovery deliberate, bound work, handle denial and prevent logs from exposing credentials. Test failures without using real secrets. Gate public distribution on proven identity signing, notarization, supported OS checks, provider end-to-end journeys, accessibility and independent retests.

The board's weights are 10% CTO, 15% engineering, 15% CISO, 15% QA, 10% design, 10% performance, 10% reliability, 5% accessibility, 5% product and 5% support. The chair scores separately and can veto. The pristine release build completed in 20.64 seconds. The original executable measured 2,709,968 bytes. The additional runtime in this candidate is Python 3 for the optional Claude Code status line helper only.

## Version 2.0 scope extension

At the new instruction, rechecked the repository, baseline branch, manifest, local-only change set and Phase 1 inventory. At 0f08842 the project has 36 source files, 26 test files, three scripts, two resources, a manifest and a README. It retains the same two products, minimum OS, Swift tools and first-use goals. The candidate remains reproducible separately from the 3dea6f5 baseline. The first twelve rounds and signed-off domain decisions are retained. Review docs and generated evidence belong outside the bundle. No provider authorization, installation or publication is implied.

The board interprets “20 percent more” as added coverage. Each reviewer takes a sixth challenge alongside the five original criteria, assessed within the unchanged 100 points and weights. Each receives extra domain checks equal to at least one fifth of the original topic count, rounded up. The matrix adds at least 13 distinct combinations beyond the original 63 survey entries. Support adds two new hypothetical complaints to the first ten. These checks count toward evidence, never automatic score increases. The initial decisions were formed separately on frozen source. Reviewers are to form their new decisions before comparing peer updates.

| Reviewer | Extra checks requested | Scope |
|---|---:|---|
| Victoria Sterling | 3 | Do three independent additional checks on minimum deployment target consistency, package product boundaries, and upgrade compatibility of saved readings. |
| Alexander Hayes | 5 | Five additional checks on request cancellation, two simultaneous IDs with one delayed, pending writes, reset-window ordering and repeated UI state publication. |
| Evelyn Morgan | 4 | Four additional defensive functional checks on user-chosen enrollment, private guidance redaction (Claude and Muse), metadata retention and deletion with synthetic fixtures. No secrets or live APIs. |
| Rebecca Lawson | 6 | Six additional realistic combinations around expiry timing, interrupted Muse cache and Claude helper guidance, both headline modes, pause and recovery. Identify outputs with evidence for each. |
| Isabella Laurent | 6 | Independently inspect rendered states. Six additional cases covering both modes of missing Claude export, Muse retry, active weekly after reset, long name and setup. Verify private and ordinary guidance and settings labels. |
| Marcus Chen | 4 | Four additional bounded measurements or workload checks, including the observed R7 budget miss, repeatability, notification counts and UI or storage latency. Use comparable conditions. |
| Nathan Brooks | 5 | Five new checks spanning interrupted save order, second outage, ordinary middle bucket, inactive vs active Muse and both expiration orders. Confirm timestamps and recovery. |
| Amelia Foster | 4 | Four additional hosted checks covering public and private missing Claude, weekly fallback after reset and recovery from a stale active Muse save. Verify actual accessible text. |
| Charlotte Bennett | 4 | Four additional checks covering first setup, account discovery, interrupted Muse subscription messaging, and the waiting/remaining quota decision. Verify ST-79 and CX28. |
| Sophia Mitchell | 4 | Four extra checks covering CX27, CX28, inactive control and private setup. Add two distinct, clearly hypothetical one-star reviews and prevention steps to the previous ten for twelve total. |
| Catherine Blackwood | 4 | Four independent audit checks before reading peer R13 work. Pick failure cases across window reset, interrupted subscription messaging, setup state and provenance of test evidence. Reserve final review of peers for Phase 8. |

A repeated successful run after a failure must retain the earlier log. Timing comparisons require matched workloads and independent inspection of persisted observations. An interrupted helper run counts only if the store and next two opens demonstrate the expected recovery. Unknown interactive, deployment and third-party results remain independent release gates.
