import Foundation
import XCTest
@testable import ShadowTrackerCore

final class ReviewBoundaryTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func directory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    func testTiedConflictingReadingsDoNotDependOnFileOrder() throws {
        let base = try directory()
        let cache = UsageHistoryStore(baseDirectory: base)
        let id = UUID()
        let a = UsageSnapshot(accountID: id, provider: .codex, windows: [
            QuotaWindow(id: "A", title: "Session", usedPercent: 30)
        ], fetchedAt: now)
        var b = a
        b.windows[0].usedPercent = 90
        var later = a
        later.fetchedAt.addTimeInterval(60)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        for values in [[a,b], [b,a], [a,b,a], [a,a], [a,b,later], [later,b,a]] {
            try encoder.encode(values).write(to: base.appendingPathComponent("snapshot_cache.json"))
            let expected = values.contains(later) ? later : values.contains(b) ? nil : a
            XCTAssertEqual(try cache.readCachedSnapshots()[id], expected)
            XCTAssertEqual(try cache.readCachedSnapshots()[id], expected)
        }
    }

    func testInvalidIntervalsFallBackToVisibleDefaultWithoutChangingOtherChoices() throws {
        let store = ProfileStore(baseDirectory: try directory())
        for seconds: Double in [-1, 0, 1, 30, 60, 120, 300, 900, 1e40] {
            try store.saveSettings(AppSettings(refreshIntervalSeconds: seconds, percentageMode: .used))
            let restored = try store.readSettings()
            XCTAssertEqual(restored.refreshIntervalSeconds, [30,60,120,300,900].contains(seconds) ? seconds : 60)
            XCTAssertEqual(restored.percentageMode, .used)
        }
    }

    func testExpiredWindowPlusModeNoteCannotVerify() throws {
        let data = Data(#"{"fiveHour":{"usedPercent":49,"resetsAt":100},"contributorMode":false}"#.utf8)
        var snapshot = try XCTUnwrap(MuseProbe.parseMuseUsageJSON(data: data, accountID: UUID(), now: now))
        XCTAssertFalse(snapshot.hasCurrentUsage(now: now))
        snapshot.credits = CreditsInfo(remainingUSD: 0)
        XCTAssertTrue(snapshot.hasCurrentUsage(now: now))
        snapshot.fetchedAt = now.addingTimeInterval(600)
        XCTAssertTrue(snapshot.isStale(now: now))
        XCTAssertFalse(snapshot.hasCurrentUsage(now: now))
        XCTAssertTrue(snapshot.localUsageMessage.contains("no active Muse Code subscription"))
    }

    func testSeverityAndMissingSamplingBucket() {
        func presentation(_ used: Double) -> QuotaPresentation {
            let window = QuotaWindow(id: "A", title: "Session", usedPercent: used,
                                     windowDurationSeconds: 100, resetsAt: now.addingTimeInterval(40))
            return QuotaPresentation(window: window, mode: .used, now: now)
        }
        XCTAssertEqual(presentation(72).status, "Above pace")
        XCTAssertEqual(presentation(72.1).status, "Well above pace")
        XCTAssertEqual(presentation(72).label, presentation(72.1).label)
        let readings = [19,40,61].map {
            UsageSample(timestamp: now.addingTimeInterval(Double($0 * 60)), primaryUsedPercent: 0, paceZone: .healthy)
        }
        XCTAssertEqual(readings.contiguousReadings.map(\.count), [1,2])
    }

    func testDuplicateLabelsRemainDistinctInFiltersAndPrivateMode() {
        let profiles = [ProviderKind.codex, .claude, .codex].map { AccountProfile(provider: $0, label: "Work") }
        func titles(_ hidden: Bool, _ provider: ProviderKind? = nil) -> [String] {
            DashboardAccount.rows(profiles: profiles, snapshots: [:], privateMode: hidden, filter: provider,
                                  search: "", grouping: .customOrder, now: now).map(\.title)
        }
        XCTAssertEqual(titles(false), ["Codex 1 · Work", "Claude · Work", "Codex 2 · Work"])
        XCTAssertEqual(titles(false, .claude), ["Claude · Work"])
        XCTAssertEqual(titles(true), ["Codex 1", "Claude 1", "Codex 2"])
    }

    func testUnboundAndReassignedCredentialsAreRejectedBeforeLookup() async {
        for provider in [ProviderKind.codex, .grok] {
            var profile = AccountProfile(provider: provider, label: "Work")
            let id = UUID().uuidString
            profile.authSource = .manualToken(keychainAccount: "account-\(id)")
            XCTAssertNil(ProbeCredentials.manualToken(for: profile))
            profile.authSource = .webSession(keychainAccount: "websession-muse-\(id)")
            let rejected = await ProbeCredentials.webSession(for: profile)
            XCTAssertNil(rejected)
            profile.authSource = .manualToken(keychainAccount: "account-\(provider.rawValue)-\(id)")
            XCTAssertTrue(profile.hasBoundCredential)
        }
    }

    func testPunctuationOnlySuffixAndMuseFolderAlias() throws {
        let root = try directory()
        let punctuated = root.appendingPathComponent(".codex-")
        let cockpit = root.appendingPathComponent(".antigravity_cockpit")
        for url in [punctuated, cockpit] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
        }
        try Data("{}".utf8).write(to: punctuated.appendingPathComponent("auth.json"))
        // Keep the system-source branch in the synthetic tree, without Keychain or executable search.
        try Data(#"{"example":{"accessToken":"fixture"}}"#.utf8).write(to: cockpit.appendingPathComponent("credentials.json"))
        try FileManager.default.createDirectory(at: root.appendingPathComponent(".muse"), withIntermediateDirectories: false)
        let profiles = try AccountDiscovery.scan(homeDirectory: root.path, includeSystemSources: true)
        let found = try XCTUnwrap(profiles.first { $0.provider == .codex })
        guard case .customDirectory(let path) = found.authSource else {
            return XCTFail("A punctuation-only suffix must never select the default profile")
        }
        XCTAssertEqual(URL(fileURLWithPath: path).resolvingSymlinksInPath(), punctuated.resolvingSymlinksInPath())
        XCTAssertFalse(found.label.contains("Default"))
        let original = AccountProfile(provider: .muse, label: "Original", authSource: .customDirectory(path: "/synthetic/work"))
        var draft = AccountSetupDraft(profiles: [original])
        draft.select(.muse, profiles: [original])
        draft.source = .cli
        draft.folder = "/synthetic/work/"
        XCTAssertNotNil(draft.validationError(among: [original], token: ""))
        XCTAssertEqual(AccountDiscovery.merge(discovered: [draft.profile()], into: [original]), [original])
    }
}
