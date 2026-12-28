# 21 · Continuing the ShadowTracker review

## 1.4.0 Preview 1 (7) · testing only

[Build 7 evidence and recovery](EVOLUTION-V2.md) supersedes the publication instructions for older candidates. The owner authorized a public prerelease at `v1.4.0-preview.1` while **1.3.0 (4) remains stable**. Retain the older build 6 draft separately. Do not promote either version to stable on the strength of synthetic or same-host checks. The replacement endurance run uses the older core. Require build-specific endurance, provider and Keychain checks, physical keyboard and VoiceOver, energy, OS and clean-machine verification and a fresh board decision. General release remains **VERIFICATION INCOMPLETE**.

[Public download and recovery](Evidence/Preview7/recovery.log) passed for the signed app, fresh Git clone and separate source ZIP at ff79d29. All 243 tests passed in each local configuration and both public source rebuilds. GitHub still lists 1.3.0 as latest stable.

The build 7 release core from the public clone started its independent 48-hour run December 28 at 18:31 Eastern. Use workspace scratch/st-v2-1821/soak and the [endurance audit procedure](Evidence/Launch/README.md#endurance-receipt). Check observations, errors, process identity, completion and exit separately from the older build 6 run in scratch/st-1228/soak. Earliest preview completion is December 30 after 18:31 Eastern. A build 6 checkpoint cannot certify build 7. Preserve both folders. Do not promote any draft.

## Historical record

## 1.4.0 (6) · VERIFICATION INCOMPLETE

[Build 6 gate review](BUILD6.md) supersedes the historical release status below. Apple notarization, Gatekeeper, both hosted privacy presses and a paused-profile upgrade and rollback passed. ST-74, ST-77 and ST-83 passed their isolated rechecks. The release remains blocked by live qualification, endurance and a fresh board decision.

## Earlier evidence

## Prior · 1.4.0 (5) · VERIFICATION INCOMPLETE

[Evolution results](EVOLUTION.md) and [release decision](20-FINAL-RELEASE-DECISION.md) supersede the historical status below. Code through a3b3d55. Use the review branch and preserve main at the last release pending certification. 237 tests × 4 passed, plus a clean release suite. Two fixture and packaging failures were resolved. Gatekeeper rejected the signed ZIP’s extracted app pending notarization checks. The recovery callback and restart correction passed. Live accounts, Keychain, accessibility and hardware gates remain open. See the register for three new corrected findings and three inherited holds. Resume with the original ST-74, ST-77 and ST-83 comparison matrices. The R16 benchmark scripts are incomplete historical work and have no final receipts. Use Evidence/Evolution/check.py for the new run.

## Historical review snapshot

## Scope and recovery

ShadowTracker is the selected macOS project. Shadowfetch names the board protocol and review directory. Use the workspace repository `projects/shadowtracker` on local branch `review/five-perspectives-20261227`. Check `git status --short --branch` and `git log -22 --oneline` before editing. No preexisting user edits were present at discovery. The original v1.3.0 build 4 is available on `checkpoint/pre-review-20261227` at `3dea6f52e15929b12e6a5cce02ea5dd8dd383955`. The reviewed software is `8cf78de2a55f7b13420649414cdef574a9bd2384`. Evidence at 2bb8742 includes the R9 harnesses and logs. Later report commits do not change the application. Compare with `git diff 3dea6f5..8cf78de -- README.md Scripts Sources Tests`. Preserve later edits and restore an older revision into a separate disposable directory if a comparison is needed.

Everything is local. No remote branch was updated. No installation, external submission, deployment, live subscription use, credential migration, real Keychain modification or permission change was part of this run. Do not treat the earlier installation or deletion requests as current deployment authorization. The ignored development bundle in dist is ad hoc signed. A prior output at that path must be preserved when repackaging.

## Records to read first

1. [Dashboard](00-MASTER-DASHBOARD.md), [release decision](20-FINAL-RELEASE-DECISION.md), [remaining gates](19-REMAINING-IMPROVEMENTS.md). Use the latest decisions at the end of the [register](13-DEFECT-REGISTER.md). Older failures, counts and score tables are retained as history.
2. [Score sequence](17-BEFORE-AFTER-SCORES.md), the 11 role reports numbered 02–12 and the [challenges](18-CROSS-EXAMINATION.md) give the reasons. Keep every score separate from verification coverage.
3. [Regression report](16-REGRESSION-REPORT.md), [test matrix](14-TEST-MATRIX.md), [correction log](15-CORRECTION-LOG.md) and [file list](Evidence/changes.tsv). Evidence/r15 has the candidate logs and 26 images. Evidence/Helper, Evidence/CreditLayout and Evidence/Retry/ax15 hold supplemental before and after observations. Evidence/Performance/r15 contains the matched measurements. Synthetic identities, disposable homes and mocks were deliberate.
4. Read [product assessment](../.ai-learning/PRODUCT_EXCELLENCE.md) and the project learning log before a new production run. The workspace Bookmark job is product-review with profile mac-arm64-swift64-isolated-v1. Archive scores on their original scales.

## Recheck without touching user accounts

From the repository root on a development Mac, use a disposable home. SwiftPM builds the core archive used by the hosted tests. Use distinct work directories for sanitizers and a fresh output for packaging. The scripts below keep the original evidence in place.

```sh
set -eu
work="$(mktemp -d "$PWD/../../scratch/shadowtracker-recheck.XXXXXXXX")"
mkdir "$work/home" "$work/tmp"
export HOME="$work/home" CFFIXED_USER_HOME="$work/home" TMPDIR="$work/tmp"
swift test
swift test -c release
swift test --sanitize=thread --scratch-path "$work/tsan"
swift test --sanitize=address --scratch-path "$work/asan"
swift build -c release --scratch-path "$work/clean"
bash Shadowfetch-Review/Evidence/Accessibility/run.sh
for harness in Controls Windows Disclosure Retry PackagingRace Helper
do
  python3 -B "Shadowfetch-Review/Evidence/$harness/run.py"
done
bash Shadowfetch-Review/Evidence/Discovery/run.sh
bash Shadowfetch-Review/Evidence/CreditLayout/run.sh
bash Shadowfetch-Review/Evidence/render.sh "$work/screens"
SHADOWTRACKER_DIST="$work/package" Scripts/build-app.sh
codesign --verify --strict --verbose=2 "$work/package/ShadowTracker.app"
python3 -B Shadowfetch-Review/Evidence/check_results.py
bash Shadowfetch-Review/Evidence/V2/run.sh
python3 -B Shadowfetch-Review/Evidence/Performance/r15/report.py
```

Use the [launch procedure](Evidence/Launch/README.md) only with a verified matching local bundle at the default development output and a disposable home. It can briefly show a menu. The [matched benchmark](Evidence/Performance/README.md) needs the isolated original library built from the checkpoint, with local discovery disabled for the fixture. Scratch paths are disposable, so confirm the original archive and digest before rerunning. Use the committed CSV files to recompute existing comparisons without those binaries.

For the latest run, preserve the [tagged inputs and paired comparison](Evidence/Performance/r15/). Older unmarked caches intentionally produce different first-open behavior. Use explicit fixtures for both. The four latest automated test configurations cover 230 unique methods. All 307 hosted assertions, the three window mutations, 16 packaging races and four local starts are accounted for in the regression report. Recheck the full set if the code changes. Keep live and offline evidence separate.

## Next evidence

Prioritize genuine live gates in [19](19-REMAINING-IMPROVEMENTS.md). Begin with an isolated Mac login and approved test accounts. Match two same-provider profiles against the provider UI, then perform the five jobs by keyboard and VoiceOver. Recheck both privacy press returns. Validate the actual Keychain choice, revoked access and credential migration in a provisioned build before changing stores. Retain a recoverable copy of the support folder for upgrade and rollback. Never attach its raw contents to review evidence. Keep account identity separate from row UUID across a missing list, changed folder, failed poll, late repair, Preview and two reopens.

Record new results as a new review round. A reopened defect needs a link to its failing evidence and a fresh independent decision. Only the chair may make the release recommendation. Publication always requires separate authorization.
