import Foundation
import XCTest
@testable import ShadowTrackerCore

@MainActor
final class EngineCleanupTests: XCTestCase {
    private let old = AccountProfile(provider: .codex, label: "Private label",
                                     accountIdentifier: "test@example.invalid",
                                     authSource: .manualToken(keychainAccount: "fixture-old"))
    private let other = AccountProfile(provider: .codex, label: "Other", authSource: .autoDetect)

    private func fixture() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("cleanup-\(UUID())")
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        try ProfileStore(baseDirectory: folder).saveProfiles([old, other])
        return folder
    }

    // Never invoke Keychain, discovery, a provider, or the user's profile directory.
    private func reopen(_ folder: URL, delete: @escaping (String) -> Bool = { _ in
        XCTFail("Unexpected credential removal")
        return false
    }) -> UsageMonitorEngine {
        UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                           historyStore: UsageHistoryStore(baseDirectory: folder),
                           probes: [:], deleteToken: delete)
    }

    func testFailedCredentialDeletionIsDurableRetryableAndIdempotent() throws {
        let folder = try fixture()
        let store = ProfileStore(baseDirectory: folder)
        let engine = reopen(folder) { key in
            XCTAssertEqual(store.loadProfiles().map(\.id), [self.other.id])
            XCTAssertEqual(key, "fixture-old")
            return false
        }
        XCTAssertTrue(engine.deleteProfile(id: old.id))
        XCTAssertTrue(engine.hasPendingCleanup)
        let journal = try String(contentsOf: folder.appendingPathComponent("pending_cleanup.json"), encoding: .utf8)
        XCTAssertTrue(journal.contains("fixture-old"))
        XCTAssertFalse(journal.contains(old.label))
        XCTAssertFalse(journal.contains("@"))

        var attempts = 0
        let reopened = reopen(folder) { key in
            XCTAssertEqual(key, "fixture-old")
            attempts += 1
            return attempts == 2
        }
        XCTAssertTrue(reopened.hasPendingCleanup)
        XCTAssertEqual(attempts, 1)
        reopened.retryCleanup()
        XCTAssertFalse(reopened.hasPendingCleanup)
        XCTAssertNil(reopened.persistenceError)
        reopened.retryCleanup()
        XCTAssertEqual(attempts, 2)
        XCTAssertFalse(reopen(folder).hasPendingCleanup)
    }

    func testReplacedKeyRetriedAfterRestartWithoutRemovingNewKey() throws {
        let folder = try fixture()
        let engine = reopen(folder) { _ in false }
        var replacement = old
        replacement.authSource = .webSession(keychainAccount: "fixture-new")
        XCTAssertTrue(engine.updateProfile(replacement))
        XCTAssertTrue(engine.hasPendingCleanup)
        var removed = [String]()
        let reopened = reopen(folder) { removed.append($0); return true }
        XCTAssertEqual(removed, ["fixture-old"])
        XCTAssertEqual(reopened.profiles.first(where: { $0.id == self.old.id })?.authSource, replacement.authSource)
        XCTAssertFalse(reopened.hasPendingCleanup)
    }

    func testMissingOrUnreadableAccountsBlockCleanupAndRestoredReferenceIsProtected() throws {
        let folder = try fixture()
        let store = ProfileStore(baseDirectory: folder)
        let accounts = folder.appendingPathComponent("accounts.json")
        let original = try Data(contentsOf: accounts)
        // Simulate termination immediately after the profile commit.
        try store.saveProfiles([other], retiring: old)
        try FileManager.default.removeItem(at: accounts)
        XCTAssertTrue(reopen(folder).hasPendingCleanup)
        XCTAssertThrowsError(try store.saveProfiles([]))
        try Data("[".utf8).write(to: accounts)
        XCTAssertTrue(reopen(folder).hasPendingCleanup)
        try original.write(to: accounts)
        let restored = reopen(folder)
        XCTAssertFalse(restored.hasPendingCleanup)
        XCTAssertTrue(restored.profiles.contains(where: { $0.id == self.old.id }))
    }

    func testInterruptionPrunesOnlyDeletedAccountAndUnreadableFilesRetryIndependently() throws {
        for file in ["snapshot_cache.json", "history_48h.json"] {
            let folder = try fixture()
            let history = UsageHistoryStore(baseDirectory: folder)
            var snapshots = [UUID: UsageSnapshot]()
            var samples = [UUID: [UsageSample]]()
            for profile in [old, other] {
                snapshots[profile.id] = UsageSnapshot(accountID: profile.id, provider: .codex)
                samples[profile.id] = [UsageSample(timestamp: Date(), primaryUsedPercent: 50, paceZone: .healthy)]
            }
            XCTAssertTrue(history.saveCachedSnapshots(snapshots))
            XCTAssertTrue(history.saveHistory(samples))
            let url = folder.appendingPathComponent(file)
            let original = try Data(contentsOf: url)
            try Data("broken".utf8).write(to: url)
            try ProfileStore(baseDirectory: folder).saveProfiles([other], retiring: old)
            let engine = reopen(folder) { _ in true }
            XCTAssertTrue(engine.hasPendingCleanup)
            XCTAssertEqual(try Data(contentsOf: url), Data("broken".utf8))
            try original.write(to: url)
            XCTAssertFalse(reopen(folder).hasPendingCleanup)
            XCTAssertEqual(Set(history.loadCachedSnapshots().keys), [other.id])
            XCTAssertEqual(Set(history.loadHistory().keys), [other.id])
        }
    }

    func testUnreadableJournalPreventsDurableRemoval() throws {
        let folder = try fixture()
        let engine = reopen(folder)
        try Data("{".utf8).write(to: folder.appendingPathComponent("pending_cleanup.json"))
        XCTAssertFalse(engine.deleteProfile(id: old.id))
        XCTAssertTrue(engine.profiles.contains(where: { $0.id == self.old.id }))
        XCTAssertEqual(ProfileStore(baseDirectory: folder).loadProfiles().count, 2)
    }

    func testExternalKeychainIsNeverDeletedAndCrossProviderReferencesFailClosed() throws {
        let folder = try fixture()
        let store = ProfileStore(baseDirectory: folder)
        let external = AccountProfile(provider: .antigravity, label: "External",
                                      authSource: .keychain(service: "external", account: "fixture-old"))
        try store.saveProfiles([external])
        XCTAssertTrue(reopen(folder).deleteProfile(id: external.id))
        XCTAssertFalse(reopen(folder).hasPendingCleanup)

        let wrong = AccountProfile(provider: .muse, label: "Wrong",
                                   authSource: .webSession(keychainAccount: "fixture-old"))
        XCTAssertThrowsError(try store.saveProfiles([old, wrong]))
        try JSONEncoder().encode([old, wrong]).write(to: folder.appendingPathComponent("accounts.json"))
        let blocked = reopen(folder)
        XCTAssertNotNil(blocked.persistenceError)
        XCTAssertTrue(blocked.profiles.isEmpty)
    }

    func testStaleEditorCannotDropANewSharedCredentialReference() throws {
        let folder = try fixture()
        let engine = reopen(folder)
        let twin = AccountProfile(provider: .codex, label: "New", authSource: old.authSource)
        let store = ProfileStore(baseDirectory: folder)
        try store.saveProfiles([old, other, twin])
        XCTAssertFalse(engine.deleteProfile(id: old.id))
        XCTAssertEqual(store.loadProfiles().count, 3)
    }

    private actor HeldProbe: ProviderProbe {
        let kind = ProviderKind.codex
        var ready = false
        var cancelled = false
        private var release: CheckedContinuation<Void, Never>?

        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            ready = true
            await withCheckedContinuation { release = $0 }
            cancelled = Task.isCancelled
            return UsageSnapshot(accountID: profile.id, provider: profile.provider,
                                 windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 80)])
        }

        func finish() { release?.resume() }
    }

    func testPauseAndStopRejectLateReadingsAcrossRestart() async throws {
        for pause in [true, false] {
            let folder = try fixture()
            let store = ProfileStore(baseDirectory: folder)
            try store.saveProfiles([other])
            let probe = HeldProbe()
            let engine = UsageMonitorEngine(profileStore: store, historyStore: UsageHistoryStore(baseDirectory: folder),
                                            probes: [.codex: probe], deleteToken: { _ in XCTFail(); return false })
            engine.start()
            for _ in 0..<200 where !(await probe.ready) { try await Task.sleep(for: .milliseconds(5)) }
            let ready = await probe.ready
            XCTAssertTrue(ready)
            if pause {
                var paused = other
                paused.isEnabled = false
                XCTAssertTrue(engine.updateProfile(paused))
            } else { engine.stop() }
            await probe.finish()
            for _ in 0..<200 where !(await probe.cancelled) { try await Task.sleep(for: .milliseconds(5)) }
            let cancelled = await probe.cancelled
            XCTAssertTrue(cancelled)
            XCTAssertFalse(engine.isRefreshing)
            let reopened = reopen(folder)
            XCTAssertTrue(reopened.history.isEmpty)
            XCTAssertTrue(reopened.snapshots.isEmpty)
            XCTAssertEqual(reopened.profiles.first?.isEnabled, !pause)
        }
    }
}
