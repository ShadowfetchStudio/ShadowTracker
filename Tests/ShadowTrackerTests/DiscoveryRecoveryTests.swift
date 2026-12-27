import Foundation
import XCTest
@testable import ShadowTrackerCore

private actor DiscoveryMuseProbe: ProviderProbe {
    let kind = ProviderKind.muse
    private(set) var calls: [UUID] = []

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        calls.append(profile.id)
        return UsageSnapshot(accountID: profile.id, provider: kind,
                             windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 10)])
    }
}

final class DiscoveryRecoveryTests: XCTestCase {
    private func directory() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("discovery-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: root) }
        return root
    }

    private func withReadDenied(_ urls: [URL], check: () throws -> Void) throws {
        let fm = FileManager.default
        var original: [URL: NSNumber] = [:]
        defer {
            for (url, permissions) in original {
                XCTAssertNoThrow(try fm.setAttributes([.posixPermissions: permissions], ofItemAtPath: url.path))
            }
        }
        for url in urls {
            original[url] = try XCTUnwrap(fm.attributesOfItem(atPath: url.path)[.posixPermissions] as? NSNumber)
            try fm.setAttributes([.posixPermissions: 0o000], ofItemAtPath: url.path)
            try XCTSkipIf(fm.isReadableFile(atPath: url.path), "This test process can bypass file permissions.")
        }
        try check()
    }

    func testDeniedProfileFolderBesideTrackedCockpitKeepsSelectionOnRepair() throws {
        let root = try directory()
        let work = root.appendingPathComponent(".codex-work")
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        try Data("{}".utf8).write(to: work.appendingPathComponent("auth.json"))
        func scan() throws -> AccountDiscovery.ScanReport {
            try AccountDiscovery.scanReport(homeDirectory: root.path, includeSystemSources: false) { _ in
                Data(#"{"accounts":[{"id":"fixture","accessToken":"fixture"}]}"#.utf8)
            }
        }
        let initial = try scan()
        XCTAssertNil(initial.issue)
        let cockpit = try XCTUnwrap(initial.profiles.first { $0.provider == .antigravity })
        try withReadDenied([work]) {
            let partial = try scan()
            XCTAssertEqual(partial.profiles.map(\.provider), [.antigravity])
            XCTAssertTrue(partial.candidates(excluding: [cockpit]).isEmpty)
            XCTAssertEqual(partial.issue, .profileAccess(providers: [.codex], cockpitMalformed: false))
            let message = try XCTUnwrap(partial.issue?.errorDescription)
            XCTAssertTrue(message.contains("Codex") && message.contains("Scan Again"))
            XCTAssertFalse(message.contains("work") || message.contains(root.path))
            XCTAssertEqual(partial.selection(keeping: initial.profiles, excluding: []), Set(partial.profiles.map(\.id)))
        }
        let repaired = try scan()
        XCTAssertNil(repaired.issue)
        XCTAssertEqual(repaired.candidates(excluding: [cockpit]).map(\.provider), [.codex])
        let recovered = try XCTUnwrap(repaired.profiles.first { $0.provider == .antigravity })
        XCTAssertEqual(repaired.selection(keeping: [cockpit], excluding: []), [recovered.id])
    }

    func testMissingProfileFilesAreQuietAndDeniedFilesReportAllAffectedProviders() throws {
        let root = try directory()
        var files: [URL] = []
        for (name, filename) in [(".codex", "auth.json"), (".claude-hidden", ClaudeProbe.usageFileName),
                                 (".grok_hidden", "auth.json")] {
            let folder = root.appendingPathComponent(name)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            files.append(folder.appendingPathComponent(filename))
        }
        func scan() throws -> AccountDiscovery.ScanReport {
            try AccountDiscovery.scanReport(homeDirectory: root.path, includeSystemSources: false)
        }
        XCTAssertNil(try scan().issue)
        XCTAssertTrue(try scan().profiles.isEmpty)
        for file in files { try Data("{}".utf8).write(to: file) }
        let providers: Set<ProviderKind> = [.codex, .claude, .grok]
        try withReadDenied(files) {
            let denied = try scan()
            XCTAssertTrue(denied.profiles.isEmpty)
            XCTAssertEqual(denied.issue, .profileAccess(providers: providers, cockpitMalformed: false))
            XCTAssertThrowsError(try AccountDiscovery.scan(homeDirectory: root.path, includeSystemSources: false))
            let malformed = try AccountDiscovery.scanReport(homeDirectory: root.path, includeSystemSources: false) { _ in
                Data("{".utf8)
            }
            XCTAssertEqual(malformed.issue, .profileAccess(providers: providers, cockpitMalformed: true))
            let message = try XCTUnwrap(malformed.issue?.errorDescription)
            XCTAssertTrue(message.contains("Cockpit") && message.contains("Scan Again"))
            XCTAssertTrue(providers.allSatisfy { message.contains($0.displayName) })
            XCTAssertFalse(message.contains("hidden") || message.contains(root.path))
            let both = try AccountDiscovery.scanReport(homeDirectory: root.path, includeSystemSources: false) { _ in
                throw CocoaError(.fileReadNoPermission)
            }
            XCTAssertEqual(both.issue, .profileAccess(providers: providers.union([.antigravity]), cockpitMalformed: false))
        }
        let repaired = try scan()
        XCTAssertNil(repaired.issue)
        XCTAssertEqual(Set(repaired.profiles.map(\.provider)), providers)
    }

    func testDeniedMuseFolderCannotReappearAsAutomaticCLIProfile() throws {
        let root = try directory()
        let muse = root.appendingPathComponent(".muse")
        try FileManager.default.createDirectory(at: muse, withIntermediateDirectories: true)
        try withReadDenied([muse]) {
            try AccountDiscovery.$defaultMuseExecutable.withValue({
                XCTFail("A denied Muse home must not trigger CLI fallback")
                return nil
            }) {
                // Supply a synthetic Cockpit match so the system-source branch never checks Keychain.
                let result = try AccountDiscovery.scanReport(homeDirectory: root.path, includeSystemSources: true) { _ in
                    Data(#"{"fixture":{"access_token":"fixture"}}"#.utf8)
                }
                XCTAssertEqual(result.issue, .profileAccess(providers: [.muse], cockpitMalformed: false))
                XCTAssertEqual(result.profiles.map(\.provider), [.antigravity])
            }
        }
        let repaired = try AccountDiscovery.scanReport(homeDirectory: root.path, includeSystemSources: false)
        XCTAssertNil(repaired.issue)
        XCTAssertEqual(repaired.profiles.map(\.provider), [.muse])
    }

    func testAbsentCockpitIsEmptyButMalformedOrDeniedCockpitNeedsRecovery() throws {
        let root = try directory()
        func scan() throws -> AccountDiscovery.ScanReport {
            try AccountDiscovery.scanReport(homeDirectory: root.path, includeSystemSources: false)
        }
        XCTAssertNil(try scan().issue)
        XCTAssertTrue(try scan().profiles.isEmpty)
        let file = root.appendingPathComponent(".antigravity_cockpit/credentials.json")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        for contents in ["{}", #"{"accounts":[]}"#, #"{"version":1,"metadata":{}}"#] {
            try Data(contents.utf8).write(to: file)
            XCTAssertNil(try scan().issue)
        }
        for contents in ["{broken-marker", "[]", #"{"accounts":"broken-marker"}"#, #"{"accounts":[{}]}"#] {
            try Data(contents.utf8).write(to: file)
            let report = try scan()
            XCTAssertEqual(report.issue, .cockpitFormat)
            XCTAssertTrue(report.profiles.isEmpty)
            XCTAssertTrue(report.issue?.errorDescription?.contains("Scan Again") == true)
            XCTAssertFalse(report.issue?.errorDescription?.contains("broken-marker") == true)
            XCTAssertThrowsError(try AccountDiscovery.scan(homeDirectory: root.path, includeSystemSources: false))
        }
        let denied = try AccountDiscovery.scanReport(homeDirectory: root.path, includeSystemSources: false) { _ in
            throw CocoaError(.fileReadNoPermission)
        }
        XCTAssertEqual(denied.issue, .cockpitAccess)
        XCTAssertTrue(denied.issue?.errorDescription?.contains("read access") == true)
        XCTAssertTrue(denied.profiles.isEmpty)
    }

    func testMixedScanKeepsReadableSelectionAndClearsWarningOnRetry() throws {
        let root = try directory()
        let codex = root.appendingPathComponent(".codex-work")
        try FileManager.default.createDirectory(at: codex, withIntermediateDirectories: true)
        try Data("{}".utf8).write(to: codex.appendingPathComponent("auth.json"))
        func scan(_ fixture: String?) throws -> AccountDiscovery.ScanReport {
            try AccountDiscovery.scanReport(homeDirectory: root.path, includeSystemSources: false) { _ in
                guard let fixture else { throw CocoaError(.fileReadNoPermission) }
                return Data(fixture.utf8)
            }
        }
        let denied = try scan(nil)
        XCTAssertEqual(denied.issue, .cockpitAccess)
        XCTAssertEqual(denied.profiles.map(\.provider), [.codex])
        let checked = try XCTUnwrap(denied.profiles.first)
        let malformed = try scan("{")
        XCTAssertEqual(malformed.issue, .cockpitFormat)
        XCTAssertEqual(malformed.profiles.map(\.provider), [.codex])
        XCTAssertTrue(malformed.candidates(excluding: [checked]).isEmpty)
        let partial = try scan(#"{"accounts":[{"id":"one","accessToken":"fixture"},{}]}"#)
        XCTAssertEqual(partial.issue, .cockpitFormat)
        XCTAssertEqual(partial.profiles.map(\.provider), [.codex, .antigravity])
        let keyed = try scan(#"{"one":{"accessToken":"fixture"},"two":{"accessToken":" "},"metadata":{}}"#)
        XCTAssertEqual(keyed.issue, .cockpitFormat)
        XCTAssertEqual(keyed.profiles.compactMap(\.accountIdentifier), ["one"])
        let repaired = try scan(#"{"accounts":[{"id":"two","accessToken":"fixture"}]}"#)
        XCTAssertNil(repaired.issue)
        XCTAssertEqual(repaired.profiles.map(\.provider), [.codex, .antigravity])
        XCTAssertNotEqual(repaired.profiles.first?.id, checked.id)
        XCTAssertEqual(repaired.selection(keeping: partial.profiles, excluding: []),
                       [try XCTUnwrap(repaired.profiles.first?.id)])
        XCTAssertTrue(repaired.selection(keeping: [], excluding: []).isEmpty)
        XCTAssertTrue(repaired.selection(keeping: [checked], excluding: [checked]).isEmpty)
        XCTAssertEqual(repaired.candidates(excluding: [checked]).map(\.provider), [.antigravity])
    }

    func testMuseExplicitDefaultBinaryAndHomeAliasesRespectDistinctSiblings() throws {
        let root = try directory()
        let binary = root.appendingPathComponent("muse")
        let alias = root.appendingPathComponent("linked-muse")
        try Data().write(to: binary)
        try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: binary)
        let work = root.appendingPathComponent("work").path
        let original = AccountProfile(provider: .muse, label: "Original", authSource: .customDirectory(path: work))
        AccountDiscovery.$defaultMuseExecutable.withValue({ binary.path }) {
            var draft = AccountSetupDraft(profiles: [original])
            draft.select(.muse, profiles: [original])
            draft.source = .cli
            draft.folder = work + "/"
            for executable in ["", binary.path, alias.path] {
                draft.executable = executable
                XCTAssertNotNil(draft.validationError(among: [original], token: ""))
                XCTAssertEqual(AccountDiscovery.merge(discovered: [draft.profile()], into: [original]), [original])
            }
            draft.executable = root.appendingPathComponent("other-binary").path
            XCTAssertNil(draft.validationError(among: [original], token: ""))
            draft.executable = binary.path
            draft.folder = root.appendingPathComponent("personal").path
            XCTAssertNil(draft.validationError(among: [original], token: ""))
            XCTAssertEqual(AccountDiscovery.merge(discovered: [draft.profile()], into: [original]).count, 2)
        }
    }

    @MainActor
    func testRestoredMuseAliasesArePreservedWithOneProbePerHomeOnBothOpens() async throws {
        let root = try directory()
        let work = root.appendingPathComponent("work").path
        let binary = root.appendingPathComponent("muse").path
        let folder = AccountProfile(provider: .muse, label: "Work", authSource: .customDirectory(path: work))
        let sibling = AccountProfile(provider: .muse, label: "Personal",
                                     authSource: .customDirectory(path: root.appendingPathComponent("personal").path),
                                     sortOrder: 2)
        let store = ProfileStore(baseDirectory: root)
        try await AccountDiscovery.$defaultMuseExecutable.withValue({ binary }) {
            for executable in [nil, binary] {
                let alias = AccountProfile(provider: .muse, label: "CLI",
                                           authSource: .cliProfile(executablePath: executable, environment: ["MUSE_HOME": work + "/"]),
                                           sortOrder: 1)
                try store.saveProfiles([folder, alias, sibling])
                for _ in 0..<2 {
                    let probe = DiscoveryMuseProbe()
                    let engine = UsageMonitorEngine(
                        profileStore: store, historyStore: UsageHistoryStore(baseDirectory: root), probes: [.muse: probe],
                        deleteToken: { _ in XCTFail("Unexpected credential operation"); return false }
                    )
                    XCTAssertEqual(engine.profiles.map(\.id), [folder.id, alias.id, sibling.id])
                    XCTAssertEqual(engine.profiles.map(\.isEnabled), [true, false, true])
                    XCTAssertFalse(engine.updateProfile(alias))
                    let attempted = AccountProfile(provider: .muse, label: "Another", authSource: alias.authSource)
                    XCTAssertFalse(engine.addProfile(attempted))
                    XCTAssertEqual(engine.importProfiles([attempted]), 0)
                    await engine.refreshAll(force: true)
                    let calls = await probe.calls
                    XCTAssertEqual(calls.count, 2)
                    XCTAssertEqual(Set(calls), [folder.id, sibling.id])
                    engine.stop()
                    XCTAssertEqual(try store.readProfiles().map(\.id), [folder.id, alias.id, sibling.id])
                }
            }
        }
    }
}
