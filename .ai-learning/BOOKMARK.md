# Bookmark Learning Loop — shadowtracker

Read the rules and unresolved issues before each production run. Only verified corrections count as eliminated work.

## Run History

| Run | Date | Version | Build+Test (s) | Crucible Score | Mistakes / Retries | Time-Wasting Tasks Eliminated | Pre-Flight Rule Added |
| --- | --- | --- | ---: | ---: | --- | --- | --- |
| 1 | 2026-12-27 | 3dea6f5 | pending | pending | legacy-peak ×1, stale-assertions ×1, receipt-revision ×1, distribution-ticket ×1, sampling-boundary ×1 | None verified | Restart during the outage before restoring history. Recheck both conflicting and identical exports and verify the distribution ticket before any tag. <!-- measured --> |
| 2 | 2026-12-27 | 846fc64 | pending | pending | notary-profile ×1, privacy-action ×1, live-qualification ×1 | None verified | Check the endurance log for gaps, then require live account, VoiceOver, Keychain and fresh board evidence before publishing the draft. <!-- measured --> |
| 3 | 2026-12-27 | cedd8ec | 76.72 | pending | legacy-attach ×1 | legacy-attach | Check disk-image protocol, mount identity, byte limit and separate device before creating any filler. Use diskutil image attach. <!-- measured --> |
| 4 | 2026-12-28 | 6234add | 37.94 | pending | endurance-interruption ×1, launch-registration ×1 | None verified | Verify exit, completion marker and elapsed gaps for each endurance process separately. Never join interrupted runs. <!-- measured --> |
| 5 | 2026-12-28 | 6278795 → ff79d29 | 65.115 | pending | pool-reset ×1, library-ready ×1, shortcut-binding ×2, view-pair ×1, rescan-extractor ×1, refspec-shell ×1 | pool-reset, library-ready, shortcut-binding, view-pair, rescan-extractor, refspec-shell | Before promoting a tag, recover from both public assets in new homes, compare the Git commit and latest stable API, then verify the exact build’s independent endurance receipt and live gates. <!-- measured --> |

## Bookmark evidence

<details><summary>Run 1 · product-review · blocked · timing pending</summary>

~~~json
{
  "job": "product-review",
  "profile": "mac-arm64-swift64-isolated-v1",
  "unit": "run",
  "units": 1,
  "seconds": null,
  "outcome": "blocked",
  "evidence": "Shadowfetch-Review/EVOLUTION.md and Evidence/Evolution/check.py. Candidate 1.4.0 build 5. Elapsed across interrupted sessions unknown.",
  "issues": {
    "legacy-peak": {
      "kind": "rework",
      "count": 1,
      "seconds": null,
      "cause": "A replay erased original check time",
      "change": "Retain first check separately and restart twice during the outage"
    },
    "stale-assertions": {
      "kind": "rework",
      "count": 1,
      "seconds": null,
      "cause": "Guidance and success strings changed",
      "change": "Assert both setup keys and restore local output contract"
    },
    "receipt-revision": {
      "kind": "mistake",
      "count": 1,
      "seconds": null,
      "cause": "Historical audit read current sources",
      "change": "Pin historical source digests to the evidence revision"
    },
    "distribution-ticket": {
      "kind": "wait",
      "count": 1,
      "seconds": null,
      "cause": "No stapled ticket and Gatekeeper rejected signed build",
      "change": "Validate signing workflow and notarization before release"
    },
    "sampling-boundary": {
      "kind": "wait",
      "count": 1,
      "seconds": 67,
      "cause": "Full histories were nearing expiration",
      "change": "Start matched timing early in a fresh sampling interval"
    }
  },
  "verified": {},
  "metrics": {
    "unique_tests": 237,
    "hosted_checks": 309,
    "swift_cache_kib": 3593456,
    "isolated_starts": 4
  },
  "quality": {
    "Workflow efficiency": "partial | Hosted workflows only",
    "Usability": "partial | Editor callback passed, live setup pending",
    "Reliability": "partial | Recovery passed, endurance pending",
    "Performance": "partial | Four local pairs, 12 accounts slower",
    "Visual craftsmanship": "partial | Hosted layouts only",
    "Distinctive value": "pending",
    "Accessibility": "partial | Two false AXPress results",
    "Testing": "pass | 237 tests in four builds and clean release",
    "Security and data integrity": "partial | Recovery tests passed, Keychain migration open",
    "Distribution readiness": "fail | Gatekeeper rejected signed build"
  },
  "next": "Restart during the outage before restoring history. Recheck both conflicting and identical exports and verify the distribution ticket before any tag.",
  "run": 1,
  "date": "2026-12-27",
  "version": "3dea6f5",
  "build_test_seconds": null,
  "crucible": null
}
~~~

</details>

<details><summary>Run 2 · product-review · blocked · timing pending</summary>

~~~json
{
  "job": "product-review",
  "profile": "mac-arm64-swift64-isolated-v1",
  "unit": "run",
  "units": 1,
  "seconds": null,
  "outcome": "blocked",
  "evidence": "Shadowfetch-Review/BUILD6.md and Evidence/Build6. GitHub draft ZIP redownload matched, stapling and Gatekeeper passed. Endurance and live gates pending.",
  "issues": {
    "notary-profile": {
      "kind": "rework",
      "count": 1,
      "seconds": null,
      "cause": "Two referenced profiles unavailable",
      "change": "Use signed-in Xcode Developer ID export and verify team"
    },
    "privacy-action": {
      "kind": "rework",
      "count": 1,
      "seconds": null,
      "cause": "Native switch returned false after changing state",
      "change": "Use native checkbox with direct label and assert both states and return values"
    },
    "live-qualification": {
      "kind": "wait",
      "count": 1,
      "seconds": null,
      "cause": "No trusted accessibility runner or isolated provider login",
      "change": "Verify approved test profiles and accessibility trust before live workflows"
    }
  },
  "verified": {},
  "metrics": {
    "unique_tests": 237,
    "hosted_checks": 311,
    "verified_draft_downloads": 1,
    "profile_rollback_trials": 1
  },
  "quality": {
    "Workflow efficiency": "partial | Paused upgrade, live workflows pending",
    "Usability": "partial | Hosted controls only",
    "Reliability": "partial | Recovery verified, soak running",
    "Performance": "partial | Eight pooled comparisons pass, reopening slower",
    "Visual craftsmanship": "partial | Hosted variants only",
    "Distinctive value": "pending",
    "Accessibility": "partial | Both presses true, live VoiceOver pending",
    "Testing": "pass | 948 XCTest executions plus 311 hosted checks",
    "Security and data integrity": "partial | Quota recovery passed, provisioned Keychain checks open",
    "Distribution readiness": "partial | Notarized draft downloaded and launched, clean machine pending"
  },
  "next": "Check the endurance log for gaps, then require live account, VoiceOver, Keychain and fresh board evidence before publishing the draft.",
  "run": 2,
  "date": "2026-12-27",
  "version": "846fc64",
  "build_test_seconds": null,
  "crucible": null
}
~~~

</details>

<details><summary>Run 3 · local-recovery · passed · timing pending</summary>

~~~json
{
  "job": "local-recovery",
  "profile": "arm64-build6-synthetic",
  "unit": "run",
  "units": 1,
  "seconds": null,
  "outcome": "passed",
  "evidence": "Shadowfetch-Review/BUILD6.md, Evidence/Build6/storage.log. Local signed-app storage workload only.",
  "issues": {
    "legacy-attach": {
      "kind": "rework",
      "count": 1,
      "seconds": null,
      "cause": "Deprecated hdiutil attach returned permission denied",
      "change": "Use diskutil image attach with explicit scratch mount and ownership."
    }
  },
  "verified": {
    "legacy-attach": "Verified STFixture size and disk image transport, real ENOSPC and successful eject."
  },
  "metrics": {
    "blocked_restarts": 2,
    "permission_recovery_seconds": 62.2,
    "synthetic_profiles": 2
  },
  "quality": {
    "Workflow efficiency": "pending",
    "Usability": "pending",
    "Reliability": "pass | Two full-disk restarts preserved data and automatic recovery passed",
    "Performance": "partial | One unattended recovery observed in 62.2 seconds",
    "Visual craftsmanship": "pending",
    "Distinctive value": "pending",
    "Accessibility": "pending",
    "Testing": "pass | Signed executable and bundled helper exercised under isolated storage faults",
    "Security and data integrity": "pass | EACCES withheld affected reading and preserved sibling progress",
    "Distribution readiness": "partial | Stapled ZIP passed local Gatekeeper, separate host pending"
  },
  "next": "Check disk-image protocol, mount identity, byte limit and separate device before creating any filler. Use diskutil image attach.",
  "run": 3,
  "date": "2026-12-27",
  "version": "cedd8ec",
  "build_test_seconds": 76.72,
  "crucible": null
}
~~~

</details>

<details><summary>Run 4 · local-recovery · partial · timing pending</summary>

~~~json
{
  "job": "local-recovery",
  "profile": "arm64-build6-conflicts",
  "unit": "run",
  "units": 1,
  "seconds": null,
  "outcome": "partial",
  "evidence": "Shadowfetch-Review/BUILD6.md and Evidence/Build6/conflicts.log, endurance-interrupted.log. New run pending.",
  "issues": {
    "endurance-interruption": {
      "kind": "rework",
      "count": 1,
      "seconds": null,
      "cause": "First run ended without exit evidence before the next boot",
      "change": "Record stderr, exit and PID through a separate wrapper."
    },
    "launch-registration": {
      "kind": "mistake",
      "count": 1,
      "seconds": null,
      "cause": "One-shot job registration returned I/O error 5",
      "change": "Use a detached user supervisor in a new scratch folder."
    }
  },
  "verified": {},
  "metrics": {
    "conflict_comparisons": 6,
    "interrupted_observations": 878,
    "interrupted_elapsed_s": 36930
  },
  "quality": {
    "Workflow efficiency": "pending",
    "Usability": "pending",
    "Reliability": "partial | Conflict recovery passed, replacement endurance in progress",
    "Performance": "pending",
    "Visual craftsmanship": "pending",
    "Distinctive value": "pending",
    "Accessibility": "pending",
    "Testing": "pass | Six signed binary comparisons and two reopens",
    "Security and data integrity": "partial | Synthetic profiles unchanged, live account qualification pending",
    "Distribution readiness": "pending"
  },
  "next": "Verify exit, completion marker and elapsed gaps for each endurance process separately. Never join interrupted runs.",
  "run": 4,
  "date": "2026-12-28",
  "version": "6234add",
  "build_test_seconds": 37.94,
  "crucible": null
}
~~~

</details>

<details><summary>Run 5 · evolution · passed · 658.57 s</summary>

~~~json
{
  "job": "evolution",
  "profile": "arm64-mac27-build7",
  "unit": "run",
  "units": 1,
  "seconds": 658.57,
  "outcome": "passed",
  "evidence": "Public testing preview only. Shadowfetch-Review/EVOLUTION-V2.md and Evidence/Preview7/recovery.log cover tag, 1,736 matching files, checksums and all three launches. Stable qualification incomplete.",
  "issues": {
    "pool-reset": {
      "count": 1,
      "kind": "rework",
      "seconds": null,
      "cause": "An expired low balance masked current readings and dictionary order determined ties.",
      "change": "Prefer current, then tightest, then earliest known reset. Cache validated dates per response."
    },
    "library-ready": {
      "count": 1,
      "kind": "rework",
      "seconds": null,
      "cause": "Benchmark compilation raced the baseline build.",
      "change": "Wait for a completed release library before linking."
    },
    "shortcut-binding": {
      "count": 2,
      "kind": "rework",
      "seconds": null,
      "cause": "Shift and key case either missed discovery or also accepted plain Command-F.",
      "change": "Use Option-Command-L and test ordinary keys too."
    },
    "view-pair": {
      "count": 1,
      "kind": "rework",
      "seconds": null,
      "cause": "The view harness compiled during a two-file initializer change.",
      "change": "Compile against a matched pair of chart consumer and producer."
    },
    "rescan-extractor": {
      "count": 1,
      "kind": "rework",
      "seconds": null,
      "cause": "The disabled modifier moved to a separate line.",
      "change": "Limit extraction to the full button modifier chain."
    },
    "refspec-shell": {
      "count": 1,
      "kind": "rework",
      "seconds": null,
      "cause": "A zsh modifier changed an unbraced variable before a colon.",
      "change": "Use explicit git fetch origin tag syntax and separately compare an anonymous clone."
    }
  },
  "verified": {
    "pool-reset": "Four red methods before, six of six green in four configurations plus both public rebuilds.",
    "library-ready": "All sixteen paired comparisons completed with checks on both pool values and resets.",
    "shortcut-binding": "Hosted dashboard and settings callbacks passed including preview exclusion and plain key controls.",
    "view-pair": "All 28 renders generated and four local suite configurations passed.",
    "rescan-extractor": "81 routing checks and three deliberately broken variants passed their expected outcomes.",
    "refspec-shell": "Both resolved to ff79d29 and matched the downloadable archive."
  },
  "metrics": {
    "xctest_cases": 243,
    "local_configurations": 4,
    "hosted_and_fixture_checks": 322,
    "paired_shared_ms_before": 2.053027915,
    "paired_shared_ms_after": 0.177651875,
    "paired_unique_ms_before": 1.864686465,
    "paired_unique_ms_after": 1.890983125,
    "public_app_bytes": 2881330,
    "public_source_bytes": 19892385,
    "public_source_files": 1736,
    "clean_clone_test_seconds": 39.994,
    "clean_clone_package_seconds": 25.121,
    "public_app_ready_ms": 193.102,
    "removed_scratch_kib": 6497960
  },
  "quality": {
    "Workflow efficiency": "partial | Three discovery button shortcuts work in hosted views. Human timing pending.",
    "Usability": "partial | Recovery was repeated through three public paths. Real user journeys open.",
    "Reliability": "partial | Four test configurations, six conflict observations and isolated rollback passed. Endurance running.",
    "Performance": "partial | Shared reset parser time fell 91.35 percent. Unique resets measured 1.41 percent slower.",
    "Visual craftsmanship": "partial | Inspected five of 28 local synthetic renders including both appearances.",
    "Distinctive value": "partial | Two distinct shared model pools select current balances. No comparative live service test.",
    "Accessibility": "partial | Hosted shortcut and rescan checks passed. Physical keyboard and VoiceOver pending.",
    "Testing": "pass | 243 methods in four configurations and two fresh public source builds.",
    "Security and data integrity": "partial | Signed download verified independently. Private login migration not exercised.",
    "Distribution readiness": "pass | Authorized preview only. Public app and source verified. Latest stable remains 1.3.0."
  },
  "next": "Before promoting a tag, recover from both public assets in new homes, compare the Git commit and latest stable API, then verify the exact build’s independent endurance receipt and live gates.",
  "run": 5,
  "date": "2026-12-28",
  "version": "6278795 → ff79d29",
  "build_test_seconds": 65.115,
  "crucible": null
}
~~~

</details>
