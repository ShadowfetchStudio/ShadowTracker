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

## Published preview and recovery drill · December 28, 2026

**Public preview verified. General release verification incomplete.** [Preview 1, 1.4.0 (7)](https://github.com/ShadowfetchStudio/ShadowTracker/releases/tag/v1.4.0-preview.1) was published at 23:30:03 UTC. Its target and tag match ff79d29c860235024de43ae7abd9fee32e1e7fca. The default branch remains at 3dea6f5 and [1.3.0 (4)](https://github.com/ShadowfetchStudio/ShadowTracker/releases/tag/v1.3.0) is still GitHub's latest stable version. Build 6 remains a private draft. No release PR, open ShadowTracker PR or required Actions workflow was found. No stable merge or promotion occurred.

The [recovery receipt](Evidence/Preview7/recovery.log) includes SHA-256 digests, byte counts, launch measurements and build timings. Each public asset was downloaded without signing in. All three matched their local files and GitHub digests. The signed download launched with a new empty support folder and quit cleanly. An independent reviewer repeated the public download, checksum, signature, ticket, Gatekeeper and stable-release checks. The built-in source downloads are optional. The checksummed source asset alone was sufficient for the build.

A fresh HTTPS clone with no Git credential helper, system or global Git configuration passed git fsck, contained 53 commits reachable from the tag and matched all 1,736 source archive files byte for byte. The clone passed all 243 release tests. A separate extraction of the source ZIP without .git passed the same 243 cases in debug. Both started with empty build folders, separate home and temporary directories and fresh module caches. Both produced valid ad hoc signed release apps that passed a build check and isolated launch. All three starts used the same physical Mac. Neither a fresh OS install nor identical rebuilt signatures was tested. Distribution signing requires a Developer ID identity. No personal data, login state or signing key is needed to recover and run the downloaded app. Local connections and history need a separate private backup.

### Final comparison

Percentages apply to the named measurements only. A new capability with a zero baseline has an absolute count instead of a percentage. Pass rates at their ceiling are retained. A 20% gain across all categories is **not demonstrated**.

| Category | Before | After | Change and remaining limit |
|---|---|---|---|
| Functionality | 2 of 6 new model-pool cases passed on 6278795 | 6 of 6 | +200% on the targeted cases. Live service comparison pending |
| Performance | 2.0530 ms shared, 1.8647 ms unique | 0.1777 ms shared, 1.8910 ms unique | 91.35% less time shared, 1.41% more unique. Parser only |
| Reliability | 4 cases failed | 0 failed | 100% reduction on the six-case regression set. A new response is needed after expiry |
| Stability | 4 of 4 suite configurations passed | 4 of 4 passed | 0 percentage points. Build-specific endurance open |
| Interface | 0 of 4 discovery actions advertised shortcuts | 4 of 4 in menu or help | +4. Physical menu dispatch pending |
| Experience | 0 of 3 buttons with discovery shortcuts | 3 of 3 | +3. No human completion time measured |
| Accessibility | 0 keyboard rescan actions | 1 | +1. Held scans reject repeats. Physical keyboard and VoiceOver open |
| Code quality | 2 separate pool selectors | 1 | 50% fewer implementations. Keep both model families covered |
| Architecture | 2 segment calculations for a drawn expanded trend | 1 | 50% fewer by code inspection. No GPU timing claim |
| Maintainability | 0 shared metadata guards | 1 used by 4 harnesses | +1. Update expected versions on future builds |
| Security and privacy | 0 discovery shortcut preview-exclusion checks | 2 hosted negative checks | +2, dashboard callback and status menu. Keychain migration unverified |
| Automated testing | 237 distinct XCTest cases | 243 | +2.53%. Hosted and fixture assertions 311 → 322 (+3.54%) counted separately |
| Error handling | 0 shortcut retries after simulated folder denial | 1 | +1. Hosted rescan clears error and resets selections |
| Resource efficiency | 48 date parses when 2 valid timestamps recur | 2 | 95.83% fewer by inspection of this fixture. No cross-response cache |
| Compatibility | 1 host architecture, macOS 14 minimum | Same arm64 host and minimum | 0% additional platforms. Minimum OS not run |
| Data integrity | 18 failed pool assertions on one baseline run | 0 | 100% fewer in the rerun. Baseline dictionary iteration can vary the initial count |
| Documentation | 0 preview recovery guides | 1 tested guide | +1. Restore the whole matching folder before rollback |
| Dependencies | 0 third-party Swift packages | 0 | Preserved. Optional Claude helper still requires Python 3 |
| Installation and distribution | 0 public 1.4.0 binaries | 1 verified notarized app ZIP | +1. Isolated same-host upgrade and rollback only |
| Production readiness | 0 anonymous source recovery builds of 1.4.0 | 2 | +2, tag and source asset. Stable approval remains blocked |

### Review and follow-up

Two iterations covered preview engineering and public recovery. Architecture and engineering review consolidated the selectors and chart work. Independent integrity review checked current versus expired readings and missing dates. UX, accessibility and QA checks covered the discovery shortcut collision, protected preview mode and disabled retry. Release engineering tested wrong builds, simulated packaging failures and GitHub delivery. Product review found the partial-restore advice and questioned the all-paused discovery route. The documentation now specifies matching backups and available actions. The independent release recheck found no preview delivery blocker. These passes do not count as twelve new board votes. Historical weighted 88.05, chair 80, product 71 and provisional Crucible 64 remain historical judgments.

For the complete change list run `git diff --name-status 6278795 v1.4.0-preview.1`. Product changes affect AntigravityProbe, AccountCardView, SparklineView, LocalAccountsView, PopoverDashboardView, SettingsView, StatusBarController and Scripts/build-app.sh. Regression files, the launch verifier, README, CHANGELOG and review records accompany the changes. Subsequent review-branch commits carry the post-publication evidence only.

The next priorities are to review the uninterrupted run from the downloaded tag, verify live account ownership and Keychain upgrade and rollback with approved disposable profiles, complete physical input and VoiceOver journeys, and measure energy and startup on a clean minimum-OS Mac. Repeat the unique-reset comparison under controlled load before changing that path. Require a new tribunal before any stable release.

### Handoff and cleanup

The measured preview job starts with the Bookmark draft at 18:20:50 Eastern and ends with the last public-source launch receipt at 18:31:49. The single clean clone release test plus sequential app build took 39.994 + 25.121 = 65.115 seconds. Other tests overlapped and their times are not summed. Logs and completion evidence are separate from release certification.

Removed 26 historical scratch SwiftPM cache roots and 40 disposable preview paths totaling 6,497,960 KiB by du before removal. Verified those paths absent. This is disk usage of removed paths, not a measurement of net space gained. Checked for open files and retained mixed folders, signed distribution files, launch results, both synthetic endurance runs, user profiles and all unrelated projects. See [continuity](21-SESSION-CONTINUITY.md) before any subsequent cleanup.
