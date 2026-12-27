import Foundation
import XCTest
@testable import ShadowTrackerCore

@MainActor
final class SeriesRecoveryTests: XCTestCase {
    private actor Probe: ProviderProbe {
        let kind = ProviderKind.codex
        let start: Date
        var readings: [(Double, TimeInterval)]

        init(_ start: Date, _ readings: [(Double, TimeInterval)]) {
            self.start = start
            self.readings = readings
        }

        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            let (percent, seconds) = readings.removeFirst()
            return UsageSnapshot(accountID: profile.id, provider: kind, accountEmail: profile.accountIdentifier,
                                 windows: [QuotaWindow(id: "day", title: "Day", usedPercent: percent)],
                                 fetchedAt: start.addingTimeInterval(seconds))
        }
    }

    private enum Owner: CaseIterable { case matching, switched, unmarked }
    private enum Repair: CaseIterable { case retry, stop, restart, bothFiles }

    // AX-17 / CTO-22. The recovery observation replaces 55 within its
    // interval. It can prove only itself, never the preceding interval.
    private func check(_ repair: Repair, owner: Owner, restoreCache: Bool) async throws {
        let scenario = "\(repair), \(owner), restore cache \(restoreCache)"
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let profiles = ProfileStore(baseDirectory: root)
        let disk = UsageHistoryStore(baseDirectory: root)
        let cacheURL = root.appendingPathComponent("snapshot_cache.json")
        let historyURL = root.appendingPathComponent("history_48h.json")
        let work = AccountProfile(provider: .codex, label: "Work", accountIdentifier: "work@example.test")
        try profiles.saveProfiles([work])
        addTeardownBlock { try FileManager.default.removeItem(at: root) }
        // Keep every capture in the past and within the freshness window,
        // even when the test starts at a twenty-minute boundary.
        let start = Date(timeIntervalSince1970: floor((Date().timeIntervalSince1970 - 10) / 1200) * 1200)
        func open(_ readings: [(Double, TimeInterval)] = []) -> UsageMonitorEngine {
            UsageMonitorEngine(profileStore: profiles, historyStore: disk, probes: [.codex: Probe(start, readings)],
                               deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
        }
        let original = open([(11, -5), (55, 1)])
        await original.refreshAll()
        await original.refreshAll()
        original.stop()
        var initial = try XCTUnwrap(disk.readHistory()[work.id])
        XCTAssertEqual(initial.map(\.primaryUsedPercent), [11, 55], scenario)
        let cacheBytes = try Data(contentsOf: cacheURL)
        var active = work
        if owner == .switched {
            active.accountIdentifier = "personal@example.test"
            try profiles.saveProfiles([active])
        } else if owner == .unmarked {
            initial[1].seriesSource = nil
            initial[1].seriesIdentity = nil
            XCTAssertTrue(disk.saveHistory([work.id: initial]))
        }
        let historyBytes = try Data(contentsOf: historyURL)
        try Data("[".utf8).write(to: cacheURL)
        if repair == .bothFiles { try Data("[".utf8).write(to: historyURL) }
        let recovering = open([(91, 3)])
        await recovering.refreshAll()
        XCTAssertEqual(recovering.history[work.id]?.map(\.primaryUsedPercent), [91], scenario)
        if repair == .bothFiles {
            // Merge current observations with a repaired older series.
            try historyBytes.write(to: historyURL)
        } else {
            // Merge withheld data into the disk map before repairing the cache.
            let saved = try XCTUnwrap(disk.readHistory()[work.id])
            XCTAssertEqual(saved.map(\.primaryUsedPercent), [11, 91], scenario)
            XCTAssertEqual(saved.first?.seriesIdentity, initial.last?.seriesIdentity, scenario)
            XCTAssertEqual(saved.first?.seriesSource, initial.last?.seriesSource, scenario)
            XCTAssertEqual(saved.last?.recoveryOwner?.identifier, active.accountIdentifier, scenario)
        }
        if repair == .restart { recovering.stop() }
        if restoreCache { try cacheBytes.write(to: cacheURL) }
        else { try FileManager.default.removeItem(at: cacheURL) }
        if repair == .retry || repair == .bothFiles { recovering.retryCleanup() }
        if repair != .restart { recovering.stop() }

        let expected: [Double] = owner == .matching ? [11, 91] : [91]
        for _ in 0..<2 {
            let reopened = open()
            XCTAssertEqual(reopened.history[work.id]?.map(\.primaryUsedPercent), expected, scenario)
            if owner == .matching {
                XCTAssertEqual(try disk.readHistory()[work.id]?.map(\.primaryUsedPercent), expected, scenario)
            }
            reopened.stop()
        }
        let next = open([(92, 5)])
        await next.refreshAll()
        next.stop()
        let refreshed: [Double] = owner == .matching ? [11, 92] : [92]
        for _ in 0..<2 {
            let reopened = open()
            XCTAssertEqual(reopened.history[work.id]?.map(\.primaryUsedPercent), refreshed, scenario)
            XCTAssertEqual(try disk.readHistory()[work.id]?.map(\.primaryUsedPercent), refreshed, scenario)
            reopened.stop()
        }
    }

    func testSameIntervalRepairPreservesOnlyTheOriginalSeriesEvidence() async throws {
        for repair in Repair.allCases {
            for owner in Owner.allCases {
                for restore in [false, true] {
                    try await check(repair, owner: owner, restoreCache: restore)
                }
            }
        }
    }
}

extension SeriesRecoveryTests {
    @MainActor
    private struct Export {
        let root: URL
        let profile: AccountProfile
        // Captures on either side of this boundary remain fresh for the full test.
        let boundary = (Int(Date().timeIntervalSince1970) - 10) / 1200 * 1200
        var cache: URL { root.appendingPathComponent("snapshot_cache.json") }
        var history: URL { root.appendingPathComponent("history_48h.json") }
        var disk: UsageHistoryStore { UsageHistoryStore(baseDirectory: root) }

        func open() -> UsageMonitorEngine {
            UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root), historyStore: disk,
                               probes: [.claude: ClaudeProbe()],
                               deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
        }

        func poll(_ engine: UsageMonitorEngine, _ percent: Int?, at offset: Int) async throws {
            var data = Data("invalid".utf8)
            if let percent {
                let payload: [String: Any] = ["captured_at": boundary + offset, "rate_limits": [
                    "five_hour": ["used_percentage": percent, "resets_at": boundary + 9000]
                ]]
                data = try JSONSerialization.data(withJSONObject: payload)
            }
            try data.write(to: root.appendingPathComponent(ClaudeProbe.usageFileName))
            await engine.refreshAll()
        }

        func verify(_ engine: UsageMonitorEngine, expected: [Double], _ scenario: String,
                    file: StaticString = #filePath, line: UInt = #line) throws {
            let id = profile.id
            XCTAssertEqual(engine.history[id]?.map(\.primaryUsedPercent), expected, scenario, file: file, line: line)
            XCTAssertEqual(try disk.readHistory()[id]?.map(\.primaryUsedPercent), expected, scenario, file: file, line: line)
            for item in [engine.dashboardReadings[id], try disk.readCachedSnapshots()[id]] {
                if let visible = item?.currentWindow()?.usedPercent {
                    XCTAssertEqual(visible, expected.last, scenario, file: file, line: line)
                }
            }
            if let headline = engine.menuBarSummary.label {
                XCTAssertEqual(headline, "\(Int(100 - expected.last!))%", scenario, file: file, line: line)
            }
        }

        func checkRestarts(_ expected: [Double], then refreshed: [Double], _ scenario: String) async throws {
            for _ in 0..<2 {
                let reopened = open()
                try verify(reopened, expected: expected, scenario)
                reopened.stop()
            }
            let later = open()
            try await poll(later, 95, at: 8)
            later.stop()
            for _ in 0..<2 {
                let reopened = open()
                try verify(reopened, expected: refreshed, scenario)
                XCTAssertEqual(reopened.menuBarSummary.label, "5%", scenario)
                reopened.stop()
            }
        }
    }

    private func exportFixture() throws -> Export {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let profile = AccountProfile(provider: .claude, label: "Work", accountIdentifier: "work@example.test",
                                     authSource: .customDirectory(path: root.path), isPinnedToMenuBar: true)
        try ProfileStore(baseDirectory: root).saveProfiles([profile])
        addTeardownBlock { try FileManager.default.removeItem(at: root) }
        return Export(root: root, profile: profile)
    }

    // PRD-27. The trend can rule out a conflicting capture even when the
    // corresponding cache entry is missing or no longer usable.
    func testUnavailableSnapshotCannotAdmitConflictingOrOlderClaudeExport() async throws {
        for mode in [MenuBarStyle.iconAndLowest, .iconAndPinned] {
            for missing in [false, true] {
                for offset in [4, 5] {
                    let scenario = "\(mode), missing \(missing), capture \(offset)"
                    let fixture = try exportFixture()
                    let initial = fixture.open()
                    initial.settings.menuBarStyle = mode
                    try await fixture.poll(initial, 91, at: 5)
                    XCTAssertEqual(initial.menuBarSummary.label, "9%", scenario)
                    if !missing { try await fixture.poll(initial, nil, at: 6) }
                    initial.stop()
                    if missing { try FileManager.default.removeItem(at: fixture.cache) }
                    let current = fixture.open()
                    XCTAssertNil(current.menuBarSummary.label, scenario)
                    try await fixture.poll(current, 11, at: offset)
                    try fixture.verify(current, expected: [91], scenario)
                    current.stop()
                    try await fixture.checkRestarts([91], then: [95], scenario)
                }
            }
        }
    }

    private enum CacheRepair: CaseIterable { case missing, empty, original }
    private enum RepairOrder: CaseIterable { case cacheOnly, historyFirst, cacheFirst }

    // PRD-28. Replay 73 from the preceding interval or one second before
    // 80 in the same interval, including while both stores need repair.
    func testCacheRepairRetainsLaterCapturesWithinAndAcrossIntervals() async throws {
        for repair in CacheRepair.allCases {
            for order in RepairOrder.allCases {
                for offset in [-5, 4] {
                    let scenario = "\(repair), \(order), capture \(offset)"
                    let fixture = try exportFixture()
                    let initial = fixture.open()
                    try await fixture.poll(initial, 73, at: -5)
                    try await fixture.poll(initial, 80, at: 5)
                    try fixture.verify(initial, expected: [73, 80], scenario)
                    initial.stop()
                    let cache = try Data(contentsOf: fixture.cache)
                    let history = try Data(contentsOf: fixture.history)
                    let damaged = Data("[".utf8)
                    try damaged.write(to: fixture.cache)
                    if order != .cacheOnly { try damaged.write(to: fixture.history) }
                    let current = fixture.open()
                    try await fixture.poll(current, 73, at: offset)
                    if order == .historyFirst {
                        try history.write(to: fixture.history)
                        current.retryCleanup()
                    }
                    if order != .cacheFirst {
                        XCTAssertEqual(try fixture.disk.readHistory()[fixture.profile.id]?.map(\.primaryUsedPercent),
                                       [73, 80], scenario)
                    }
                    switch repair {
                    case .missing: try FileManager.default.removeItem(at: fixture.cache)
                    case .empty: XCTAssertTrue(fixture.disk.saveCachedSnapshots([:]))
                    case .original: try cache.write(to: fixture.cache)
                    }
                    current.retryCleanup()
                    if order == .cacheFirst {
                        try history.write(to: fixture.history)
                        current.retryCleanup()
                    }
                    try fixture.verify(current, expected: [73, 80], scenario)
                    current.stop()
                    try await fixture.checkRestarts([73, 80], then: [73, 95], scenario)
                }
            }
        }
    }

    func testDifferentOwnerIsNotBlockedByNewerWorkHistoryDuringCacheRepair() async throws {
        let fixture = try exportFixture()
        let initial = fixture.open()
        try await fixture.poll(initial, 73, at: -5)
        try await fixture.poll(initial, 80, at: 5)
        initial.stop()
        var personal = fixture.profile
        personal.accountIdentifier = "personal@example.test"
        try ProfileStore(baseDirectory: fixture.root).saveProfiles([personal])
        try Data("[".utf8).write(to: fixture.cache)
        let current = fixture.open()
        XCTAssertNil(current.history[personal.id])
        try await fixture.poll(current, 11, at: 4)
        try FileManager.default.removeItem(at: fixture.cache)
        current.retryCleanup()
        XCTAssertEqual(current.menuBarSummary.label, "89%")
        try fixture.verify(current, expected: [11], "changed owner")
        current.stop()
        try await fixture.checkRestarts([11], then: [95], "changed owner")
    }
}

extension SeriesRecoveryTests {
    // REL-31. The older recovery point and the new one must not erase
    // the independently verified interval between two cache outages.
    func testRepeatedCacheOutagesPreserveMiddleOrdinaryInterval() async throws {
        for stopBeforeRepair in [true, false] {
            for repair in CacheRepair.allCases {
                let scenario = "\(repair), first stop before repair \(stopBeforeRepair)"
                let fixture = try exportFixture()
                let id = fixture.profile.id
                let damaged = Data("[".utf8)
                try damaged.write(to: fixture.cache)
                let first = fixture.open()
                try await fixture.poll(first, 12, at: -5)
                if stopBeforeRepair { first.stop() }
                try FileManager.default.removeItem(at: fixture.cache)
                if !stopBeforeRepair { first.stop() }

                // Advance the fixture by one interval without making the
                // initial poll stale when the clock is near a bucket boundary.
                let disk = fixture.disk
                var earliest = try XCTUnwrap(disk.readHistory()[id]?.first)
                XCTAssertEqual(earliest.primaryUsedPercent, 12)
                XCTAssertNotNil(earliest.recoveryOwner)
                earliest.timestamp.addTimeInterval(-1200)
                XCTAssertTrue(disk.saveHistory([id: [earliest]]))
                if var cached = try disk.readCachedSnapshots()[id] {
                    cached.fetchedAt = earliest.timestamp
                    XCTAssertTrue(disk.saveCachedSnapshots([id: cached]))
                }
                let middle = fixture.open()
                try await fixture.poll(middle, 53, at: -1)
                try fixture.verify(middle, expected: [12, 53], scenario)
                middle.stop()
                let cache = try Data(contentsOf: fixture.cache)
                try damaged.write(to: fixture.cache)
                let last = fixture.open()
                try await fixture.poll(last, 92, at: 5)
                XCTAssertEqual(try disk.readHistory()[id]?.map(\.primaryUsedPercent), [12, 53, 92], scenario)
                switch repair {
                case .missing: try FileManager.default.removeItem(at: fixture.cache)
                case .empty: XCTAssertTrue(disk.saveCachedSnapshots([:]))
                case .original: try cache.write(to: fixture.cache)
                }
                last.retryCleanup()
                try fixture.verify(last, expected: [12, 53, 92], scenario)
                last.stop()
                try await fixture.checkRestarts([12, 53, 92], then: [12, 53, 95], scenario)
            }
        }
    }

    private struct Cockpit: ProviderProbe {
        let kind = ProviderKind.antigravity
        let email: String
        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            var item = UsageSnapshot(accountID: profile.id, provider: kind, accountEmail: email,
                                     windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 91)])
            item.accountSelector = "Org"
            return item
        }
    }

    // CX26 / REL-30. The 0579243 writer could still store only "Org" in
    // the profile and series even after caching the selected account's email.
    func testSelectorOnlyUpgradeNeverTransfersWorkHistoryToPersonal() async throws {
        enum Cache: CaseIterable { case missing, selectorOnly, workEmail }
        for cache in Cache.allCases {
            for sameOwner in [true, false] {
                let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                let profiles = ProfileStore(baseDirectory: root)
                let disk = UsageHistoryStore(baseDirectory: root)
                let row = AccountProfile(provider: .antigravity, label: "Work", accountIdentifier: "Org",
                                         authSource: .multiAccountFile(path: "/fixture/credentials", accountKey: "Org"))
                try profiles.saveProfiles([row])
                addTeardownBlock { try FileManager.default.removeItem(at: root) }
                let old = Date().addingTimeInterval(-3600)
                var sample = UsageSample(timestamp: old, primaryUsedPercent: 11, paceZone: .healthy)
                sample.seriesSource = row.authSource.readingFingerprint
                sample.seriesIdentity = row.readingIdentity
                XCTAssertTrue(disk.saveHistory([row.id: [sample]]))
                let work = "work@example.test"
                let fresh = sameOwner ? work : "personal@example.test"
                if cache != .missing {
                    var item = UsageSnapshot(accountID: row.id, provider: row.provider,
                                             accountEmail: cache == .workEmail ? work : "Org",
                                             windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 11)],
                                             fetchedAt: old)
                    item.sourceFingerprint = row.authSource.readingFingerprint
                    item.accountSelector = "Org"
                    XCTAssertTrue(disk.saveCachedSnapshots([row.id: item]))
                }
                func open() -> UsageMonitorEngine {
                    UsageMonitorEngine(profileStore: profiles, historyStore: disk,
                                       probes: [.antigravity: Cockpit(email: fresh)],
                                       deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
                }
                let current = open()
                await current.refreshAll()
                current.stop()
                let rejected = cache == .workEmail && !sameOwner
                let expected: [Double] = cache == .workEmail ? (sameOwner ? [11, 91] : [11]) : [91]
                let scenario = "\(cache), same owner \(sameOwner)"
                for _ in 0..<2 {
                    let next = open()
                    XCTAssertEqual(next.history[row.id]?.map(\.primaryUsedPercent), expected, scenario)
                    XCTAssertEqual(try disk.readHistory()[row.id]?.map(\.primaryUsedPercent), expected, scenario)
                    XCTAssertEqual(next.menuBarSummary.label, rejected ? nil : "9%", scenario)
                    XCTAssertEqual(try profiles.readProfiles().first?.accountIdentifier, rejected ? work : fresh, scenario)
                    next.stop()
                }
            }
        }
    }
}

extension SeriesRecoveryTests {
    // A status export may be read after the fast limit has reset. A valid
    // weekly window must remain available after a restart or a failed check.
    func testWeeklyReadingSurvivesReopeningAnExportFirstReadAfterTheFastReset() async throws {
        let fixture = try exportFixture()
        let now = Int(Date().timeIntervalSince1970)
        let data: [String: Any] = [
            "captured_at": now - 120,
            "rate_limits": [
                "five_hour": ["used_percentage": 80, "resets_at": now - 60],
                "seven_day": ["used_percentage": 32, "resets_at": now + 3600]
            ]
        ]
        let file = fixture.root.appendingPathComponent(ClaudeProbe.usageFileName)
        let export = try JSONSerialization.data(withJSONObject: data)
        try export.write(to: file)
        let initial = fixture.open()
        await initial.refreshAll()
        XCTAssertEqual(initial.menuBarSummary.label, "68%")
        initial.stop()
        for _ in 0..<2 {
            let restored = fixture.open()
            XCTAssertEqual(restored.menuBarSummary.label, "68%")
            await restored.refreshAll()
            XCTAssertEqual(restored.menuBarSummary.label, "68%")
            try Data("invalid".utf8).write(to: file)
            await restored.refreshAll()
            XCTAssertNil(restored.menuBarSummary.label)
            try export.write(to: file)
            await restored.refreshAll()
            XCTAssertEqual(restored.menuBarSummary.label, "68%")
            try fixture.verify(restored, expected: [32], "weekly balance after reset")
            restored.stop()
        }
    }
}

extension SeriesRecoveryTests {
    func testInterruptedMuseCacheIsRetryableAndDoesNotImplyAnInactivePlan() throws {
        let sources: [AuthSource] = [.webSession(keychainAccount: "websession-muse-\(UUID())"),
                                     .cliProfile(executablePath: nil, environment: [:])]
        for source in sources {
            let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            addTeardownBlock { try FileManager.default.removeItem(at: root) }
            let row = AccountProfile(provider: .muse, label: "Power", authSource: source)
            let profiles = ProfileStore(baseDirectory: root)
            try profiles.saveProfiles([row])
            let store = UsageHistoryStore(baseDirectory: root)
            let now = Date()
            var old = UsageSnapshot(accountID: row.id, provider: .muse, planName: "Power",
                                    windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 55)],
                                    fetchedAt: now.addingTimeInterval(-60))
            old.sourceFingerprint = source.readingFingerprint
            var latest = UsageSample(timestamp: now, primaryUsedPercent: 91, paceZone: .critical)
            latest.seriesSource = old.sourceFingerprint
            if latest.seriesSource != nil { latest.seriesIdentity = row.readingIdentity }
            XCTAssertTrue(store.saveCachedSnapshots([row.id: old]))
            XCTAssertTrue(store.saveHistory([row.id: [latest]]))
            for _ in 0..<2 {
                let engine = UsageMonitorEngine(profileStore: profiles, historyStore: store, probes: [:],
                                               deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
                let item = try XCTUnwrap(engine.dashboardReadings[row.id])
                XCTAssertNil(item.currentWindow())
                XCTAssertEqual(engine.history[row.id]?.last?.primaryUsedPercent, 91)
                if case .error(let reason) = item.state {
                    XCTAssertTrue(reason.contains("Refresh"))
                } else {
                    XCTFail("Missing a retryable warning for an interrupted active plan")
                }
                engine.stop()
            }
        }
    }

    func testMissingClaudeExportPointsToHelperAndFolder() async throws {
        let fixture = try exportFixture()
        let item = await ClaudeProbe().fetchUsage(for: fixture.profile)
        let reason = try XCTUnwrap(item.state.statusMessage)
        XCTAssertTrue(reason.contains("helper") && reason.contains("folder"))
        XCTAssertFalse(reason.contains(fixture.root.path))
        XCTAssertLessThan(reason.count, 60)
    }
}
