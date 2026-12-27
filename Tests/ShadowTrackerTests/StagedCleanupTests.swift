import Foundation
import XCTest
@testable import ShadowTrackerCore

@MainActor
final class StagedCleanupTests: XCTestCase {
    private struct Probe: ProviderProbe {
        let kind = ProviderKind.codex
        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            UsageSnapshot(accountID: profile.id, provider: kind,
                          windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 21)])
        }
    }

    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("staging-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: folder) }
        return folder
    }

    private func open(_ folder: URL, delete: @escaping (String) -> Bool = { _ in
        XCTFail("Unexpected credential removal")
        return false
    }) -> UsageMonitorEngine {
        UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                           historyStore: UsageHistoryStore(baseDirectory: folder),
                           probes: [.codex: Probe()], deleteToken: delete)
    }

    private func credential(_ profile: AccountProfile) -> ProbeCredentials {
        .manualToken(id: profile.id, provider: profile.provider, token: "private-fixture-token")
    }

    func testCancelledFirstSaveWithDeniedRollbackRemainsVisibleAndRetriesAfterRestart() async throws {
        let folder = try directory()
        let engine = open(folder)
        let profile = AccountProfile(provider: .codex, label: "Private label")
        let journal = folder.appendingPathComponent("pending_cleanup.json")
        var written = [String]()
        var attempts = [String]()
        let connection = AccountConnection(engine: engine, storage: .init(write: { secret, key in
            let beforeWrite = (try? String(contentsOf: journal, encoding: .utf8)) ?? ""
            XCTAssertTrue(beforeWrite.contains(key))
            XCTAssertFalse(beforeWrite.contains(secret))
            XCTAssertFalse(beforeWrite.contains(profile.label))
            written.append(key)
            withUnsafeCurrentTask { $0?.cancel() }
            return true
        }, remove: { key in attempts.append(key); return false }))

        let save = Task { try await connection.save(profile, replacing: nil, credential: credential(profile)) }
        do {
            _ = try await save.value
            XCTFail("A cancelled save must not commit")
        } catch is CancellationError {}
        XCTAssertEqual(written.count, 1)
        XCTAssertEqual(attempts, written)
        XCTAssertTrue(engine.profiles.isEmpty)
        XCTAssertTrue(engine.hasPendingCleanup)
        XCTAssertNotNil(engine.persistenceError)
        engine.dismissPersistenceError()
        XCTAssertTrue(engine.hasPendingCleanup)
        let key = try XCTUnwrap(written.first)
        XCTAssertTrue(try String(contentsOf: journal, encoding: .utf8).contains(key))

        let restarted = open(folder) { attempts.append($0); return true }
        XCTAssertEqual(attempts, written + written)
        XCTAssertFalse(restarted.hasPendingCleanup)
        XCTAssertTrue(restarted.profiles.isEmpty)
        restarted.retryCleanup()
        XCTAssertEqual(attempts.count, 2)
        XCTAssertFalse(open(folder).hasPendingCleanup)
    }

    func testFasterSaveAndRetryDoNotConsumePendingWrite() async throws {
        let folder = try directory()
        let engine = open(folder)
        let slow = AccountProfile(provider: .codex, label: "Slow")
        let fast = AccountProfile(provider: .codex, label: "Fast")
        var keys = [String]()
        let remove: (String) -> Bool = { _ in XCTFail("Both items must survive"); return false }
        let quick = AccountConnection(engine: engine, storage: .init(write: { _, key in
            keys.append(key)
            return true
        }, remove: remove))
        let delayed = AccountConnection(engine: engine, storage: .init(write: { _, key in
            keys.append(key)
            do {
                _ = try await quick.save(fast, replacing: nil, credential: self.credential(fast))
            } catch {
                XCTFail("Concurrent save failed")
            }
            engine.retryCleanup()
            XCTAssertFalse(engine.hasPendingCleanup)
            XCTAssertFalse(self.open(folder).hasPendingCleanup)
            let journal = folder.appendingPathComponent("pending_cleanup.json")
            XCTAssertTrue((try? String(contentsOf: journal, encoding: .utf8))?.contains(key) == true)
            return true
        }, remove: remove))

        _ = try await delayed.save(slow, replacing: nil, credential: credential(slow))
        XCTAssertEqual(Set(keys).count, 2)
        let reopened = open(folder)
        XCTAssertFalse(reopened.hasPendingCleanup)
        XCTAssertEqual(Set(reopened.profiles.map(\.authSource)), Set(keys.map { .manualToken(keychainAccount: $0) }))
    }

    func testConcurrentReferenceProtectsCancelledKey() async throws {
        let folder = try directory()
        let engine = open(folder)
        let draft = AccountProfile(provider: .codex, label: "Draft")
        var saved = draft
        let connection = AccountConnection(engine: engine, storage: .init(write: { _, key in
            saved.authSource = .manualToken(keychainAccount: key)
            do {
                try ProfileStore(baseDirectory: folder).saveProfiles([saved])
            } catch {
                XCTFail("Fixture should be able to adopt the credential")
            }
            withUnsafeCurrentTask { $0?.cancel() }
            return true
        }, remove: { _ in XCTFail("Saved item must survive"); return false }))
        let save = Task { try await connection.save(draft, replacing: nil, credential: credential(draft)) }
        do {
            _ = try await save.value
            XCTFail("A cancelled operation must not commit")
        } catch is CancellationError {}
        let reopened = open(folder)
        XCTAssertEqual(reopened.profiles.first?.authSource, saved.authSource)
        XCTAssertFalse(reopened.hasPendingCleanup)
    }

    func testStoreDamagedDuringReplacementDefersRollbackUntilProtectedAccountIsRestored() async throws {
        let folder = try directory()
        let prior = AccountProfile(provider: .codex, label: "Existing",
                                   authSource: .manualToken(keychainAccount: "prior-fixture"))
        try ProfileStore(baseDirectory: folder).saveProfiles([prior])
        let accounts = folder.appendingPathComponent("accounts.json")
        let savedBytes = try Data(contentsOf: accounts)
        let engine = open(folder)
        var staged = [String]()
        let connection = AccountConnection(engine: engine, storage: .init(write: { _, key in
            staged.append(key)
            do {
                try Data("[".utf8).write(to: accounts)
            } catch {
                XCTFail("Failed to seed damaged file")
            }
            return true
        }, remove: { _ in XCTFail("Must defer while references are unknown"); return false }))
        do {
            _ = try await connection.save(prior, replacing: prior, credential: credential(prior))
            XCTFail("Replacement must be blocked")
        } catch is AccountConnection.Failure {}
        XCTAssertEqual(staged.count, 1)
        XCTAssertTrue(engine.hasPendingCleanup)
        XCTAssertTrue(open(folder).hasPendingCleanup)
        XCTAssertEqual(try Data(contentsOf: accounts), Data("[".utf8))
        try savedBytes.write(to: accounts)
        var attempted = [String]()
        let restored = open(folder) { attempted.append($0); return true }
        XCTAssertEqual(attempted, staged)
        XCTAssertEqual(restored.profiles.first?.authSource, prior.authSource)
        XCTAssertFalse(restored.hasPendingCleanup)
    }

    func testUnreadableJournalStopsBeforeCredentialWrite() async throws {
        let folder = try directory()
        let engine = open(folder)
        let profile = AccountProfile(provider: .codex, label: "Draft")
        let journal = folder.appendingPathComponent("pending_cleanup.json")
        let damaged = Data("{".utf8)
        try damaged.write(to: journal)
        let connection = AccountConnection(engine: engine, storage: .init(write: { _, _ in
            XCTFail("Unrecoverable credentials must never be written")
            return false
        }, remove: { _ in XCTFail("No write to roll back"); return false }))
        do {
            _ = try await connection.save(profile, replacing: nil, credential: credential(profile))
            XCTFail("Saving should have stopped")
        } catch is AccountConnection.Failure {}
        XCTAssertTrue(engine.profiles.isEmpty)
        XCTAssertEqual(try Data(contentsOf: journal), damaged)
    }
}
