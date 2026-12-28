# 19 · Remaining improvements and release gates

## 1.4.0 Preview 1 (7) · testing only

[Build 7 evidence and recovery](EVOLUTION-V2.md) supersedes the publication instructions for older candidates. The owner authorized a public prerelease at `v1.4.0-preview.1` while **1.3.0 (4) remains stable**. Retain the older build 6 draft separately. Do not promote either version to stable on the strength of synthetic or same-host checks. The replacement endurance run uses the older core. Require build-specific endurance, provider and Keychain checks, physical keyboard and VoiceOver, energy, OS and clean-machine verification and a fresh board decision. General release remains **VERIFICATION INCOMPLETE**.

[Public download and recovery](Evidence/Preview7/recovery.log) passed for the signed app, fresh Git clone and separate source ZIP at ff79d29. All 243 tests passed in each local configuration and both public source rebuilds. GitHub still lists 1.3.0 as latest stable.

The build 7 release core from the public clone started its independent 48-hour run December 28 at 18:31 Eastern. Use workspace scratch/st-v2-1821/soak and the [endurance audit procedure](Evidence/Launch/README.md#endurance-receipt). Check observations, errors, process identity, completion and exit separately from the older build 6 run in scratch/st-1228/soak. Earliest preview completion is December 30 after 18:31 Eastern. A build 6 checkpoint cannot certify build 7. Preserve both folders. Do not promote any draft.

## Historical record

## 1.4.0 (6) · VERIFICATION INCOMPLETE

[Build 6 gate review](BUILD6.md) supersedes the historical release status below. Apple notarization, Gatekeeper, both hosted privacy presses and a paused-profile upgrade and rollback passed. ST-74, ST-77 and ST-83 passed their isolated rechecks. The release remains blocked by live qualification, endurance and a fresh board decision.

## Earlier evidence

## Required before a production decision

| Owner | Evidence still required | Acceptance |
|---|---|---|
| Product and QA | Five complete first-use and returning workflows in a clean macOS user. Include discovery permission denial, interruption, expiry, wrong-account recovery and logout. Exercise each supported service with approved test identities. | Record steps, switches, errors and elapsed time. Match the selected account, current units, limits and reset times against each provider. Show no traffic from unselected profiles. |
| Privacy and engineering | Complete the app-owned Keychain protection and migration decision with an appropriately provisioned build, in a disposable login. Confirm whether every provider authorizes its exact sign-in and polling flow, and review data declarations and backup behavior. | Verify denial, renewal, lock, loss of access, rollback, interrupted migration and final deletion using real system APIs. Preserve the old credential until the replacement is readable and the profile commit is durable. No silent fallback or third-party item migration. |
| Accessibility and design | Use the actual menu, secondary click, popover, editor, Settings, dialogs and provider callbacks. Test VoiceOver, Full Keyboard Access, focus return, press actions, larger text, increased contrast and reduced motion. | Complete five jobs with keyboard and again with VoiceOver. Resolve both ambiguous privacy AXPress returns and confirm spoken values for zero, missing and full. Check compact and wide screens in both appearances. |
| Reliability and QA | Abrupt termination, disk exhaustion, true permission denial and recovery, changed storage location, simultaneous copies, logout and wake, upgrade and rollback with version 1.3. | Restore backed-up profiles and cached readings, preserve unrelated history and allow cleanup to finish after a restart. Verify launch-at-login and disablement. Test installation, upgrade and uninstallation independently of the build script. |
| Performance | Time cold start through first usable menu and local and live account readiness separately on minimum macOS 14 and current supported hardware. Measure release RSS, idle CPU, energy, frame timing, responsiveness and a 48-hour soak. | Document matched builds and workloads, including many accounts, delayed responses and repeated sleep. Investigate startup and memory regressions against the warm baselines. Preserve one active probe per account and one history write per batch. |
| Release engineering | Compile on the minimum toolchain and all intended architectures. Check bundle metadata, signing identity, applicable entitlements and installation on a clean machine. | Obtain separate authorization for any external signing submission or notarization. Verify distribution signature, independent Gatekeeper acceptance, packaged helper and rollback. No distribution without a new release decision. |

Apple documents the need for a provisioned keychain access group in [TN3137](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains) and the macOS [data protection selector](https://developer.apple.com/documentation/security/ksecusedataprotectionkeychain). The ad hoc build lacks a provisioned identity. Its legacy query path and a supplied accessibility attribute do not prove the requested protection class. Switching stores blind could strand existing entries. Test the transition with an entitled build and a recovery copy. The CISO objection remains a release gate even if the narrow injected write-failure scenarios pass.

## Product possibilities, separate from defects

1. Study whether people prefer an optional denser comparison view. The current 398 × 580 layout shows two complete two-window accounts plus part of a third. Test accuracy and time to identify the tightest quota with real long labels before changing density.
2. Evaluate a user-initiated, redacted single-account diagnostic export. Establish its purpose, retention and consent controls first. Keep secrets and unrelated profiles out of it.
3. Benchmark the five jobs against a credible alternative. The current evidence supports a multi-account workflow but establishes no market ranking.
4. Profile synchronous storage on the main actor before considering an asynchronous writer. Require identical ordering and durability in the overlap and recovery tests. Check aggregate concurrency under real service limits before tuning the scheduler.
