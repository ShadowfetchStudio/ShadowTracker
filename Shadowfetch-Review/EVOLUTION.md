# Evolution 20×20 · 1.3.0 (4) → 1.4.0 (5) candidate

## 1.4.0 (6) · VERIFICATION INCOMPLETE

[Build 6 gate review](BUILD6.md) supersedes the historical release status below. Apple notarization, Gatekeeper, both hosted privacy presses and a paused-profile upgrade and rollback passed. ST-74, ST-77 and ST-83 passed their isolated rechecks. The release remains blocked by live qualification, endurance and a fresh board decision.

## Earlier evidence

The shipped baseline is 3dea6f5. This continuation starts at 3d8753d, after 16 review rounds. The new baseline rerun passed 235 XCTest cases in 7.512 s. No open GitHub issues, PRs or Actions workflows were returned. See 01 for architecture, 13 for inherited defects and 19 for release gates.

## Baseline and targets before implementation

Seek at least 20% relative improvement where a comparable quantity exists. For binary controls aim for full coverage. Zero baselines have no relative percentage. Retain existing ceilings. These are targeted checks, not domain scores.

| Domain | R16 measurement or unknown | Target |
|---|---|---|
| Functionality | 0/1 legacy Muse primary actions open requested editor | 1 |
| Performance | 7.512 s debug suite, application speed unmeasured here | Preserve runtime budget, repeat matched workload |
| Reliability | Outage restart before repair untested | Reproduce and pass |
| Stability | 4 isolated launches | Preserve all |
| UI | 2/3 refresh, privacy and add labels have 24 pt minima | 3 |
| UX | 0/1 Antigravity folder hints specify a single account | 1 |
| Accessibility | 2 unresolved press returns | 0 and live keyboard completion |
| Code quality | 2 separate provider-only recovery decisions in card and Settings | 0 |
| Architecture | 0 shared profile recovery policies for those views | 1 |
| Maintainability | 0 automated archive verification commands | 1 |
| Privacy | 0 distribution checks reject ad hoc signatures in archive tooling | 1 |
| Testing | 235 distinct XCTest cases | Cover all new behaviors |
| Errors | 0/1 Claude bundle hints specify both configuration keys | 1 |
| Resources | 8.0 GiB review scratch at discovery | Remove ≥20% disposable bytes |
| Compatibility | 1 host architecture exercised | Preserve arm64 and check x86_64 compilation |
| Integrity | 0 tests for first-check persistence during legacy history outage | ≥1 |
| Documentation | 0 candidate changelogs | 1 with rollback |
| Dependencies | 0 third-party Swift packages | Preserve 0 |
| Distribution | 0 scripted ZIP extraction checks | 1 |
| Readiness | 0 verified public candidate releases | 1 after all gates |

## Results · three continuation iterations

1. Reproduced the hidden weekly balance across a legacy history outage. Preserved first-check evidence independently of the latest poll in 90a7b70. A second reviewer confirmed the failing case and the unchanged expired-at-first-check control.
2. Centralized the repair choice in AccountProfile, changed the editor and private prompts, corrected Claude and Cockpit guidance and enlarged the dashboard privacy target in 69b0386. Product review checked the code. A hosted button press verified the callback. The working sample dashboard was inspected in light appearance.
3. Added signed packaging and archive verification in a3b3d55. A separate reviewer verified the Developer ID signature, hardened runtime, timestamp, helper and five archive payloads. Ad hoc, collision and missing-ticket negative tests rejected output as expected. Main and the published version remain unchanged.

| Category | Before → after | Change and remaining limit |
|---|---|---|
| Functionality | Muse file editor route 0 → 1 | Added. Policy test and shared card callback, live Muse pending |
| Performance | 48 × 144 refresh 11.763 → 11.750 ms | 0.11% faster. Full table below |
| Reliability | Outage regression 4 → 0 failed assertions | 100% fewer in one reproduced case |
| Stability | 4 → 4 graceful local starts | 0%. Endurance pending |
| UI | 2 → 3 of three control labels with minimum bounds | +50% source coverage. Physical target testing pending |
| UX | Single-account folder hint 0 → 1 | Added. Comprehension unmeasured |
| Accessibility | 2 → 2 ambiguous Settings actions | 0%. Hosted dashboard 44 → 46 checks, +4.55% |
| Code quality | 2 → 0 duplicate primary route decisions | 100% removed in the two views. Optional browser actions retained |
| Architecture | 0 → 1 shared source policy | Added. Provider access policy remains separate |
| Maintainability | 0 → 1 archive command | Added. Requires developer tools |
| Security and privacy | 0 → 1 Developer ID rejection check for ad hoc packages | Tested. Keychain migration and backup privacy review pending |
| Automated testing | 235 → 237 unique tests | +0.85%. Shipped baseline had 13 tests. Counts measure suite size only |
| Error handling | 0 → 1 complete Claude setup hints | Both keys and the response trigger verified in four bundled views |
| Resource efficiency | 8.0 GiB original review folder, 2,827,296 KiB of its old caches removed | About 34% of original footprint cleared. Additional cleanup below. App RSS rose slightly |
| Compatibility | 1 → 2 architectures compiled | +100% build coverage only. Intel deprecation warning, no Intel execution |
| Data integrity | 0 → 1 restart-before-repair tests | Added. Both restored launches retained the 74% historical peak and 76% weekly balance |
| Documentation | 0 → 1 candidate changelogs | Added migration, rollback, build and signing guidance |
| Dependencies | 0 → 0 external Swift packages | Ceiling retained. Python 3 still needed for Claude |
| Installation and distribution | 0 → 1 automated archive round trip | Added. Four extracted launches. No clean-machine install |
| Production readiness | 0 → 0 verified new public releases | Blocked. No Apple submission, tag or merge |

### Matched local refresh

[Receipts](Evidence/Evolution/pairs.log) compare 3d8753d and 69b0386 on the same Apple silicon host using debug core libraries and synthetic Codex accounts. Six alternating process pairs per shape. 576 disposable stores checked. Positive time changes are slower. The scope excludes network, live provider behavior and battery use. The older R15 comparison against R14 exceeded the 10% limit at full depth. These new pairs do not supersede that comparison.

| Accounts × samples | Before ms | After ms | Time change | Median peak RSS MiB |
|---|---:|---:|---:|---|
| 12 × 24 | 1.500 | 1.570 | +4.64% | 9.12 → 9.23 |
| 48 × 24 | 3.887 | 3.855 | −0.82% | 11.40 → 11.46 |
| 12 × 144 | 3.432 | 3.637 | +5.96% | 11.14 → 11.31 |
| 48 × 144 | 11.763 | 11.750 | −0.11% | 18.73 → 18.88 |

### Evidence and limitations

Run `python3 -B Shadowfetch-Review/Evidence/Evolution/check.py` for [candidate receipts](Evidence/Evolution/). All 237 cases passed in debug, release, Thread Sanitizer and Address Sanitizer. A separate clean release export passed all 237 again. The 309 hosted checks cover dashboard 46, controls 56, windows 81, discovery 15, disclosure 24, retry 71, helper 8 and credit layout 8. Three window negative controls and 52 replay cases with 260 observations passed. Archived checks include a CLI timing failure followed by 20 passes. Test-only accessibility APIs generated deprecation warnings. Obsolete helper copy assertions and a package output change failed four and two cases respectively. Stronger helper assertions and restored ad hoc output passed all eight and 16. The old receipt audit now reads the original source from Git. It requires full history.

The signed arm64 candidate ZIP SHA-256 is `9332a22309120e2683cb050559c1cf58701e7d732a85ecae78e6fcd8aaa1272d`. Missing stapling returned 65. Gatekeeper rejected this candidate. No repository notarization profile was configured. Signing alone cannot establish permission to release. See [remaining checks](19-REMAINING-IMPROVEMENTS.md).

Cleanup removed 3,593,456 KiB of SwiftPM caches including this run's disposable build roots, plus 38,880 synthetic benchmark stores containing 4,712,577,207 logical bytes. The counts use different units and do not measure net free space. Only four-file stores with matching fixture identifiers, labels and measurement receipts qualified. Retained benchmark summaries, input seeds, source, synthetic test code and recovery checkpoint. Regenerate disposable stores to rerun any raw-store inspection.

The twelve perspectives were covered through the earlier board, independent engineering, customer and release rechecks, and separate verification of test, timing and documentation evidence. No fresh twelve-person vote was taken. The last complete board table remains historical. None of these narrow metrics establishes a 20% product-wide improvement.
