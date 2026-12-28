# Bookmark Learning Loop — shadowtracker

Read the rules and unresolved issues before each production run. Only verified corrections count as eliminated work.

## Run History

| Run | Date | Version | Build+Test (s) | Crucible Score | Mistakes / Retries | Time-Wasting Tasks Eliminated | Pre-Flight Rule Added |
| --- | --- | --- | ---: | ---: | --- | --- | --- |
| 1 | 2026-12-27 | 3dea6f5 | pending | pending | legacy-peak ×1, stale-assertions ×1, receipt-revision ×1, distribution-ticket ×1, sampling-boundary ×1 | None verified | Restart during the outage before restoring history. Recheck both conflicting and identical exports and verify the distribution ticket before any tag. <!-- measured --> |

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
