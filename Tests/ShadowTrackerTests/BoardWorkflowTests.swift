import Foundation
import XCTest
@testable import ShadowTrackerCore

private actor BoardProbe: ProviderProbe {
    let kind = ProviderKind.codex
    let failures: Set<UUID>
    let observed: Date
    private(set) var calls: [UUID] = []

    init(failures: Set<UUID> = [], observed: Date = Date()) {
        self.failures = failures
        self.observed = observed
    }

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        calls.append(profile.id)
        if failures.contains(profile.id) {
            return UsageSnapshot(accountID: profile.id, provider: kind, state: .error(message: "Offline"))
        }
        return UsageSnapshot(accountID: profile.id, provider: kind,
                             windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 42)],
                             fetchedAt: observed, sourceLabel: "Fixture")
    }
}

@MainActor
final class BoardWorkflowTests: XCTestCase {
    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("board-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: folder) }
        return folder
    }

    private func open(_ folder: URL, probe: BoardProbe) -> UsageMonitorEngine {
        UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                           historyStore: UsageHistoryStore(baseDirectory: folder), probes: [.codex: probe],
                           deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
    }

    private func waitForIdle(_ engine: UsageMonitorEngine) async throws {
        let deadline = ContinuousClock.now + .seconds(2)
        while engine.isRefreshing && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(2))
        }
        XCTAssertFalse(engine.isRefreshing)
    }

    func testFailedBatchKeepsReadingAgesAndCheckTimeAcrossRestart() async throws {
        try await checkRestart(mixed: false)
    }

    func testMixedBatchKeepsReadingAgesAndCheckTimeAcrossRestart() async throws {
        try await checkRestart(mixed: true)
    }

    private func checkRestart(mixed: Bool) async throws {
        let folder = try directory()
        let first = AccountProfile(provider: .codex, label: "First")
        let second = AccountProfile(provider: .codex, label: "Second", sortOrder: 1)
        try ProfileStore(baseDirectory: folder).saveProfiles([first, second])
        // Whole seconds survive the cache's ISO-8601 date encoding exactly.
        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let old = now.addingTimeInterval(-3600)
        let observed = now.addingTimeInterval(-120)
        let cache = UsageHistoryStore(baseDirectory: folder)
        var seeded = [first, second].map {
            UsageSnapshot(accountID: $0.id, provider: .codex,
                          windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 15)], fetchedAt: old)
        }
        for i in seeded.indices { seeded[i].sourceFingerprint = AuthSource.autoDetect.readingFingerprint }
        XCTAssertTrue(cache.saveCachedSnapshots(Dictionary(uniqueKeysWithValues: seeded.map { ($0.accountID, $0) })))
        var sample = UsageSample(timestamp: old, primaryUsedPercent: 15, paceZone: .healthy)
        sample.seriesSource = AuthSource.autoDetect.readingFingerprint
        sample.seriesIdentity = first.readingIdentity
        XCTAssertTrue(cache.saveHistory([first.id: [sample], second.id: [sample]]))

        let probe = BoardProbe(failures: mixed ? [first.id] : [first.id, second.id], observed: observed)
        let engine = open(folder, probe: probe)
        let started = Date()
        await engine.refreshAll()
        let checked = try XCTUnwrap(engine.lastRefreshAt)
        XCTAssertGreaterThanOrEqual(checked, started)
        engine.stop()
        let reopened = open(folder, probe: probe)
        for current in [engine, reopened] {
            XCTAssertNil(current.persistenceError)
            let attempt = try XCTUnwrap(current.lastRefreshAt)
            XCTAssertEqual(attempt.timeIntervalSince(checked), 0, accuracy: 1, "Checked must survive restart")
            for profile in [first, second] {
                let success = mixed && profile.id == second.id
                let reading = try XCTUnwrap(current.snapshots[profile.id])
                let originalCheck = try XCTUnwrap(engine.snapshots[profile.id]?.checkedAt)
                XCTAssertGreaterThanOrEqual(originalCheck, started)
                let accountCheck = try XCTUnwrap(reading.checkedAt)
                XCTAssertEqual(accountCheck.timeIntervalSince(originalCheck), 0, accuracy: 1)
                XCTAssertEqual(reading.fetchedAt, success ? observed : old)
                XCTAssertEqual(reading.state, success ? .ok : .error(message: "Offline"))
                XCTAssertEqual(reading.sourceLabel, success ? "Fixture" : "Last known")
                XCTAssertEqual(reading.primaryWindow?.usedPercent, success ? 42 : 15)
                XCTAssertEqual(current.history[profile.id]?.map(\.timestamp), success ? [old, observed] : [old])
            }
            XCTAssertEqual(current.menuBarProfile?.id, mixed ? second.id : nil)
        }
        // Both observations are older than the threshold. Neither attempt is.
        reopened.refreshIfStale(maxAge: 20)
        XCTAssertFalse(reopened.isRefreshing, "A recent attempt must suppress immediate retries on reopen")
        try await waitForIdle(reopened)
        let calls = await probe.calls
        XCTAssertEqual(calls.count, 2)
        XCTAssertEqual(Set(calls), [first.id, second.id])
    }

    func testPausedAtRestartResumesWithOneAutomaticRefresh() async throws {
        let folder = try directory()
        var profile = AccountProfile(provider: .codex, label: "Paused")
        try ProfileStore(baseDirectory: folder).saveProfiles([profile])
        let probe = BoardProbe()
        let engine = open(folder, probe: probe)
        profile.isEnabled = false
        XCTAssertTrue(engine.updateProfile(profile))
        engine.stop()

        let reopened = open(folder, probe: probe)
        reopened.start()
        defer { reopened.stop() }
        await reopened.refreshAll(force: true)
        XCTAssertTrue(reopened.displayedProfiles.isEmpty)
        let pausedCalls = await probe.calls
        XCTAssertTrue(pausedCalls.isEmpty)
        var resumed = try XCTUnwrap(reopened.profiles.first)
        XCTAssertFalse(resumed.isEnabled)
        resumed.isEnabled = true
        XCTAssertTrue(reopened.updateProfile(resumed))
        try await waitForIdle(reopened)
        let calls = await probe.calls
        XCTAssertEqual(calls, [profile.id])
        XCTAssertEqual(reopened.menuBarProfile?.id, profile.id)
        let restored = open(folder, probe: probe)
        XCTAssertEqual(restored.displayedProfiles.map(\.id), [profile.id])
        XCTAssertEqual(restored.menuBarSummary.label, "58%")
    }

    func testPinnedHeadlineFollowsAccountThroughReorderAndRestart() throws {
        let folder = try directory()
        let probe = BoardProbe()
        let engine = open(folder, probe: probe)
        let pinned = AccountProfile(provider: .codex, label: "Personal")
        let other = AccountProfile(provider: .codex, label: "Work")
        for (profile, used) in [(pinned, 22.0), (other, 64.0)] {
            let reading = UsageSnapshot(accountID: profile.id, provider: .codex,
                                        windows: [QuotaWindow(id: "day", title: "Day", usedPercent: used)])
            XCTAssertTrue(engine.addProfile(profile, verifiedSnapshot: reading))
        }
        XCTAssertEqual(engine.menuBarProfile?.id, other.id)
        engine.togglePin(for: pinned.id)
        engine.moveProfiles(from: IndexSet(integer: 0), to: 2)
        engine.stop()
        for current in [engine, open(folder, probe: probe)] {
            XCTAssertEqual(current.profiles.map(\.id), [other.id, pinned.id])
            XCTAssertEqual(current.profiles.map(\.sortOrder), [0, 1])
            XCTAssertEqual(current.profiles.filter(\.isPinnedToMenuBar).map(\.id), [pinned.id])
            XCTAssertEqual(current.settings.menuBarStyle, .iconAndPinned)
            XCTAssertEqual(current.menuBarProfile?.id, pinned.id)
            XCTAssertEqual(current.menuBarSummary.label, "78%")
        }
    }

    func testAbsoluteRescanOfTildeProfilePollsEachDistinctFolderOnce() async throws {
        let folder = try directory()
        let home = folder.appendingPathComponent("fixture-home", isDirectory: true)
        for name in [".codex-a", ".codex-b"] {
            let dir = home.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try Data("{}".utf8).write(to: dir.appendingPathComponent("auth.json"))
        }
        // Express the synthetic folder relative to ~ without creating or scanning anything in the user's home.
        let up = URL(fileURLWithPath: NSHomeDirectory()).pathComponents.dropFirst().map { _ in ".." }
        let alias = (["~"] + up).joined(separator: "/") + home.appendingPathComponent(".codex-a").path
        let existing = AccountProfile(provider: .codex, label: "Saved A", authSource: .customDirectory(path: alias))
        try ProfileStore(baseDirectory: folder).saveProfiles([existing])
        let probe = BoardProbe()
        let engine = open(folder, probe: probe)
        let scan = AccountDiscovery.discoverLocalAccounts(homeDirectory: home.path)
        XCTAssertEqual(scan.count, 2)
        XCTAssertEqual(engine.importProfiles(scan), 1)
        try await waitForIdle(engine)
        let sibling = try XCTUnwrap(scan.first {
            guard case .customDirectory(let path) = $0.authSource else { return false }
            return URL(fileURLWithPath: path).lastPathComponent == ".codex-b"
        })
        let repeated = AccountDiscovery.discoverLocalAccounts(homeDirectory: home.path)
        XCTAssertEqual(engine.importProfiles(repeated), 0)
        try await waitForIdle(engine)
        let importCalls = await probe.calls
        XCTAssertEqual(importCalls, [sibling.id])
        engine.stop()
        let afterRestart = BoardProbe()
        let reopened = open(folder, probe: afterRestart)
        XCTAssertEqual(reopened.profiles.map(\.id), [existing.id, sibling.id])
        await reopened.refreshAll()
        let calls = await afterRestart.calls
        XCTAssertEqual(calls.count, 2)
        XCTAssertEqual(Set(calls), [existing.id, sibling.id])
    }

    func testAntigravityResetCrossingSixHoursNeverInventsPaceOrChangesWarning() throws {
        let reset = Date(timeIntervalSince1970: 1_800_000_000)
        let iso = ISO8601DateFormatter().string(from: reset)
        let json = """
        {"models":{"gemini-test":{"quotaInfo":{"remainingFraction":0.25,"resetTime":"\(iso)"}}}}
        """
        let id = UUID()
        for remaining in [21_601, 21_600, 21_599] {
            let now = reset.addingTimeInterval(-Double(remaining))
            let reading = try XCTUnwrap(AntigravityProbe.parseFetchAvailableModelsResponse(
                data: Data(json.utf8), accountID: id, now: now))
            let window = try XCTUnwrap(reading.currentWindow(now: now))
            XCTAssertEqual(window.resetsAt, reset)
            XCTAssertNil(window.windowDurationSeconds)
            let pace = PaceCalculator.assess(window: window, now: now)
            XCTAssertNil(pace.expectedUsedPercent)
            XCTAssertNil(pace.deltaPercent)
            for mode in DisplayPercentageMode.allCases {
                let display = QuotaPresentation(window: window, mode: mode, now: now)
                XCTAssertNil(display.expected)
                XCTAssertEqual(display.label, mode == .remaining ? "25% left" : "75% used")
                XCTAssertEqual(display.zone, .warning)
                XCTAssertEqual(display.status, "Running low")
            }
        }
    }
}
