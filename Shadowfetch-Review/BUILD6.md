# ShadowTracker 1.4.0 build 6 · VERIFICATION INCOMPLETE

Reviewed source ce7e9ca. The release branch contains the signed candidate's source. The ZIP is a separate Apple silicon artifact. No public tag or approval. The chair independently confirmed notarization, hosted privacy presses, paused-profile migration and the three isolated corrections. The prior 88.05 weighted result and 80 chair rating are historical. No current vote or new score is implied.

## Corrections verified

- [Controls](Evidence/Build6/Controls.log) passed 58/58. The native switch changed state but reported false twice. The checkbox exposes its label directly. After adapting the split-label locator, both presses returned true and state, tooltip, redaction and accessibility values agreed. This does not establish screen reader speech or physical focus.
- [Quota and recovery](Evidence/Build6/quota/README.md) closes ST-74 and ST-83 for the reproduced scenarios. Real R13 file writes, conflicting reset replays, reversed windows, privacy, restarts and stale Muse plan checks passed. These fixtures ran against 846fc64. The only subsequent application source change is the Settings checkbox.
- [Performance](Evidence/Build6/performance/summary.log) closes ST-77 for the pooled refresh gate. All eight comparisons stayed within 10%, even after dropping any one group. Four single groups missed. Reopens were up to 29.30% slower against R7. The 120 process pairs included 5,760 synthetic stores. The identical core was used in build 6. Run summarize.py and compare with summary.log.
- [Notarization](Evidence/Build6/ticket6.log) used the signed-in Xcode Developer ID workflow after both documented command-line profiles were unavailable. Build 5 was also notarized, then superseded by the checkbox change. The build 6 app and extracted copy passed stapling and Gatekeeper. SHA-256 for ShadowTracker-1.4.0-6.zip is `fccde955f44c2af9fe576a796c6f15607aafe1dca17e69922116c76baf29f357`.
- [Upgrade](Evidence/Build6/upgrade.log) used GitHub's published 1.3.0 ZIP, matched against its GitHub digest, and a disposable paused account. Build 4 writes an empty cache even when paused. The test read that cache without repairing it, preserved account bytes, restored the backup and relaunched 4. No credential migration was attempted. Four additional starts passed with empty or paused stores.

## Regression and remaining work

All 237 cases passed in each of debug, release, Thread Sanitizer and Address Sanitizer. [Receipts](Evidence/Build6/) include 311 hosted checks, three window mutation controls, 16 package races, 260 replay observations and two intentional interruptions. Hosted harnesses still warn about deprecated accessibility inspection APIs. No user account was connected.

The release-core endurance run started December 27 at 19:47 Eastern. It uses two synthetic Claude folders, real 30-second polling and periodic disk checks. Check workspace scratch/st-gates-1942/soak/observations.log for completion, gaps and failure output. The first observation alone cannot establish 48-hour reliability. This is a core run, not GUI endurance.

Keep publication blocked pending the remaining [live gates](19-REMAINING-IMPROVEMENTS.md), including authenticated provider comparisons, Keychain migration and denial, live keyboard and VoiceOver journeys, energy, minimum OS, clean-machine installation, recovery under physical storage failure and a fresh board decision. Current host accessibility trust was false. Do not treat the narrow upgrade or timing results as all-platform qualification.

### GitHub draft verification

The private draft attached the notarized ZIP to the reviewed source at e31f366. GitHub reported the expected SHA-256. A fresh authenticated download matched the staged ZIP byte for byte. The extracted app passed strict signature validation, ticket validation and Gatekeeper again. An isolated empty start reached launch notification in 225.7 ms, terminated gracefully and created no usage files. This was a same-host check. The public latest release is still 1.3.0. Keep the draft unpublished until the outstanding board requirements pass.

### Signed-app disk exhaustion and source permissions · December 27

The notarized arm64 executable matched the earlier launch digest and the packaged helper matched its source. Gatekeeper and stapling passed again. The [storage run](Evidence/Build6/storage.log) took 76.72 seconds. Two synthetic profiles used the bundled Python helper. The app ran with a preflighted disposable home on a 32 MiB HFS+ image. With zero blocks available, two launches followed by forced termination preserved the exact cache and history bytes. Restoring free space recovered the newer readings. Two simultaneous instances with identical inputs and a further restart preserved both accounts. This covers termination after startup, not a precisely timed interruption inside an atomic write.

One source then returned EACCES. The blocked account retained its prior trend of 29% used and exposed no current window. Its sibling advanced to 88% used. After permission restoration, both readings reached the expected 35% and 88% without a restart or manual refresh in 62.2 seconds. The image was detached and removed. [Reproduction guidance](Evidence/Launch/README.md) accompanies the harness.

These results narrow the remaining reliability work to conflicting simultaneous inputs, sleep and logout, real provider and credential recovery, and fresh-machine qualification. The live endurance check had 57 sequential observations at 2,376 seconds with no completion marker. The board hold remains in force.

### December 28 · concurrent readings and endurance restart

The [signed-app conflict test](Evidence/Build6/conflicts.log) passed all six cache and trend comparisons in 37.94 seconds. Two running copies shared synthetic profiles. The first started with 14% and 82% used. The second committed a later 28% reading and exited. On the next automatic poll the older instance saw 99% for the same capture time and a newer 68% for its sibling. The committed pair stayed at 28% and 68% through two reopens. A genuinely later export advanced the first account to 31%. Account list bytes were unchanged. This covers stale instances, not simultaneous edits of credentials.

The [first endurance attempt](Evidence/Build6/endurance-interrupted.log) stopped at 878 observations after 36,930 seconds with a longest interval of 43 seconds. No completion marker was written. The Mac booted later, so the prior process cannot continue. Its exit cause is unknown. A replacement began December 28 at 18:09 Eastern using the same executable in a fresh synthetic home. Use Evidence/Launch/check_endurance.py with workspace scratch/st-1228/soak/observations.log and inspect the sibling errors.log and exit record. Checkpoints are scheduled for December 29 at 19:52 and December 30 at 18:15 Eastern. The two runs cannot be added together. The board hold is unchanged.
