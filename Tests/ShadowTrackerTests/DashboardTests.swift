import Foundation
import XCTest
@testable import ShadowTrackerCore

private final class ReceiptCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0
    func increment() { lock.withLock { value += 1 } }
    var count: Int { lock.withLock { value } }
}

final class DashboardTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func folder() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: directory) }
        return directory
    }

    func testFillAndTickFollowBothUnitsAtBoundaries() throws {
        for used in [0.0, 0.2, 20, 67, 99.8, 100] {
            let window = QuotaWindow(id: "w", title: "Week", usedPercent: used,
                                     windowDurationSeconds: 100, resetsAt: now.addingTimeInterval(75))
            let left = QuotaPresentation(window: window, mode: .remaining, now: now)
            let spent = QuotaPresentation(window: window, mode: .used, now: now)
            XCTAssertEqual(left.percent, 100 - used)
            XCTAssertEqual(spent.percent, used)
            XCTAssertEqual(left.expected, 75)
            XCTAssertEqual(spent.expected, 25)
            XCTAssertEqual(left.zone, spent.zone)
            if used == 99.8 { XCTAssertEqual(left.label, "<1% left") }
            if used == 100 { XCTAssertEqual(left.status, "Limit reached") }
        }
        XCTAssertEqual(QuotaPresentation.number(.infinity), "—")
        XCTAssertEqual(PaceCalculator.formatResetCountdown(to: now.addingTimeInterval(5), now: now), "<1m")
    }

    func testExpiredWindowNeverWinsOrSuggestsFreshData() throws {
        let expired = QuotaWindow(id: "s", title: "Session", usedPercent: 100, resetsAt: now)
        let week = QuotaWindow(id: "w", title: "Week", usedPercent: 0)
        var snapshot = UsageSnapshot(accountID: UUID(), provider: .grok, windows: [expired, week], fetchedAt: now)
        XCTAssertEqual(snapshot.currentWindow(now: now), week)
        XCTAssertTrue(QuotaPresentation(window: expired, mode: .used, now: now).isExpired)
        XCTAssertNil(snapshot.currentWindow(now: now.addingTimeInterval(2101)))
        snapshot.fetchedAt = now.addingTimeInterval(600)
        XCTAssertNil(snapshot.currentWindow(now: now))
        snapshot.fetchedAt = now
        snapshot.state = .error(message: "Unavailable")
        XCTAssertNil(snapshot.currentWindow(now: now))
    }

    func testPrivacyHidesIdentityEvenFromSearchAndUrgencyIgnoresStaleAccounts() {
        let a = AccountProfile(provider: .codex, label: "Contract", accountIdentifier: "work@example.invalid")
        let b = AccountProfile(provider: .codex, label: "Personal")
        let c = AccountProfile(provider: .muse, label: "Paused", isEnabled: false)
        let readings = [a.id: UsageSnapshot(accountID: a.id, provider: .codex,
                                          windows: [QuotaWindow(id: "a", title: "A", usedPercent: 99)],
                                          fetchedAt: now.addingTimeInterval(-7200)),
                        b.id: UsageSnapshot(accountID: b.id, provider: .codex,
                                          windows: [QuotaWindow(id: "b", title: "B", usedPercent: 12)], fetchedAt: now)]
        func rows(_ hide: Bool, _ query: String = "", _ provider: ProviderKind? = nil) -> [DashboardAccount] {
            DashboardAccount.rows(profiles: [a,b,c], snapshots: readings, privateMode: hide, filter: provider,
                                  search: query, grouping: .byUrgency, now: now)
        }
        XCTAssertEqual(rows(false, "WORK@").map(\.id), [a.id])
        XCTAssertTrue(rows(true, "Contract").isEmpty)
        XCTAssertTrue(rows(true, "WORK@").isEmpty)
        XCTAssertTrue(rows(true, "", .muse).isEmpty)
        XCTAssertEqual(rows(true).map(\.title), ["Codex 2", "Codex 1"])
        XCTAssertTrue(rows(true).allSatisfy { $0.identifier == nil })
    }

    func testTrendPositionsUseElapsedTimeRatherThanIndex() {
        let positions = [47.0, 46, 0].map {
            UsageSample(timestamp: now.addingTimeInterval(-3600 * $0), primaryUsedPercent: 50,
                        paceZone: .healthy).positionInHistory(now: now)
        }
        XCTAssertEqual(positions[1] - positions[0], 1.0/48, accuracy: 0.0001)
        XCTAssertEqual(positions[2], 1)
    }

    func testDiscoveryIgnoresMetadataAndClaudeCredentialsAndKeepsSiblingOrganizations() throws {
        let home = try folder()
        for name in [".antigravity_cockpit", ".claude", ".claude-work"] {
            try FileManager.default.createDirectory(at: home.appendingPathComponent(name), withIntermediateDirectories: true)
        }
        let fixture = #"{"metadata":{"version":1},"work":{"accessToken":"fixture"},"version":3}"#
        try Data(fixture.utf8).write(to: home.appendingPathComponent(".antigravity_cockpit/credentials.json"))
        try Data("{}".utf8).write(to: home.appendingPathComponent(".claude/.credentials.json"))
        try Data("{}".utf8).write(to: home.appendingPathComponent(".claude-work/shadowtracker-usage.json"))
        let results = AccountDiscovery.discoverLocalAccounts(homeDirectory: home.path)
        XCTAssertEqual(results.map(\.label), ["Claude · Work", "Antigravity · work"])
        let first = AccountProfile(provider: .codex, label: "A", accountIdentifier: "same@example.invalid",
                                   authSource: .customDirectory(path: "~/.codex-a"))
        let second = AccountProfile(provider: .codex, label: "B", accountIdentifier: first.accountIdentifier,
                                    authSource: .customDirectory(path: "~/.codex-b"))
        let duplicate = AccountProfile(provider: .codex, label: "A2",
                                       authSource: .customDirectory(path: NSHomeDirectory() + "/.codex-a/"))
        XCTAssertEqual(AccountDiscovery.merge(discovered: [duplicate, second], into: [first]).map(\.id), [first.id, second.id])
    }

    @MainActor
    func testRedactsLegacyCacheBeforeDisplayAndPersistsExpiryForPausedProfiles() async throws {
        let dir = try folder()
        let store = ProfileStore(baseDirectory: dir)
        let history = UsageHistoryStore(baseDirectory: dir)
        let a = AccountProfile(provider: .muse, label: "Paused", isEnabled: false)
        try store.saveProfiles([a])
        let marker = "synthetic-stderr-marker"
        var old = UsageSnapshot(accountID: a.id, provider: .muse, state: .error(message: marker))
        old.sourceFingerprint = a.authSource.readingFingerprint
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        let cache = dir.appendingPathComponent("snapshot_cache.json")
        try enc.encode([old]).write(to: cache)
        var current = UsageSample(timestamp: Date(), primaryUsedPercent: 25, paceZone: .healthy)
        var stale = current
        current.seriesSource = a.authSource.readingFingerprint
        current.seriesIdentity = a.readingIdentity
        stale.timestamp = Date().addingTimeInterval(-50 * 3600)
        XCTAssertTrue(history.saveHistory([a.id: [stale, current]]))
        let engine = UsageMonitorEngine(profileStore: store, historyStore: history, probes: [:])
        XCTAssertFalse(try XCTUnwrap(engine.snapshots[a.id]?.state.statusMessage).contains(marker))
        XCTAssertFalse(try String(contentsOf: cache, encoding: .utf8).contains(marker))
        XCTAssertEqual(engine.history[a.id]?.count, 1)
        engine.expireHistory(now: Date().addingTimeInterval(49 * 3600))
        XCTAssertTrue(engine.history.isEmpty)
        XCTAssertTrue(history.loadHistory().isEmpty)
    }

    @MainActor
    func testTwelveAccountBatchWritesHistoryOnceAndPausedBatchNeverWrites() async throws {
        struct Probe: ProviderProbe {
            let kind: ProviderKind = .codex
            func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
                UsageSnapshot(accountID: profile.id, provider: kind,
                              windows: [QuotaWindow(id: "test", title: "Usage", usedPercent: 75)])
            }
        }
        let counter = ReceiptCounter()
        let dir = try folder()
        let store = ProfileStore(baseDirectory: dir)
        let history = UsageHistoryStore(baseDirectory: dir, didSaveHistory: { counter.increment() })
        let accounts = (0..<12).map { AccountProfile(provider: .codex, label: "A\($0)", sortOrder: $0) }
        try store.saveProfiles(accounts)
        let engine = UsageMonitorEngine(profileStore: store, historyStore: history, probes: [.codex: Probe()])
        await engine.refreshAll()
        XCTAssertEqual(counter.count, 1)
        XCTAssertEqual(history.loadHistory().count, 12)
        for var account in accounts {
            account.isEnabled = false
            XCTAssertTrue(engine.updateProfile(account))
        }
        await engine.refreshAll()
        XCTAssertEqual(counter.count, 1)
        XCTAssertTrue(engine.displayedProfiles.isEmpty)
    }

    @MainActor
    func testV13SettingsSurviveNewDisplayPreferenceAndExtremeInterval() async throws {
        let dir = try folder()
        let store = ProfileStore(baseDirectory: dir)
        let json = #"{"refreshIntervalSeconds":1e40,"percentageMode":"used","menuBarStyle":"iconOnly","groupingMode":"byUrgency","showDemoDataWhenEmpty":false,"forceDemoMode":false,"showSparklines":false,"notifyOnRedZone":false}"#
        try Data(json.utf8).write(to: dir.appendingPathComponent("settings.json"))
        try store.saveProfiles([AccountProfile(provider: .codex, label: "Example")])
        let engine = UsageMonitorEngine(profileStore: store, historyStore: UsageHistoryStore(baseDirectory: dir), probes: [:])
        engine.start()
        await Task.yield()
        XCTAssertFalse(engine.settings.privateDashboard)
        XCTAssertEqual(engine.settings.percentageMode, .used)
        engine.settings.privateDashboard = true
        XCTAssertTrue(store.loadSettings().privateDashboard)
        engine.stop()
    }
}

extension DashboardTests {
    func testTrendBreaksAtMissingIntervalsAndKeepsTheMaximumAcrossWindows() {
        let samples = [0.0, 1200, 6500, 7700].map {
            UsageSample(timestamp: now.addingTimeInterval($0), primaryUsedPercent: 80, paceZone: .healthy)
        }
        XCTAssertEqual(samples.contiguousReadings.map(\.count), [2,2])
        var snapshot = UsageSnapshot(accountID: UUID(), provider: .codex, windows: [
            QuotaWindow(id: "session", title: "Session", usedPercent: 90, resetsAt: now.addingTimeInterval(30)),
            QuotaWindow(id: "week", title: "Week", usedPercent: 40)
        ], fetchedAt: now)
        XCTAssertEqual(snapshot.currentWindow(now: now)?.usedPercent, 90)
        snapshot.fetchedAt = now.addingTimeInterval(60)
        XCTAssertEqual(snapshot.currentWindow(now: snapshot.fetchedAt)?.usedPercent, 40)
    }

    func testEmptyAndUnavailableScansAreDistinct() throws {
        let directory = try folder()
        XCTAssertTrue(try AccountDiscovery.scan(homeDirectory: directory.path, includeSystemSources: false).isEmpty)
        let missing = directory.appendingPathComponent("missing")
        XCTAssertThrowsError(try AccountDiscovery.scan(homeDirectory: missing.path, includeSystemSources: false))
    }
}
