# Evolution V2 · ShadowTracker

## Pre-change baseline, December 28

Public stable 1.3.0 (4) at 3dea6f5. Starting checkpoint 6278795 is the publicly pushed review branch with the same product files as the private 1.4.0 (6) draft at e31f366. Clean tree, 237 debug tests passed (7.168 s, 21.21 s including build). No open issues, PRs or Actions workflows returned. See 01-PROJECT-OVERVIEW, BUILD6 and the first EVOLUTION report for the existing native architecture, jobs and release constraints. V2 targets 1.4.0 (7) as a public testing preview with 1.3.0 retained as stable. No production certification is implied.

These are narrow measurements, not overall quality scores. Seek 20% improvement on each comparable quantity. For a missing control target full coverage and report the absolute change. Preserve ceilings and report unknowns separately.

| Category | Build 6 baseline | Target |
|---|---|---|
| Functionality | Mixed expired and live model pools untested | Both pools choose live quota |
| Performance | Measure original 48-model parser before editing | Reduce median by 20% |
| Reliability | Equal quota ties depend on unordered iteration | Deterministic date on both pools |
| Stability | 237 tests in each configuration. First endurance run interrupted | Preserve clean runs and monitor separately |
| Interface | 0/4 discovery shortcuts shown by help or menu | 4 |
| Experience | 0/3 primary discovery buttons have direct shortcut | 3 |
| Accessibility | 0 keyboard rescan paths | 1, with disabled and preview controls |
| Code quality | 2 independent model minimum selection blocks | 1 common rule |
| Architecture | 2 trend segmentation passes per expanded chart | 1 shared representation |
| Maintainability | 0 shared launch metadata checks | Common version guard |
| Privacy | 0 hosted keyboard discovery preview exclusion checks | 1 negative control |
| Automated testing | 237 unique cases | Add cases for each new risk |
| Error handling | 0 keyboard retries from simulated scan denial | 1 safe retry |
| Resource efficiency | 48 date conversions for 48 rows sharing two timestamps | At most 2 for this workload |
| Compatibility | One qualified local architecture, macOS 14 declared | Preserve build floor, separate runtime limits |
| Data integrity | 0 dedicated mixed-expiration pool tests | Expired and invalid values cannot mask current readings |
| Documentation | 0 preview recovery guides | 1 tested source and binary procedure |
| Dependencies | 0 third-party Swift dependencies | Retain 0 |
| Installation | 0 publicly downloadable 1.4.0 binaries | 1 verified preview ZIP |
| Production readiness | 0 anonymous tagged-source rebuilds of 1.4.0 | 1 fresh public build plus tests |

## Preview 1 validation

Build 7 product files froze at 2964542. Later commits through the preview tag change only reports, documentation and the routing test extractor. See the [public prerelease](https://github.com/ShadowfetchStudio/ShadowTracker/releases/tag/v1.4.0-preview.1) and [app and source recovery procedure](../README.md#recover-the-preview-on-another-mac). Download the ZIP ending in **-7.zip** to run the program. The separate **-7-source.zip** is a Git archive. It contains project files, tests, artwork, scripts and review evidence. Use the tag to recover history from Git. This release does not include the owner's signing identity, local workspace automation or accounts.

### Reproduction and limits

- **Destruction and reconstruction.** On 6278795, four of six Antigravity tests failed with 18 assertions. After the fix, the six passed along with all prior cases. [Test inventory](Evidence/Preview7/tests.log) records the same 243 distinct cases in each of debug, release, Thread Sanitizer and Address Sanitizer. Run swift test, then repeat with -c release and each --sanitize option in a separate scratch path. Compilers reported no product warnings. See [ST-87 and ST-88](13-DEFECT-REGISTER.md#preview-1-follow-up).
- **Acceleration.** Compile [Pools.swift](Evidence/Preview7/Pools.swift) with swiftc -O against each revision's release ShadowTrackerCore library, using -I .build/release -L .build/release -lShadowTrackerCore. Run with arguments 2 and 48 independently. Five warmups, 100 parses per process, eight pairs per input, alternating which revision runs first. [Observed medians](Evidence/Preview7/performance.log) in ms per response fell 2.0530 → 0.1777 with two shared resets (91.35% less time). All distinct dates took 1.8647 → 1.8910 (1.41% more). The latter missed the target. Other local work overlapped the test. No whole-app speed or battery inference.
- **Refinement.** [Hosted and fixture results](Evidence/Preview7/fixtures.log) comprise 49 dashboard, 17 discovery, 8 layout, 64 controls, 81 routing, 24 disclosure, 71 retry and 8 helper checks, plus three routing negative controls, 16 simulated packaging races and 260 replay observations. The first routing extractor failed when the button gained multiline modifiers. It now checks the whole chain and requires exactly one disabled condition. Seven harnesses still report a deprecated accessibility inspection setter. Manually inspected five of 28 hosted renders including light welcome, expanded card and setup, dark accounts and sample dashboard. Compact fixtures showed the controls, scrollable list and trend. This cannot confirm VoiceOver, hardware input, menu dispatch or all layouts. When every profile is paused use Manage Accounts to reach discovery.
- **Certification.** [Signed archive checks](Evidence/Preview7/distribution.log) on one Apple silicon Mac include strict signature, hardened runtime, Apple notarization, stapling, Gatekeeper, empty and paused isolated starts, a 4 → 7 → restored 4 paused account and six simultaneous-process or restart comparisons. Five metadata unit tests also passed. No change to system Applications or live profiles. The ZIP digest is 7db599e035ebdb08b96a17ec068d2329c8742c8755f98f8d4d4d20ff5b5d4216. Previous stable ZIP digest matched 98aa2e2036fa80131001fbb8d4de11a9488e36b7704e85e301227a5751032bc1. A paused upgrade can leave an empty cache. The harness checks that the cache contains no readings and that the restored directory matches the backup before reopening.

GitHub publication is authorized for testing only. General release remains blocked. The interrupted run and the replacement build 6 synthetic core run cannot qualify build 7. Do not join samples across processes. Require live service comparison, Keychain and browser authorization, sleep, permissions, physical keyboard and VoiceOver, energy and minimum OS runs, separate clean-machine installation and an independent board vote. See [the outstanding work](19-REMAINING-IMPROVEMENTS.md).
