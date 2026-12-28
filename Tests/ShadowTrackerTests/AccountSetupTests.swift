import Foundation
import XCTest
@testable import ShadowTrackerCore

final class AccountSetupTests: XCTestCase {
    func testRepairActionMatchesConnection() {
        for provider in [ProviderKind.codex, .muse, .grok] {
            var row = AccountProfile(provider: provider, label: "Work", authSource: .webSession(keychainAccount: "test"))
            XCTAssertFalse(row.repairsInEditor)
            row.authSource = .customDirectory(path: "/fixture")
            XCTAssertTrue(row.repairsInEditor)
            row.authSource = .manualToken(keychainAccount: "test")
            XCTAssertTrue(row.repairsInEditor)
        }
        for source in [AuthSource.multiAccountFile(path: "/fixture", accountKey: "work"),
                       .customDirectory(path: "/fixture"), .cliProfile(executablePath: nil, environment: [:])] {
            XCTAssertTrue(AccountProfile(provider: .muse, label: "Work", authSource: source).repairsInEditor)
        }
        for provider in [ProviderKind.claude, .antigravity] {
            XCTAssertTrue(AccountProfile(provider: provider, label: "Local").repairsInEditor)
        }
    }

    func testFirstAccountAndProviderChanges() {
        let first = AccountSetupDraft(profiles: [])
        XCTAssertEqual(first.label, "Codex")
        XCTAssertTrue(first.requiresBrowser)
        let profiles = [first.profile()]
        var next = AccountSetupDraft(profiles: profiles)
        XCTAssertEqual(next.label, "Codex 2")
        next.label = "  codex "
        XCTAssertNotNil(next.validationError(among: profiles, token: ""))
        next.label = "Work"
        next.folder = "~/old"
        next.select(.antigravity, profiles: profiles)
        XCTAssertEqual(next.label, "Work")
        XCTAssertEqual(next.folder, "")
        XCTAssertFalse(next.sources.contains(.browser))
        XCTAssertFalse(next.sources.contains(.cli))
        next.source = .cockpit
        XCTAssertNotNil(next.validationError(among: profiles, token: ""))
        next.accountKey = "  work  "
        XCTAssertNil(next.validationError(among: profiles, token: ""))
        XCTAssertEqual(next.profile().accountIdentifier, "work")
        next.select(.muse, profiles: profiles)
        XCTAssertTrue(next.sources.contains(.cli))
        XCTAssertFalse(next.sources.contains(.cockpit))
        XCTAssertTrue(next.requiresBrowser)
    }

    func testOnlyUsableConnectionOptionsPerProvider() {
        var draft = AccountSetupDraft(profiles: [])
        for provider in ProviderKind.allCases {
            draft.select(provider, profiles: [])
            XCTAssertEqual(draft.sources.contains(.browser), provider != .antigravity && provider != .claude)
            XCTAssertEqual(draft.sources.contains(.token), provider != .claude)
            XCTAssertEqual(draft.sources.contains(.cli), provider == .muse)
            XCTAssertEqual(draft.sources.contains(.cockpit), provider == .antigravity)
            draft.source = .token
            XCTAssertNotNil(draft.validationError(among: [], token: ""))
            XCTAssertNotNil(draft.validationError(among: [], token: "Bearer credential"))
            if provider == .claude { XCTAssertNotNil(draft.validationError(among: [], token: "fixture")) }
            else { XCTAssertNil(draft.validationError(among: [], token: "fixture")) }
            draft.source = .folder
            draft.folder = "relative/path"
            XCTAssertNotNil(draft.validationError(among: [], token: ""))
            draft.folder = "~/profile"
            XCTAssertNil(draft.validationError(among: [], token: ""))
            XCTAssertNotNil(draft.validationError(
                among: [AccountProfile(provider: provider, label: "Other", authSource: draft.profile().authSource)],
                token: ""
            ))
        }
    }

    func testClaudeReplacesLegacySourcesWithStatusLineOptionsOnly() {
        let sources: [AuthSource] = [
            .webSession(keychainAccount: "fixture"),
            .manualToken(keychainAccount: "fixture"),
            .keychain(service: "fixture", account: nil),
            .cliProfile(executablePath: nil, environment: [:]),
            .multiAccountFile(path: "fixture", accountKey: "test")
        ]
        for source in sources {
            let legacy = AccountProfile(provider: .claude, label: "Work", authSource: source)
            var draft = AccountSetupDraft(existing: legacy, profiles: [legacy])
            XCTAssertEqual(draft.sources, [.local, .folder])
            XCTAssertEqual(draft.source, .local)
            XCTAssertEqual(draft.profile().authSource, .autoDetect)
            XCTAssertEqual(draft.original, legacy)
            XCTAssertFalse(draft.hasStoredToken)
            draft.source = .browser
            XCTAssertFalse(draft.requiresBrowser)
            XCTAssertNotNil(draft.validationError(among: [legacy], token: ""))
            XCTAssertEqual(draft.profile().authSource, .autoDetect)
        }
    }

    func testClaudeHelperCommandMatchesSelectedFolderAndQuotesPaths() {
        let helper = URL(fileURLWithPath: "/My App/claude-statusline.py")
        var draft = AccountSetupDraft(profiles: [])
        XCTAssertNil(draft.statusLineCommand(helper: helper))
        draft.select(.claude, profiles: [])
        XCTAssertEqual(draft.statusLineCommand(helper: helper), "python3 '/My App/claude-statusline.py'")
        draft.source = .folder
        XCTAssertNil(draft.statusLineCommand(helper: helper))
        draft.folder = "/Custom Folder/Owner's"
        XCTAssertEqual(draft.statusLineCommand(helper: helper),
                       "python3 '/My App/claude-statusline.py' --directory '/Custom Folder/Owner'\\''s'")
        XCTAssertEqual(draft.profile().authSource, .customDirectory(path: draft.folder))
    }

    func testCannotConnectSameDefaultFolderTwiceUnderDifferentNames() {
        let profiles = [AccountProfile(provider: .codex, label: "Work")]
        var draft = AccountSetupDraft(profiles: profiles)
        draft.source = .folder
        draft.folder = "~/.codex/"
        XCTAssertNotNil(draft.validationError(among: profiles, token: ""))
        draft.folder = "~/.codex-personal"
        XCTAssertNil(draft.validationError(among: profiles, token: ""))
    }

    func testEditingPreservesSavedConnectionAndMetadata() {
        let sources: [AuthSource] = [
            .keychain(service: "fixture", account: "test"),
            .manualToken(keychainAccount: "account-fixture"),
            .webSession(keychainAccount: "websession-fixture"),
            .cliProfile(executablePath: "/fixture/muse", environment: ["MUSE_HOME": "/fixture", "EXTRA": "other"])
        ]
        for source in sources {
            let original = AccountProfile(provider: .muse, label: "Work", accountIdentifier: "work",
                                          authSource: source, sortOrder: 2, notes: "fixture")
            var draft = AccountSetupDraft(existing: original, profiles: [original])
            draft.select(.claude, profiles: [original])
            XCTAssertEqual(draft.profile(), original)
            XCTAssertNil(draft.validationError(among: [original], token: ""))
            XCTAssertFalse(draft.requiresBrowser)
        }
    }
}

@MainActor
final class AccountSetupConnectionTests: XCTestCase {
    private actor Probe: ProviderProbe {
        nonisolated let kind = ProviderKind.codex
        let state: AccountHealthState
        private(set) var calls = 0
        init(_ state: AccountHealthState) { self.state = state }

        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            calls += 1
            guard let draft = ProbeCredentials.draft else {
                return UsageSnapshot(accountID: profile.id, provider: kind, state: .error(message: "Missing draft"))
            }
            switch draft {
            case .webSession:
                let loaded = await ProbeCredentials.webSession(for: profile)
                XCTAssertEqual(loaded?.accessToken, "fixture")
            case .manualToken:
                XCTAssertEqual(ProbeCredentials.manualToken(for: profile), "fixture")
            }
            return UsageSnapshot(accountID: profile.id, provider: kind, accountEmail: "work@example.test",
                                 windows: [QuotaWindow(id: "weekly", title: "Weekly", usedPercent: 45)],
                                 state: state)
        }
    }

    private final class Secrets {
        var writes: [String] = []
        var removals: [String] = []
        var permitsSave = true
        var whileSaving: () -> Void = {}

        var storage: AccountConnection.Storage {
            AccountConnection.Storage(write: { _, key in
                self.writes.append(key)
                self.whileSaving()
                return self.permitsSave
            }, remove: { key in
                self.removals.append(key)
                return true
            })
        }
    }

    private func fixture(_ state: AccountHealthState = .ok) throws -> (UsageMonitorEngine, Probe, Secrets, URL) {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        let probe = Probe(state)
        let secrets = Secrets()
        let engine = UsageMonitorEngine(
            profileStore: ProfileStore(baseDirectory: root), historyStore: UsageHistoryStore(baseDirectory: root),
            probes: [.codex: probe], deleteToken: secrets.storage.remove
        )
        return (engine, probe, secrets, root)
    }

    private func session(for account: AccountProfile) -> ProbeCredentials {
        .webSession(id: account.id, provider: account.provider,
                    payload: WebSessionPayload(accessToken: "fixture", provider: account.provider))
    }

    func testSuccessfulBrowserSignInVerifiesOnceAndSavesNoSecretToDisk() async throws {
        let (engine, probe, secrets, root) = try fixture()
        let draft = AccountSetupDraft(profiles: []).profile()
        let connection = AccountConnection(engine: engine, storage: secrets.storage)
        let saved = try await connection.save(draft, replacing: nil, credential: session(for: draft))
        let calls = await probe.calls
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(secrets.writes.count, 1)
        XCTAssertTrue(secrets.removals.isEmpty)
        XCTAssertEqual(saved.accountIdentifier, "work@example.test")
        XCTAssertEqual(engine.snapshots[saved.id]?.primaryWindow?.usedPercent, 45)
        XCTAssertEqual(engine.profiles, [saved])
        let json = try String(contentsOf: root.appendingPathComponent("accounts.json"), encoding: .utf8)
        XCTAssertFalse(json.contains("fixture"))
    }

    func testUnverifiedAndEmptyBrowserDraftsNeverWriteSecrets() async throws {
        let (engine, _, secrets, _) = try fixture(.localOnly(reason: "Offline"))
        let draft = AccountSetupDraft(profiles: []).profile()
        let connection = AccountConnection(engine: engine, storage: secrets.storage)
        for credential in [nil, session(for: draft)] {
            do {
                _ = try await connection.save(draft, replacing: nil, credential: credential)
                XCTFail("A browser draft must have a verified session")
            } catch is AccountConnection.Failure {}
        }
        XCTAssertTrue(secrets.writes.isEmpty)
        XCTAssertTrue(engine.profiles.isEmpty)
        XCTAssertTrue(engine.snapshots.isEmpty)
        XCTAssertTrue(engine.history.isEmpty)
    }

    func testManualReplacementRollsBackOnDiskFailure() async throws {
        let (engine, _, secrets, root) = try fixture()
        let connection = AccountConnection(engine: engine, storage: secrets.storage)
        let draft = AccountSetupDraft(profiles: []).profile()
        let original = try await connection.save(draft, replacing: nil, credential: session(for: draft))
        let originalSnapshot = engine.snapshots[original.id]
        try Data("unreadable".utf8).write(to: root.appendingPathComponent("accounts.json"))
        do {
            _ = try await connection.save(original, replacing: original,
                                          credential: .manualToken(id: original.id, provider: .codex, token: "fixture"))
            XCTFail("The corrupt profile store should block replacement")
        } catch is AccountConnection.Failure {}
        XCTAssertEqual(engine.profiles, [original])
        XCTAssertEqual(engine.snapshots[original.id], originalSnapshot)
        XCTAssertEqual(secrets.writes.count, 2)
        XCTAssertEqual(secrets.removals, Array(secrets.writes.suffix(1)))
    }

    func testDeniedKeychainWriteLeavesDraftUnsaved() async throws {
        let (engine, _, secrets, _) = try fixture()
        let draft = AccountSetupDraft(profiles: []).profile()
        secrets.permitsSave = false
        let connection = AccountConnection(engine: engine, storage: secrets.storage)
        do {
            _ = try await connection.save(draft, replacing: nil, credential: session(for: draft))
            XCTFail("Keychain denied the save")
        } catch is AccountConnection.Failure {}
        XCTAssertTrue(engine.profiles.isEmpty)
        XCTAssertTrue(engine.snapshots.isEmpty)
        XCTAssertEqual(secrets.writes.count, 1)
        XCTAssertTrue(secrets.removals.isEmpty)
    }

    func testClaudeRejectsCredentialsBeforeVerificationOrStorage() async throws {
        let (engine, _, secrets, _) = try fixture()
        var draft = AccountSetupDraft(profiles: [])
        draft.select(.claude, profiles: [])
        let account = draft.profile()
        let connection = AccountConnection(engine: engine, storage: secrets.storage)
        for credential in [session(for: account), .manualToken(id: account.id, provider: .claude, token: "fixture")] {
            do {
                _ = try await connection.save(account, replacing: nil, credential: credential)
                XCTFail("Claude must never accept account credentials")
            } catch let error as AccountConnection.Failure {
                XCTAssertTrue(error.localizedDescription.contains("status-line"))
            }
        }
        XCTAssertTrue(secrets.writes.isEmpty)
        XCTAssertTrue(engine.profiles.isEmpty)
    }

    func testDeletedAccountIsNotRecreatedWhenSignInFinishes() async throws {
        let (engine, _, secrets, _) = try fixture()
        let draft = AccountSetupDraft(profiles: []).profile()
        let connection = AccountConnection(engine: engine, storage: secrets.storage)
        let saved = try await connection.save(draft, replacing: nil, credential: session(for: draft))
        secrets.whileSaving = { XCTAssertTrue(engine.deleteProfile(id: saved.id)) }
        do {
            _ = try await connection.save(saved, replacing: saved, credential: session(for: saved))
            XCTFail("The deleted account must stay deleted")
        } catch is AccountConnection.Failure {}
        XCTAssertTrue(engine.profiles.isEmpty)
        XCTAssertTrue(engine.snapshots.isEmpty)
        XCTAssertEqual(secrets.writes.count, 2)
        XCTAssertEqual(secrets.writes, secrets.removals)
        secrets.whileSaving = {}
    }

    func testCancelledWhileStoringRemovesOnlyPendingSecret() async throws {
        let (engine, _, secrets, _) = try fixture()
        let draft = AccountSetupDraft(profiles: []).profile()
        secrets.whileSaving = { withUnsafeCurrentTask { $0?.cancel() } }
        let connection = AccountConnection(engine: engine, storage: secrets.storage)
        let operation = Task {
            try await connection.save(draft, replacing: nil, credential: session(for: draft))
        }
        do {
            _ = try await operation.value
            XCTFail("Cancellation should roll back the new secret")
        } catch is CancellationError {}
        XCTAssertTrue(engine.profiles.isEmpty)
        XCTAssertEqual(secrets.writes.count, 1)
        XCTAssertEqual(secrets.writes, secrets.removals)
    }
}

extension AccountSetupConnectionTests {
    func testRenameAfterReorderPreservesNewOrderAndStillRejectsConflictingChanges() async throws {
        let (engine, _, secrets, root) = try fixture()
        let first = AccountProfile(provider: .codex, label: "Original", isEnabled: false)
        let other = AccountProfile(provider: .codex, label: "Other", isEnabled: false, sortOrder: 1)
        XCTAssertTrue(engine.addProfile(first))
        XCTAssertTrue(engine.addProfile(other))
        var draft = AccountSetupDraft(existing: first, profiles: engine.profiles)
        draft.label = "Renamed"
        engine.moveProfiles(from: IndexSet(integer: 1), to: 0)
        XCTAssertTrue(engine.profiles.last?.matchesEditor(first) == true)
        let connection = AccountConnection(engine: engine, storage: secrets.storage)
        let saved = try await connection.save(draft.profile(), replacing: first)
        XCTAssertEqual(saved.label, draft.label)
        XCTAssertEqual(saved.sortOrder, 1)
        XCTAssertFalse(saved.matchesEditor(first))
        XCTAssertEqual(engine.profiles.map(\.id), [other.id, first.id])
        do {
            _ = try await connection.save(first, replacing: first)
            XCTFail("Stale label edit was saved")
        } catch is AccountConnection.Failure {}
        XCTAssertEqual(try ProfileStore(baseDirectory: root).readProfiles(), engine.profiles)
        XCTAssertEqual(engine.profiles.last, saved)
        XCTAssertTrue(secrets.writes.isEmpty)
    }
}
