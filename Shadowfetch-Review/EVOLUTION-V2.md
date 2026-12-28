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
