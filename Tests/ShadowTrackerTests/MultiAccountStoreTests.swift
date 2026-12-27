import Foundation
import XCTest
@testable import ShadowTrackerCore

final class MultiAccountStoreTests: XCTestCase {
    func testMultipleCodexAccountsPersistSeparately() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("shadowtracker-test-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = ProfileStore(baseDirectory: tempDir)
        let work1 = AccountProfile(
            provider: .codex,
            label: "Codex · Work 1",
            accountIdentifier: "work1@studio.dev",
            authSource: .customDirectory(path: "~/.codex-work1"),
            sortOrder: 0
        )
        let work2 = AccountProfile(
            provider: .codex,
            label: "Codex · Work 2",
            accountIdentifier: "work2@studio.dev",
            authSource: .customDirectory(path: "~/.codex-work2"),
            sortOrder: 1
        )
        let personal = AccountProfile(
            provider: .codex,
            label: "Codex · Personal",
            accountIdentifier: "me@icloud.com",
            authSource: .customDirectory(path: "~/.codex-personal"),
            sortOrder: 2
        )

        try store.saveProfiles([work1, work2, personal])
        let loaded = store.loadProfiles()

        XCTAssertEqual(loaded.count, 3)
        XCTAssertEqual(loaded.map(\.label), ["Codex · Work 1", "Codex · Work 2", "Codex · Personal"])
        XCTAssertEqual(Set(loaded.map(\.id)).count, 3)
    }

    func testDiscoveryFindsSiblingProfilesAndMultiAccountAntigravityWithoutDuplicates() throws {
        let fakeHome = FileManager.default.temporaryDirectory
            .appendingPathComponent("shadowtracker-home-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: fakeHome) }

        let fm = FileManager.default
        let codexDefault = fakeHome.appendingPathComponent(".codex", isDirectory: true)
        let codexWork = fakeHome.appendingPathComponent(".codex-work", isDirectory: true)
        let codexPersonal = fakeHome.appendingPathComponent(".codex-personal", isDirectory: true)
        let grokDefault = fakeHome.appendingPathComponent(".grok", isDirectory: true)
        let agyDir = fakeHome.appendingPathComponent(".antigravity_cockpit", isDirectory: true)

        for dir in [codexDefault, codexWork, codexPersonal, grokDefault, agyDir] {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        try Data("{\"access_token\":\"t1\"}".utf8).write(to: codexDefault.appendingPathComponent("auth.json"))
        try Data("{\"access_token\":\"t2\"}".utf8).write(to: codexWork.appendingPathComponent("auth.json"))
        try Data("{\"access_token\":\"t3\"}".utf8).write(to: codexPersonal.appendingPathComponent("auth.json"))
        try Data("{\"issuer::cli\":{\"access_token\":\"g1\"}}".utf8).write(to: grokDefault.appendingPathComponent("auth.json"))
        let agyJSON = """
        {
          "accounts": [
            {"email": "dev1@gmail.com", "access_token": "a1"},
            {"email": "dev2@gmail.com", "access_token": "a2"}
          ]
        }
        """
        try Data(agyJSON.utf8).write(to: agyDir.appendingPathComponent("credentials.json"))

        let discovered = AccountDiscovery.discoverLocalAccounts(homeDirectory: fakeHome.path)
        let codexAccounts = discovered.filter { $0.provider == .codex }
        let agyAccounts = discovered.filter { $0.provider == .antigravity }
        let grokAccounts = discovered.filter { $0.provider == .grok }

        XCTAssertEqual(codexAccounts.count, 3)
        XCTAssertEqual(agyAccounts.count, 2)
        XCTAssertEqual(grokAccounts.count, 1)

        // Merging a second scan must not create duplicate accounts.
        let merged = AccountDiscovery.merge(discovered: discovered, into: discovered)
        XCTAssertEqual(merged.count, discovered.count)
    }

    @MainActor
    func testAccountVerificationUpdatesProfileAndReturnsVerifiedResult() async {
        struct MockVerifiedProbe: ProviderProbe {
            let kind: ProviderKind = .codex
            func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
                UsageSnapshot(
                    accountID: profile.id,
                    provider: .codex,
                    planName: "Pro",
                    accountEmail: "verified@studio.dev",
                    windows: [QuotaWindow(id: "s1", title: "5-Hour", usedPercent: 25)],
                    state: .ok,
                    sourceLabel: "Mock"
                )
            }
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("shadowtracker-verify-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let engine = UsageMonitorEngine(
            profileStore: ProfileStore(baseDirectory: tempDir),
            historyStore: UsageHistoryStore(baseDirectory: tempDir),
            probes: [.codex: MockVerifiedProbe()]
        )
        let profile = AccountProfile(
            provider: .codex,
            label: "Codex · Work",
            authSource: .webSession(keychainAccount: "websession-codex-\(UUID().uuidString)")
        )
        engine.addProfile(profile)

        let result = await engine.verifyAccount(profile)
        XCTAssertTrue(result.isVerified)
        XCTAssertEqual(result.email, "verified@studio.dev")
        XCTAssertEqual(result.planName, "Pro")
        XCTAssertEqual(engine.profiles.first(where: { $0.id == profile.id })?.accountIdentifier, "verified@studio.dev")
    }
}
