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

extension SeriesRecoveryTests {
    // CX29. An expired window can coincidentally match the last chart point.
    // An unrelated, still-live window must not change at the same capture time.
    func testTiedExportRequiresTheSameValuesAcrossWindowsAfterAnInterruption() async throws {
        enum Gap: CaseIterable { case invalid, removed, cacheLost }
        for mode in [MenuBarStyle.iconAndPinned, .iconAndLowest] {
            for gap in Gap.allCases {
                for fastExpired in [true, false] {
                    let fixture = try exportFixture()
                    let file = fixture.root.appendingPathComponent(ClaudeProbe.usageFileName)
                    let now = Int(Date().timeIntervalSince1970)
                    func emit(_ weekly: Int, delta: Int = 0) throws {
                        let data: [String: Any] = [
                            "captured_at": now - 120 + delta,
                            "rate_limits": [
                                "five_hour": ["used_percentage": 38, "resets_at": now + (fastExpired ? -60 : 3600)],
                                "seven_day": ["used_percentage": weekly, "resets_at": now + 7200]
                            ]
                        ]
                        try JSONSerialization.data(withJSONObject: data).write(to: file, options: .atomic)
                    }
                    let initial = fixture.open()
                    initial.settings.menuBarStyle = mode
                    try emit(38)
                    await initial.refreshAll()
                    XCTAssertEqual(initial.menuBarSummary.label, "62%")
                    switch gap {
                    case .invalid:
                        try Data("invalid".utf8).write(to: file)
                        await initial.refreshAll()
                    case .removed:
                        try FileManager.default.removeItem(at: file)
                        await initial.refreshAll()
                    case .cacheLost: break
                    }
                    initial.stop()
                    if gap == .cacheLost { try FileManager.default.removeItem(at: fixture.cache) }
                    try emit(24)
                    let conflict = fixture.open()
                    await conflict.refreshAll()
                    XCTAssertNil(conflict.menuBarSummary.label)
                    conflict.stop()
                    for _ in 0..<2 {
                        let reopened = fixture.open()
                        XCTAssertNil(reopened.menuBarSummary.label)
                        XCTAssertEqual(reopened.history[fixture.profile.id]?.last?.primaryUsedPercent, 38)
                        reopened.stop()
                    }
                    let restored = fixture.open()
                    try emit(38)
                    await restored.refreshAll()
                    XCTAssertEqual(restored.menuBarSummary.label, "62%")
                    try emit(46, delta: 1)
                    await restored.refreshAll()
                    XCTAssertEqual(restored.menuBarSummary.label, "54%")
                    restored.stop()
                    let final = fixture.open()
                    XCTAssertEqual(final.menuBarSummary.label, "54%")
                    final.stop()
                }
            }
        }
    }
}

extension SeriesRecoveryTests {
    // REL-33. A newer active sample can reach disk while a previous inactive
    // response is still cached. The older plan status is no longer reliable.
    func testReactivatedMuseDoesNotReopenAnEarlierInactivePlan() throws {
        for source in [AuthSource.webSession(keychainAccount: "websession-muse-\(UUID())"),
                       .manualToken(keychainAccount: "account-muse-\(UUID())")] {
            for offset in [-59.75, 0, 1] {
                let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                addTeardownBlock { try FileManager.default.removeItem(at: root) }
                let row = AccountProfile(provider: .muse, label: "Work", authSource: source)
                let profiles = ProfileStore(baseDirectory: root)
                try profiles.saveProfiles([row])
                let disk = UsageHistoryStore(baseDirectory: root)
                let time = Date().addingTimeInterval(-10)
                let inactive = UsageSnapshot(accountID: row.id, provider: .muse, planName: "Starter",
                                             state: .localOnly(reason: "No active subscription"),
                                             fetchedAt: time.addingTimeInterval(offset))
                let active = UsageSample(timestamp: time, primaryUsedPercent: 91, paceZone: .critical)
                XCTAssertTrue(disk.saveCachedSnapshots([row.id: inactive]))
                XCTAssertTrue(disk.saveHistory([row.id: [active]]))
                for _ in 0..<2 {
                    let engine = UsageMonitorEngine(profileStore: profiles, historyStore: disk, probes: [:],
                                                    deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
                    let snapshot = try XCTUnwrap(engine.snapshots[row.id])
                    if offset > 0 {
                        XCTAssertEqual(snapshot.state, inactive.state)
                        XCTAssertEqual(snapshot.planName, "Starter")
                    } else if case .error(let message) = snapshot.state {
                        XCTAssertTrue(message.contains("Refresh"))
                        XCTAssertNil(snapshot.planName)
                    } else {
                        XCTFail("Superseded inactive plan displayed after interrupted reactivation")
                    }
                    XCTAssertEqual(engine.history[row.id]?.last?.primaryUsedPercent, 91)
                    engine.stop()
                }
            }
        }
    }
}

extension SeriesRecoveryTests {
    func testSampleSerializationPreservesEveryOptionalFieldAndLegacyShape() throws {
        let bytes = Data(repeating: 42, count: 32)
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
        for zone in [PaceZone.healthy, .warning, .critical] {
            for mask in 0..<128 {
                var point = UsageSample(timestamp: Date(timeIntervalSince1970: 1_790_000_000),
                                        primaryUsedPercent: 61.5, paceZone: zone)
                if mask & 1 != 0 { point.observationFraction = 0.125 }
                if mask & 2 != 0 { point.seriesSource = bytes }
                if mask & 4 != 0 { point.seriesIdentity = bytes }
                if mask & 8 != 0 {
                    point.recoveryOwner = .init(provider: .antigravity, identifier: "owner@example.test",
                                                selector: "Org", sourceFingerprint: bytes)
                }
                if mask & 16 != 0 { point.windowUsage = ["session": 61.5, "weekly": 49] }
                if mask & 32 != 0 { point.windowResets = ["session": 1234.125] }
                if mask & 64 != 0 { point.windowResetsAreRounded = true }
                let data = try encoder.encode(point)
                let restored = try decoder.decode(UsageSample.self, from: data)
                XCTAssertEqual(restored, point)
                if mask == 0 {
                    let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
                    XCTAssertEqual(Set(object.keys), ["timestamp", "primaryUsedPercent", "paceZone"])
                    XCTAssertEqual(object["paceZone"] as? String, zone.rawValue)
                }
            }
        }
    }
}

extension SeriesRecoveryTests {
    func testChangedResetCannotReviveOrExpireAWindowOnReplay() async throws {
        for expired in [true, false] {
            for lostCache in [true, false] {
                try await verifyWindowReplay(expired: expired, lostCache: lostCache, legacy: false)
            }
        }
    }

    func testUpgradePreservesBothLimitsAcrossAnInterruption() async throws {
        for expired in [true, false] {
            for lostCache in [true, false] {
                try await verifyWindowReplay(expired: expired, lostCache: lostCache, legacy: true)
            }
        }
    }

    private func verifyWindowReplay(expired: Bool, lostCache: Bool, legacy: Bool) async throws {
        let fixture = try exportFixture()
        let file = fixture.root.appendingPathComponent(ClaudeProbe.usageFileName)
        let now = Int(Date().timeIntervalSince1970)
        let fast = legacy ? 32 : 84
        let expected = expired || legacy ? "68%" : "16%"
        func emit(_ resetExpired: Bool, weekly: Int = 32, delta: Int = 0) throws {
            let data: [String: Any] = [
                "captured_at": now - 120 + delta,
                "rate_limits": [
                    "five_hour": ["used_percentage": fast, "resets_at": now + (resetExpired ? -60 : 3600)],
                    "seven_day": ["used_percentage": weekly, "resets_at": now + 7200]
                ]
            ]
            try JSONSerialization.data(withJSONObject: data).write(to: file, options: .atomic)
        }
        try emit(expired)
        let original = fixture.open()
        await original.refreshAll()
        XCTAssertEqual(original.menuBarSummary.label, expected)
        original.stop()
        if legacy {
            // Simulate a build that stored the peak and ownership alone.
            var series = try fixture.disk.readHistory()
            series[fixture.profile.id]?[0].windowUsage = nil
            series[fixture.profile.id]?[0].windowResets = nil
            XCTAssertTrue(fixture.disk.saveHistory(series))
            let upgrade = fixture.open()
            XCTAssertEqual(upgrade.menuBarSummary.label, expected)
            await upgrade.refreshAll()
            XCTAssertEqual(upgrade.menuBarSummary.label, expected)
            upgrade.stop()
        }
        if lostCache {
            try FileManager.default.removeItem(at: fixture.cache)
        } else {
            try Data("invalid".utf8).write(to: file)
            let unavailable = fixture.open()
            await unavailable.refreshAll()
            unavailable.stop()
        }
        try emit(legacy ? expired : !expired, weekly: legacy ? 24 : 32)
        let replay = fixture.open()
        await replay.refreshAll()
        XCTAssertNil(replay.menuBarSummary.label)
        replay.stop()
        for _ in 0..<2 {
            let reopened = fixture.open()
            XCTAssertNil(reopened.menuBarSummary.label)
            XCTAssertEqual(reopened.history[fixture.profile.id]?.map(\.primaryUsedPercent), [expired ? 32 : Double(fast)])
            reopened.stop()
        }
        let repaired = fixture.open()
        try emit(expired)
        await repaired.refreshAll()
        XCTAssertEqual(repaired.menuBarSummary.label, expected)
        try emit(true, weekly: 46, delta: 1)
        await repaired.refreshAll()
        XCTAssertEqual(repaired.menuBarSummary.label, "54%")
        repaired.stop()
    }
}

extension SeriesRecoveryTests {
    func testUnpairedLegacyPointWaitsForANewerCapture() async throws {
        let fixture = try exportFixture()
        let initial = fixture.open()
        try await fixture.poll(initial, 38, at: 3)
        initial.stop()
        var series = try fixture.disk.readHistory()
        series[fixture.profile.id]?[0].windowUsage = nil
        series[fixture.profile.id]?[0].windowResets = nil
        XCTAssertTrue(fixture.disk.saveHistory(series))
        try FileManager.default.removeItem(at: fixture.cache)
        for _ in 0..<2 {
            let next = fixture.open()
            try await fixture.poll(next, 38, at: 3)
            XCTAssertNil(next.menuBarSummary.label)
            XCTAssertEqual(next.history[fixture.profile.id]?.last?.primaryUsedPercent, 38)
            next.stop()
        }
        let recovered = fixture.open()
        try await fixture.poll(recovered, 47, at: 4)
        XCTAssertEqual(recovered.menuBarSummary.label, "53%")
        recovered.stop()
    }

    func testFractionalResetRemainsExactAcrossCacheAndHistory() async throws {
        let fixture = try exportFixture()
        let now = floor(Date().timeIntervalSince1970)
        func emit(_ fraction: Double) throws {
            let data: [String: Any] = ["captured_at": now - 2, "rate_limits": [
                "five_hour": ["used_percentage": 61, "resets_at": now + 600 + fraction]
            ]]
            try JSONSerialization.data(withJSONObject: data).write(
                to: fixture.root.appendingPathComponent(ClaudeProbe.usageFileName), options: .atomic)
        }
        try emit(0.125)
        let original = fixture.open()
        await original.refreshAll()
        original.stop()
        let same = fixture.open()
        XCTAssertEqual(same.menuBarSummary.label, "39%")
        XCTAssertEqual(same.snapshots[fixture.profile.id]?.currentWindow()?.resetsAt?.timeIntervalSince1970,
                       now + 600.125)
        same.stop()
        try FileManager.default.removeItem(at: fixture.cache)
        try emit(0.625)
        let replay = fixture.open()
        await replay.refreshAll()
        XCTAssertNil(replay.menuBarSummary.label)
        try emit(0.125)
        await replay.refreshAll()
        XCTAssertEqual(replay.menuBarSummary.label, "39%")
        replay.stop()
    }

    func testOlderMuseConflictCannotKeepAnUnconfirmedTier() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try FileManager.default.removeItem(at: root) }
        let row = AccountProfile(provider: .muse, label: "Home",
                                 authSource: .manualToken(keychainAccount: "account-muse-\(UUID())"))
        let profiles = ProfileStore(baseDirectory: root)
        try profiles.saveProfiles([row])
        let disk = UsageHistoryStore(baseDirectory: root)
        let disputed = UsageSnapshot(accountID: row.id, provider: .muse, planName: "Starter",
                                     state: .error(message: "Usage readings disagree. Refresh to check again."))
        XCTAssertTrue(disk.saveCachedSnapshots([row.id: disputed]))
        for _ in 0..<2 {
            let engine = UsageMonitorEngine(profileStore: profiles, historyStore: disk, probes: [:],
                                            deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
            XCTAssertEqual(engine.snapshots[row.id]?.state, disputed.state)
            XCTAssertNil(engine.snapshots[row.id]?.planName)
            engine.stop()
        }
        XCTAssertNil(try disk.readCachedSnapshots()[row.id]?.planName)
    }
}

extension SeriesRecoveryTests {
    func testContradictoryPeakCannotBeCertifiedByAResetUpgrade() async throws {
        for resetsStored in [false, true] {
            let fixture = try exportFixture()
            let id = fixture.profile.id
            let initial = fixture.open()
            try await fixture.poll(initial, 84, at: 3)
            initial.stop()
            var series = try fixture.disk.readHistory()
            series[id]?[0].primaryUsedPercent = 32
            if !resetsStored { series[id]?[0].windowResets = nil }
            XCTAssertTrue(fixture.disk.saveHistory(series))
            for _ in 0..<2 {
                let upgrade = fixture.open()
                XCTAssertNil(upgrade.menuBarSummary.label)
                try await fixture.poll(upgrade, 84, at: 3)
                XCTAssertNil(upgrade.menuBarSummary.label)
                XCTAssertEqual(upgrade.history[id]?.last?.primaryUsedPercent, 32)
                upgrade.stop()
            }
            let recovered = fixture.open()
            try await fixture.poll(recovered, 79, at: 4)
            XCTAssertEqual(recovered.menuBarSummary.label, "21%")
            recovered.stop()
        }
    }

    func testUpgradeCanRefineARoundedResetOnceWithoutChangingItsSecond() async throws {
        for loseCache in [false, true] {
            let fixture = try exportFixture()
            let id = fixture.profile.id
            let initial = fixture.open()
            try await fixture.poll(initial, 61, at: 3)
            initial.stop()
            var series = try fixture.disk.readHistory()
            series[id]?[0].windowResets = nil
            XCTAssertTrue(fixture.disk.saveHistory(series))
            let paired = fixture.open()
            XCTAssertEqual(paired.menuBarSummary.label, "39%")
            paired.stop()
            if loseCache { try FileManager.default.removeItem(at: fixture.cache) }
            func emit(_ offset: Double) throws {
                let data: [String: Any] = ["captured_at": fixture.boundary + 3, "rate_limits": [
                    "five_hour": ["used_percentage": 61, "resets_at": Double(fixture.boundary + 9000) + offset]
                ]]
                try JSONSerialization.data(withJSONObject: data).write(
                    to: fixture.root.appendingPathComponent(ClaudeProbe.usageFileName), options: .atomic)
            }
            try emit(0.625)
            let precise = fixture.open()
            await precise.refreshAll()
            XCTAssertEqual(precise.menuBarSummary.label, "39%")
            XCTAssertEqual(precise.snapshots[id]?.currentWindow()?.resetsAt?.timeIntervalSince1970,
                           Double(fixture.boundary + 9000) + 0.625)
            precise.stop()
            try FileManager.default.removeItem(at: fixture.cache)
            let changed = fixture.open()
            for offset in [0.25, 1.625] {
                try emit(offset)
                await changed.refreshAll()
                XCTAssertNil(changed.menuBarSummary.label)
            }
            try emit(0.625)
            await changed.refreshAll()
            XCTAssertEqual(changed.menuBarSummary.label, "39%")
            changed.stop()
        }
    }
}

extension SeriesRecoveryTests {
    // REL-35 / CTO-30. A validated pair can return across separate reloads.
    // Only the original files can establish the missing reset evidence.
    func testDelayedLegacyPairRestoresUnchangedClaudeExport() async throws {
        enum Gap: CaseIterable { case pollWithoutCache, pollWithoutHistory, retryHistory, cacheFirst }
        for gap in Gap.allCases {
            for peakOnly in [true, false] {
                for expired in [true, false] {
                    let fixture = try exportFixture()
                    let id = fixture.profile.id
                    let scenario = "\(gap), peak only \(peakOnly), expired \(expired)"
                    let now = Int(Date().timeIntervalSince1970)
                    let payload: [String: Any] = ["captured_at": now - 120, "rate_limits": [
                        "five_hour": ["used_percentage": 74, "resets_at": now + (expired ? -60 : 3600)],
                        "seven_day": ["used_percentage": 24, "resets_at": now + 7200]
                    ]]
                    try JSONSerialization.data(withJSONObject: payload).write(
                        to: fixture.root.appendingPathComponent(ClaudeProbe.usageFileName))
                    let original = fixture.open()
                    await original.refreshAll()
                    let label = expired ? "76%" : "26%"
                    XCTAssertEqual(original.menuBarSummary.label, label)
                    original.stop()
                    var series = try fixture.disk.readHistory()
                    if peakOnly { series[id]?[0].windowUsage = nil }
                    series[id]?[0].windowResets = nil
                    XCTAssertTrue(fixture.disk.saveHistory(series))

                    let file = gap == .pollWithoutCache ? fixture.cache : fixture.history
                    let saved = try Data(contentsOf: file)
                    let cache = try Data(contentsOf: fixture.cache)
                    try Data("[".utf8).write(to: file)
                    if gap == .cacheFirst { try Data("[".utf8).write(to: fixture.cache) }
                    let during = fixture.open()
                    if gap == .cacheFirst {
                        try cache.write(to: fixture.cache)
                        during.retryCleanup()
                    } else if gap != .retryHistory {
                        await during.refreshAll()
                    }
                    try saved.write(to: file)
                    during.retryCleanup()
                    await during.refreshAll()
                    XCTAssertEqual(during.menuBarSummary.label, label, scenario)
                    during.stop()
                    for _ in 0..<2 {
                        let next = fixture.open()
                        XCTAssertEqual(next.menuBarSummary.label, label, scenario)
                        try fixture.verify(next, expected: [expired ? 24 : 74], scenario)
                        next.stop()
                    }
                }
            }
        }
    }

    func testOfflineMuseTierIsClearedAfterNewerHistoryOnlySave() async throws {
        struct Offline: ProviderProbe {
            let kind = ProviderKind.muse
            func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
                UsageSnapshot(accountID: profile.id, provider: kind, state: .error(message: "Offline"))
            }
        }
        for source in [AuthSource.webSession(keychainAccount: "websession-muse-\(UUID())"),
                       .cliProfile(executablePath: nil, environment: [:])] {
            let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            addTeardownBlock { try FileManager.default.removeItem(at: root) }
            let row = AccountProfile(provider: .muse, label: "Work", authSource: source)
            let profiles = ProfileStore(baseDirectory: root)
            let disk = UsageHistoryStore(baseDirectory: root)
            func open() -> UsageMonitorEngine {
                UsageMonitorEngine(profileStore: profiles, historyStore: disk, probes: [.muse: Offline()],
                                   deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
            }
            let initial = open()
            let time = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970) - 5)
            let starter = UsageSnapshot(accountID: row.id, provider: .muse, planName: "Starter",
                                        windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 12)],
                                        fetchedAt: time.addingTimeInterval(-1500))
            XCTAssertTrue(initial.addProfile(row, verifiedSnapshot: starter))
            await initial.refreshAll()
            let offline = try XCTUnwrap(disk.readCachedSnapshots()[row.id])
            XCTAssertEqual(offline.sourceLabel, "Last known")
            XCTAssertEqual(offline.planName, "Starter")
            var power = starter
            power.planName = "Power"
            power.fetchedAt = time
            power.windows[0].usedPercent = 74
            XCTAssertTrue(initial.updateProfile(row, verifiedSnapshot: power))
            initial.stop()
            // Recreate interruption after Power history, before cache replacement.
            XCTAssertTrue(disk.saveCachedSnapshots([row.id: offline]))
            for _ in 0..<2 {
                let next = open()
                let item = try XCTUnwrap(next.dashboardReadings[row.id])
                XCTAssertNil(item.planName)
                XCTAssertNil(next.menuBarSummary.label)
                XCTAssertEqual(item.fetchedAt, starter.fetchedAt)
                XCTAssertEqual(item.windows.first?.usedPercent, 12)
                XCTAssertEqual(next.history[row.id]?.last?.primaryUsedPercent, 74)
                next.stop()
                XCTAssertNil(try disk.readCachedSnapshots()[row.id]?.planName)
            }
        }
    }
}

extension SeriesRecoveryTests {
    func testLegacyPeakSurvivesRestartBeforeHistoryRepair() async throws {
        let fixture = try exportFixture()
        let id = fixture.profile.id
        let now = Int(Date().timeIntervalSince1970)
        let payload: [String: Any] = ["captured_at": now - 120, "rate_limits": [
            "five_hour": ["used_percentage": 74, "resets_at": now - 60],
            "seven_day": ["used_percentage": 24, "resets_at": now + 7200]
        ]]
        try JSONSerialization.data(withJSONObject: payload).write(
            to: fixture.root.appendingPathComponent(ClaudeProbe.usageFileName))
        let original = fixture.open()
        await original.refreshAll()
        original.stop()

        // Model an older writer that checked while the session was still live.
        var cache = try fixture.disk.readCachedSnapshots()
        cache[id]?.firstCheckedAt = nil
        cache[id]?.checkedAt = Date(timeIntervalSince1970: Double(now - 90))
        XCTAssertTrue(fixture.disk.saveCachedSnapshots(cache))
        var series = try fixture.disk.readHistory()
        series[id]?[0].primaryUsedPercent = 74
        series[id]?[0].windowUsage = nil
        series[id]?[0].windowResets = nil
        XCTAssertTrue(fixture.disk.saveHistory(series))
        let backup = try Data(contentsOf: fixture.history)
        try Data("[".utf8).write(to: fixture.history)
        for _ in 0..<2 {
            let offline = fixture.open()
            await offline.refreshAll()
            offline.stop()
        }
        try backup.write(to: fixture.history)
        for _ in 0..<2 {
            let restored = fixture.open()
            XCTAssertEqual(restored.menuBarSummary.label, "76%")
            await restored.refreshAll()
            XCTAssertEqual(restored.menuBarSummary.label, "76%")
            XCTAssertEqual(restored.history[id]?.last?.primaryUsedPercent, 74)
            restored.stop()
        }
    }

    func testPeakOnlyUpgradeCannotUseALimitAlreadyExpiredAtFirstCheckToCertifyADifferentValue() async throws {
        let fixture = try exportFixture()
        let id = fixture.profile.id
        let now = Int(Date().timeIntervalSince1970)
        func emit(_ delta: Int) throws {
            let payload: [String: Any] = ["captured_at": now - 120 + delta, "rate_limits": [
                "five_hour": ["used_percentage": 32, "resets_at": now - 60],
                "seven_day": ["used_percentage": 9, "resets_at": now + 7200]
            ]]
            try JSONSerialization.data(withJSONObject: payload).write(
                to: fixture.root.appendingPathComponent(ClaudeProbe.usageFileName))
        }
        try emit(0)
        let original = fixture.open()
        await original.refreshAll()
        original.stop()
        var series = try fixture.disk.readHistory()
        series[id]?[0].primaryUsedPercent = 32
        series[id]?[0].windowUsage = nil
        series[id]?[0].windowResets = nil
        XCTAssertTrue(fixture.disk.saveHistory(series))
        for _ in 0..<2 {
            let upgrade = fixture.open()
            XCTAssertNil(upgrade.menuBarSummary.label)
            await upgrade.refreshAll()
            XCTAssertNil(upgrade.menuBarSummary.label)
            XCTAssertEqual(upgrade.history[id]?.last?.primaryUsedPercent, 32)
            upgrade.stop()
        }
        try emit(1)
        let recovered = fixture.open()
        await recovered.refreshAll()
        XCTAssertEqual(recovered.menuBarSummary.label, "91%")
        recovered.stop()
    }
}
