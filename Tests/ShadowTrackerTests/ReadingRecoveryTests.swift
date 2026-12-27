import Foundation
import XCTest
@testable import ShadowTrackerCore

@MainActor
final class ReadingRecoveryTests: XCTestCase {
    private actor Probe: ProviderProbe {
        let kind = ProviderKind.codex
        private(set) var calls = [UUID]()
        private let offline: Bool
        private var hold: Bool
        private var resume: CheckedContinuation<Void, Never>?

        init(held: Bool = false, offline: Bool = false) {
            hold = held
            self.offline = offline
        }

        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            calls.append(profile.id)
            if hold { await withCheckedContinuation { resume = $0 } }
            if offline {
                return UsageSnapshot(accountID: profile.id, provider: profile.provider, state: .error(message: "Offline"))
            }
            return UsageSnapshot(accountID: profile.id, provider: profile.provider,
                                 accountEmail: profile.accountIdentifier,
                                 windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 42)])
        }

        func release() {
            hold = false
            resume?.resume()
            resume = nil
        }
    }

    private let a = AccountProfile(provider: .codex, label: "Work", accountIdentifier: "work@example.test")
    private let b = AccountProfile(provider: .codex, label: "Paused", accountIdentifier: "b@example.test",
                                   authSource: .customDirectory(path: "/fixture/b"), isEnabled: false, sortOrder: 1)
    private let c = AccountProfile(provider: .codex, label: "Third", accountIdentifier: "c@example.test",
                                   authSource: .customDirectory(path: "/fixture/c"), isEnabled: false, sortOrder: 2)

    private func seed(_ profiles: [AccountProfile]) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("recovery-\(UUID())")
        try ProfileStore(baseDirectory: folder).saveProfiles(profiles)
        addTeardownBlock { try FileManager.default.removeItem(at: folder) }
        let store = UsageHistoryStore(baseDirectory: folder)
        let old = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970) - 3600)
        var snapshots = [UUID: UsageSnapshot]()
        var history = [UUID: [UsageSample]]()
        for (profile, value) in zip(profiles, [11.0, 73.0, 88.0]) {
            snapshots[profile.id] = UsageSnapshot(accountID: profile.id, provider: profile.provider,
                                                  accountEmail: profile.accountIdentifier,
                                                  windows: [QuotaWindow(id: "day", title: "Day", usedPercent: value)],
                                                  fetchedAt: old)
            history[profile.id] = [UsageSample(timestamp: old, primaryUsedPercent: value, paceZone: .healthy)]
        }
        XCTAssertTrue(store.saveCachedSnapshots(snapshots))
        XCTAssertTrue(store.saveHistory(history))
        return folder
    }

    private func open(_ folder: URL, probe: Probe = Probe()) -> UsageMonitorEngine {
        UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                           historyStore: UsageHistoryStore(baseDirectory: folder),
                           probes: [.codex: probe], deleteToken: { _ in XCTFail("Unexpected token removal"); return false })
    }

    private func checkPaused(_ snapshots: [UUID: UsageSnapshot], _ history: [UUID: [UsageSample]],
                             _ step: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(snapshots[b.id]?.accountEmail, b.accountIdentifier, step, file: file, line: line)
        XCTAssertEqual(snapshots[b.id]?.primaryWindow?.usedPercent, 73, step, file: file, line: line)
        XCTAssertEqual(history[b.id]?.map(\.primaryUsedPercent), [73], step, file: file, line: line)
    }

    // QA-R2-01. A directory at the file path deterministically rejects reads even
    // under privileged test runners. No real permissions or user files change.
    private func retryAfterInterruptedRemoval(_ file: String) async throws {
        let folder = try seed([a, b, c])
        let store = UsageHistoryStore(baseDirectory: folder)
        try ProfileStore(baseDirectory: folder).saveProfiles([a, b], retiring: c)
        let url = folder.appendingPathComponent(file)
        let original = folder.appendingPathComponent("readable-copy")
        let manager = FileManager.default
        try manager.moveItem(at: url, to: original)
        try manager.createDirectory(at: url, withIntermediateDirectories: false)
        let probe = Probe()
        let engine = open(folder, probe: probe)
        XCTAssertTrue(engine.hasPendingCleanup)
        XCTAssertNotNil(engine.persistenceError)
        try manager.removeItem(at: url)
        try manager.moveItem(at: original, to: url)
        engine.retryCleanup()
        XCTAssertFalse(engine.hasPendingCleanup)
        checkPaused(try store.readCachedSnapshots(), try store.readHistory(), "disk after retry")
        checkPaused(engine.snapshots, engine.history, "memory after retry")
        XCTAssertNil(try store.readCachedSnapshots()[c.id])
        XCTAssertNil(try store.readHistory()[c.id])

        await engine.refreshAll(force: true)
        let calls = await probe.calls
        XCTAssertEqual(calls, [a.id])
        checkPaused(engine.snapshots, engine.history, "memory after polling A")
        checkPaused(try store.readCachedSnapshots(), try store.readHistory(), "disk after polling A")
        engine.stop()
        for pass in 1...2 {
            let reopened = open(folder)
            XCTAssertFalse(reopened.hasPendingCleanup)
            XCTAssertEqual(reopened.profiles.map(\.id), [a.id, b.id])
            checkPaused(reopened.snapshots, reopened.history, "reopen \(pass)")
            XCTAssertEqual(reopened.snapshots[a.id]?.primaryWindow?.usedPercent, 42)
            XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [11, 42])
            XCTAssertNil(reopened.history[c.id])
            XCTAssertNil(reopened.snapshots[c.id])
            reopened.stop()
        }
    }

    func testRestoredHistoryRetainsPausedAccountThroughCleanupPollAndTwoReopens() async throws {
        try await retryAfterInterruptedRemoval("history_48h.json")
    }

    func testRestoredCacheRetainsPausedAccountThroughCleanupPollAndTwoReopens() async throws {
        try await retryAfterInterruptedRemoval("snapshot_cache.json")
    }

    // CB16 and REL-12. Exercise the ordinary refresh path with no cleanup journal.
    private func checkMalformedHistory(damageThirdSeries: Bool) async throws {
        let folder = try seed(damageThirdSeries ? [a, b, c] : [a, b])
        let file = folder.appendingPathComponent("history_48h.json")
        let original = try Data(contentsOf: file)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: original) as? [String: Any])
        if damageThirdSeries {
            json[c.id.uuidString] = "invalid series"
        } else {
            var samples = try XCTUnwrap(json[b.id.uuidString] as? [Any])
            samples.append(["timestamp": "invalid date"])
            json[b.id.uuidString] = samples
        }
        let damaged = try JSONSerialization.data(withJSONObject: json, options: .sortedKeys)
        try damaged.write(to: file)
        let probe = Probe()
        let engine = open(folder, probe: probe)
        XCTAssertNotNil(engine.persistenceError)
        XCTAssertFalse(engine.hasPendingCleanup)
        await engine.refreshAll()
        let calls = await probe.calls
        XCTAssertEqual(calls, [a.id])
        XCTAssertEqual(try Data(contentsOf: file), damaged)
        XCTAssertEqual(engine.history[a.id]?.map(\.primaryUsedPercent), [42])
        XCTAssertEqual(try UsageHistoryStore(baseDirectory: folder).readCachedSnapshots()[a.id]?.primaryWindow?.usedPercent, 42)
        let stillDamaged = open(folder)
        XCTAssertNotNil(stillDamaged.persistenceError)
        stillDamaged.stop()
        XCTAssertEqual(try Data(contentsOf: file), damaged)

        try original.write(to: file, options: .atomic)
        engine.stop()
        let reopened = open(folder)
        checkPaused(reopened.snapshots, reopened.history, "after restoring damaged history")
        XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [11, 42])
        if damageThirdSeries { XCTAssertEqual(reopened.history[c.id]?.map(\.primaryUsedPercent), [88]) }
    }

    func testMalformedSamplePreservesOriginalBytesAndRecoversPausedSeries() async throws {
        try await checkMalformedHistory(damageThirdSeries: false)
    }

    func testMalformedThirdSeriesDoesNotOverwriteValidHistoryDuringPoll() async throws {
        try await checkMalformedHistory(damageThirdSeries: true)
    }

    private func mismatchedRestore() throws -> URL {
        let folder = try seed([a, b])
        let store = UsageHistoryStore(baseDirectory: folder)
        var cache = try store.readCachedSnapshots()
        cache[a.id] = UsageSnapshot(accountID: a.id, provider: a.provider, accountEmail: "personal@example.test",
                                    windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 91)])
        XCTAssertTrue(store.saveCachedSnapshots(cache))
        return folder
    }

    func testFailedFirstCheckCannotReattachMismatchedHistoryOnNextLaunch() async throws {
        let folder = try mismatchedRestore()
        let engine = open(folder, probe: Probe(offline: true))
        XCTAssertNil(engine.history[a.id])
        await engine.refreshAll()
        engine.stop()
        let reopened = open(folder)
        XCTAssertNil(reopened.menuBarProfile)
        XCTAssertNil(reopened.snapshots[a.id]?.primaryWindow)
        XCTAssertNil(reopened.history[a.id], "A failed check must not restore the other identity’s history")
        checkPaused(reopened.snapshots, reopened.history, "after failed account recovery")
    }

    func testRestoringUnreadableHistoryAfterFailedFirstCheckDoesNotReattachAnotherIdentity() async throws {
        let folder = try mismatchedRestore()
        let file = folder.appendingPathComponent("history_48h.json")
        let original = try Data(contentsOf: file)
        let damaged = Data("[".utf8)
        try damaged.write(to: file)
        let engine = open(folder, probe: Probe(offline: true))
        await engine.refreshAll()
        engine.stop()
        XCTAssertEqual(try Data(contentsOf: file), damaged)
        try original.write(to: file, options: .atomic)
        let reopened = open(folder)
        XCTAssertNil(reopened.history[a.id])
        XCTAssertNil(reopened.snapshots[a.id]?.primaryWindow)
        XCTAssertNil(reopened.menuBarProfile)
        checkPaused(reopened.snapshots, reopened.history, "after delayed restoration")
    }

    // CB17. A current quota from another identity must never appear under Work,
    // including the interval between presentation and the first successful poll.
    func testSameUUIDRestoredWithMismatchedEmailNeverShowsWrongHeadlineOrHistory() async throws {
        let folder = try mismatchedRestore()
        let probe = Probe(held: true)
        let engine = open(folder, probe: probe)
        func assertHidden() {
            XCTAssertEqual(engine.displayedProfiles.map(\.id), [a.id])
            XCTAssertNil(engine.snapshots[a.id])
            XCTAssertNil(engine.history[a.id])
            XCTAssertNil(engine.menuBarProfile)
            XCTAssertNil(engine.menuBarSummary.label)
            checkPaused(engine.snapshots, engine.history, "unrelated account")
        }
        assertHidden()
        let first = Task { await engine.refreshAll() }
        let deadline = ContinuousClock.now + .seconds(2)
        while await probe.calls.isEmpty, ContinuousClock.now < deadline { await Task.yield() }
        XCTAssertTrue(engine.isRefreshing)
        assertHidden()
        await probe.release()
        await first.value
        let calls = await probe.calls
        XCTAssertEqual(calls, [a.id])
        engine.stop()
        for current in [engine, open(folder), open(folder)] {
            XCTAssertEqual(current.menuBarProfile?.id, a.id)
            XCTAssertEqual(current.menuBarSummary.label, "58%")
            XCTAssertEqual(current.snapshots[a.id]?.accountEmail, a.accountIdentifier)
            XCTAssertEqual(current.history[a.id]?.map(\.primaryUsedPercent), [42])
            checkPaused(current.snapshots, current.history, "after the first authorized reading")
        }
    }
}
