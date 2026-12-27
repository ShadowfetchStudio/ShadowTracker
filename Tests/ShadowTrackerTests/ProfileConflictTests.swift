import Foundation
import XCTest
@testable import ShadowTrackerCore

@MainActor
final class ProfileConflictTests: XCTestCase {
    private struct Probe: ProviderProbe {
        let kind: ProviderKind
        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            UsageSnapshot(accountID: profile.id, provider: kind, accountEmail: "work@example.test",
                          windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 42)])
        }
    }

    private let work = AccountProfile(provider: .codex, label: "Work", authSource: .customDirectory(path: "/fixture/work"))
    private let other = AccountProfile(provider: .codex, label: "Other", authSource: .customDirectory(path: "/fixture/other"),
                                        isEnabled: false, sortOrder: 1)

    private func fixture(_ profiles: [AccountProfile]) throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("profile-conflict-\(UUID())")
        try ProfileStore(baseDirectory: root).saveProfiles(profiles)
        addTeardownBlock { try FileManager.default.removeItem(at: root) }
        // An unreadable cache causes the next successful probe to bind its owner.
        try Data("[".utf8).write(to: root.appendingPathComponent("snapshot_cache.json"))
        return root
    }

    private func open(_ root: URL) -> UsageMonitorEngine {
        UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                           historyStore: UsageHistoryStore(baseDirectory: root),
                           probes: [.codex: Probe(kind: .codex), .muse: Probe(kind: .muse)],
                           deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
    }

    func testPinAfterBindingCannotUndoIndependentRenameReorderOrSiblingIdentity() async throws {
        let root = try fixture([work, other])
        let stale = open(root)
        let independent = ProfileStore(baseDirectory: root)
        var renamed = work
        renamed.label = "Repaired"
        renamed.sortOrder = 1
        var sibling = other
        sibling.accountIdentifier = "other@example.test"
        sibling.sortOrder = 0
        try independent.saveProfiles([sibling, renamed])

        await stale.refreshAll()
        renamed.accountIdentifier = "work@example.test"
        XCTAssertEqual(try independent.readProfiles(), [sibling, renamed])
        let file = root.appendingPathComponent("accounts.json")
        let repaired = try Data(contentsOf: file)
        stale.togglePin(for: work.id)
        XCTAssertTrue(stale.persistenceError?.contains("reopen ShadowTracker") == true)
        XCTAssertFalse(stale.profiles.contains(where: \.isPinnedToMenuBar))
        XCTAssertEqual(try Data(contentsOf: file), repaired)
        stale.stop()

        let current = open(root)
        XCTAssertEqual(current.profiles, [sibling, renamed])
        current.togglePin(for: work.id)
        renamed.isPinnedToMenuBar = true
        XCTAssertEqual(open(root).profiles, [sibling, renamed])
    }

    func testStaleEditAndDeletionCannotReplaceIndependentlyRepairedEmail() async throws {
        let root = try fixture([work, other])
        let stale = open(root)
        let independent = ProfileStore(baseDirectory: root)
        var repaired = work
        repaired.accountIdentifier = "personal@example.test"
        try independent.saveProfiles([repaired, other])
        await stale.refreshAll()

        var edit = other
        edit.notes = "An unrelated change"
        XCTAssertFalse(stale.updateProfile(edit))
        stale.togglePin(for: work.id)
        XCTAssertFalse(stale.deleteProfile(id: work.id))
        XCTAssertTrue(stale.persistenceError?.contains("reopen ShadowTracker") == true)
        stale.stop()
        XCTAssertEqual(try independent.readProfiles(), [repaired, other])
        XCTAssertEqual(open(root).profiles, [repaired, other])
    }

    func testLegacyMuseNormalizationAndOwnBindingPermitConsecutiveEdits() async throws {
        let primary = AccountProfile(provider: .muse, label: "Work", authSource: .customDirectory(path: "/fixture/muse"),
                                     isPinnedToMenuBar: true, sortOrder: 12)
        let alias = AccountProfile(provider: .muse, label: "Alias",
                                   authSource: .cliProfile(executablePath: nil, environment: ["MUSE_HOME": "/fixture/muse/"]),
                                   isPinnedToMenuBar: true, sortOrder: 44)
        let root = try fixture([alias, primary])
        try await AccountDiscovery.$defaultMuseExecutable.withValue({ "/fixture/muse-executable" }) {
            let engine = open(root)
            XCTAssertEqual(engine.profiles.map(\.id), [primary.id, alias.id])
            XCTAssertEqual(engine.profiles.map(\.isEnabled), [true, false])
            await engine.refreshAll()
            XCTAssertEqual(engine.profiles.first?.accountIdentifier, "work@example.test")
            engine.togglePin(for: primary.id)
            XCTAssertFalse(engine.profiles.contains(where: \.isPinnedToMenuBar))
            engine.moveProfiles(from: IndexSet(integer: 1), to: 0)
            var edited = try XCTUnwrap(engine.profiles.first { $0.id == primary.id })
            edited.label = "Renamed locally"
            XCTAssertTrue(engine.updateProfile(edited))
            XCTAssertEqual(engine.profiles.map(\.id), [alias.id, primary.id])
            XCTAssertEqual(engine.profiles.map(\.sortOrder), [0, 1])
            XCTAssertEqual(engine.profiles.map(\.isEnabled), [false, true])
            XCTAssertEqual(try ProfileStore(baseDirectory: root).readProfiles(), engine.profiles)
            XCTAssertEqual(open(root).profiles, engine.profiles)
        }
    }

    func testDeniedOwnerBindingKeepsPrivateFallbackAndAllowsPinAfterRepair() async throws {
        let root = try fixture([work, other])
        let engine = open(root)
        let journal = root.appendingPathComponent("pending_cleanup.json")
        let owners = root.appendingPathComponent("pending_owners.json")
        let store = ProfileStore(baseDirectory: root)
        try Data("[".utf8).write(to: journal)
        await engine.refreshAll()
        XCTAssertEqual(try store.readProfiles(), [work, other])
        XCTAssertEqual(try store.readPendingOwners()[work.id]?.identifier, "work@example.test")
        let attributes = try FileManager.default.attributesOfItem(atPath: owners.path)
        XCTAssertEqual((attributes[.posixPermissions] as? NSNumber)?.intValue, 0o600)
        try FileManager.default.removeItem(at: journal)
        engine.retryCleanup()
        XCTAssertTrue(try store.readPendingOwners().isEmpty)
        engine.togglePin(for: work.id)
        var expected = work
        expected.accountIdentifier = "work@example.test"
        expected.isPinnedToMenuBar = true
        XCTAssertEqual(try store.readProfiles(), [expected, other])
        XCTAssertEqual(open(root).profiles, [expected, other])
    }
}
