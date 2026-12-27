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
