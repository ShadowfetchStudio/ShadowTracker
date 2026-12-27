import Foundation
import XCTest
@testable import ShadowTrackerCore

/// All responses, including billing, resets and Cockpit, are intercepted in this task's session.
private final class RetryTransport: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        let body: String
        let status: Int
        switch request.url?.host {
        case "cli-chat-proxy.grok.com":
            status = 200
            body = #"{"weekly":{"used_percent":23}}"#
        case "daily-cloudcode-pa.googleapis.com":
            status = 200
            body = #"{"models":{"gemini":{"quotaInfo":{"remainingFraction":0.09}}}}"#
        default:
            status = 429
            body = #"{"error":"private-marker"}"#
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil,
                                       headerFields: ["retry-after": "120"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

private actor LimitedProbe: ProviderProbe {
    let kind = ProviderKind.muse
    private(set) var calls = [UUID]()
    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        calls.append(profile.id)
        let request = URLRequest(url: URL(string: "https://fixture.invalid/")!)
        return await UsageRequest.fetch(request, profile: profile, source: "Fixture") { _ in
            XCTFail("Parsed a rate-limited response")
            return nil
        }
    }
}

@MainActor
final class ProviderRetryTests: XCTestCase {
    private func folder() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("retry-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: directory) }
        return directory
    }

    private func session() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [RetryTransport.self]
        config.urlCredentialStorage = nil
        return URLSession(configuration: config)
    }

    private func open(_ folder: URL, probe: any ProviderProbe) -> UsageMonitorEngine {
        UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                           historyStore: UsageHistoryStore(baseDirectory: folder), probes: [probe.kind: probe],
                           deleteToken: { _ in XCTFail("Unexpected credential deletion"); return false })
    }

    func testRetryAfterHandlesSecondsHTTPDateFallbackAndOtherStatus() {
        let now = Date(timeIntervalSince1970: 1_704_067_200) // 2024-01-01 00:00:00 GMT
        func deadline(_ header: String?, status: Int = 429) -> Date? {
            let response = HTTPURLResponse(url: URL(string: "https://fixture.invalid/")!, statusCode: status,
                                           httpVersion: nil, headerFields: header.map { ["Retry-After": $0] })
            return UsageRequest.retryDeadline(for: response, now: now)
        }
        XCTAssertEqual(deadline(" 67 "), now.addingTimeInterval(67))
        XCTAssertEqual(deadline("Mon, 01 Jan 2024 00:10:00 GMT"), now.addingTimeInterval(600))
        XCTAssertEqual(deadline("Sun, 31 Dec 2023 23:59:59 GMT"), now)
        XCTAssertEqual(deadline("0"), now)
        for value in [nil, "", "-1", "1.5", "infinity", String(repeating: "9", count: 400)] {
            XCTAssertEqual(deadline(value), now.addingTimeInterval(120))
        }
        XCTAssertNil(deadline("67", status: 200))
        XCTAssertNil(deadline("67", status: 401))
    }

    func testRateLimitKeepsLastReadingAndBlocksAllRefreshesThroughReopenUntilExpiry() async throws {
        let folder = try folder()
        let saved = AccountProfile(provider: .muse, label: "Work")
        try ProfileStore(baseDirectory: folder).saveProfiles([saved])
        let store = UsageHistoryStore(baseDirectory: folder)
        let old = UsageSnapshot(accountID: saved.id, provider: saved.provider,
                                windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 37)])
        XCTAssertTrue(store.saveCachedSnapshots([saved.id: old]))
        let probe = LimitedProbe()
        let session = session()
        defer { session.invalidateAndCancel() }
        try await ProbeUtilities.$scopedSession.withValue(session) {
            let engine = open(folder, probe: probe)
            let start = Date()
            await engine.refreshAll()
            var failed = try XCTUnwrap(engine.snapshots[saved.id])
            let deadline = try XCTUnwrap(failed.retryAfter)
            XCTAssertGreaterThanOrEqual(deadline, start.addingTimeInterval(120))
            XCTAssertLessThanOrEqual(deadline, Date().addingTimeInterval(121))
            XCTAssertEqual(failed.sourceLabel, "Last known")
            XCTAssertEqual(failed.primaryWindow?.usedPercent, 37)
            XCTAssertNil(failed.currentWindow())
            XCTAssertFalse(failed.state.statusMessage?.contains("private-marker") ?? true)
            for active in [engine, open(folder, probe: probe)] {
                XCTAssertEqual(active.snapshots[saved.id]?.retryAfter, deadline)
                active.start()
                active.refreshIfStale(maxAge: 0)
                await active.refreshAll(force: true)
                await active.refreshAccount(saved)
                let checked = await active.verifyAccount(saved)
                let draft = await active.verifyDraft(saved)
                XCTAssertFalse(checked.isVerified)
                XCTAssertEqual(draft.snapshot.retryAfter, deadline)
                XCTAssertFalse(active.isRefreshing)
                active.stop()
            }
            let calls = await probe.calls
            XCTAssertEqual(calls, [saved.id])

            // Advance the persisted deadline instead of waiting for the real service interval.
            failed.retryAfter = .now.addingTimeInterval(-1)
            XCTAssertTrue(store.saveCachedSnapshots([saved.id: failed]))
            let reopened = open(folder, probe: probe)
            await reopened.refreshAccount(saved)
            let after = await probe.calls
            XCTAssertEqual(after, [saved.id, saved.id])
        }
    }

    func testDraftRetryIsIsolatedAndDoesNotBlockSiblingPolls() async throws {
        let folder = try folder()
        let first = AccountProfile(provider: .muse, label: "First")
        let sibling = AccountProfile(provider: .muse, label: "Second", authSource: .customDirectory(path: folder.path))
        try ProfileStore(baseDirectory: folder).saveProfiles([first, sibling])
        let probe = LimitedProbe()
        let engine = open(folder, probe: probe)
        let session = session()
        defer { session.invalidateAndCancel() }
        await ProbeUtilities.$scopedSession.withValue(session) {
            let one = await engine.verifyDraft(first)
            let two = await engine.verifyDraft(first)
            XCTAssertNotNil(one.snapshot.retryAfter)
            XCTAssertEqual(one.snapshot.retryAfter, two.snapshot.retryAfter)
            await engine.refreshAll()
        }
        let calls = await probe.calls
        XCTAssertEqual(calls, [first.id, sibling.id])
        XCTAssertNil(engine.snapshots[first.id])
        XCTAssertNil(try UsageHistoryStore(baseDirectory: folder).readCachedSnapshots()[first.id])
        XCTAssertNotNil(engine.snapshots[sibling.id]?.retryAfter)
    }

    func testGrokResetRateLimitKeepsAcceptedBillingAndDefersNextCheck() async throws {
        let profile = AccountProfile(provider: .grok, label: "Test", authSource: .manualToken(keychainAccount: "unused"))
        let session = session()
        defer { session.invalidateAndCancel() }
        let credential = ProbeCredentials.manualToken(id: profile.id, provider: profile.provider, token: "fixture")
        let reading = await ProbeUtilities.$scopedSession.withValue(session) {
            await ProbeCredentials.$draft.withValue(credential) { await GrokProbe().fetchUsage(for: profile) }
        }
        XCTAssertEqual(reading.state, .ok)
        XCTAssertEqual(reading.currentWindow()?.usedPercent, 23)
        XCTAssertNotNil(reading.retryAfter)
    }
}

extension ProviderRetryTests {
    private func fakeMuse(in directory: URL, body: String) throws -> URL {
        let path = directory.appendingPathComponent(UUID().uuidString)
        try Data(("#!/bin/sh\n" + body + "\n").utf8).write(to: path)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: path.path)
        return path
    }

    func testMuseLegacyFileNeverInvokesImplicitCLIAndValidHomesStillLaunch() async throws {
        let home = try folder()
        let log = home.appendingPathComponent("calls")
        let file = home.appendingPathComponent("legacy.json")
        try Data("{}".utf8).write(to: file)
        let path = try fakeMuse(in: home, body: #"""
            echo "$1 $2" >> "$MUSE_HOME/calls"
            echo '{"email":"fixture@example.org","weekly":{"usedPercent":42}}'
            """#)
        let probe = MuseProbe(timeoutSeconds: 2) { selected in selected ?? path.path }
        var profile = AccountProfile(provider: .muse, label: "Test")
        for key in ["", "fixture@example.org"] {
            profile.authSource = .multiAccountFile(path: file.path, accountKey: key)
            let reading = await probe.fetchUsage(for: profile)
            guard case .authRequired(let message) = reading.state else { return XCTFail("Unexpected implicit CLI") }
            XCTAssertTrue(message.contains("Edit Connection"))
            XCTAssertTrue(message.contains("profile folder"))
            XCTAssertFalse(FileManager.default.fileExists(atPath: log.path))
        }
        for source in [AuthSource.customDirectory(path: home.path),
                       .cliProfile(executablePath: path.path, environment: ["MUSE_HOME": home.path])] {
            profile.authSource = source
            let reading = await probe.fetchUsage(for: profile)
            XCTAssertEqual(reading.primaryWindow?.usedPercent, 42)
        }
        XCTAssertEqual(try String(contentsOf: log, encoding: .utf8), "usage --json\nusage --json\n")
    }

    func testMuseOfflineUnknownDeniedLaunchAndTimeoutHaveDistinctSafeAdvice() async throws {
        let home = try folder()
        let profile = AccountProfile(provider: .muse, label: "Test", authSource: .customDirectory(path: home.path))
        for (body, expected, reconnect) in [
            ("echo 'network offline private-marker' >&2; exit 1", "connection", false),
            ("echo 'unknown private-marker' >&2; exit 1", "CLI version", false),
            ("echo 'not logged in private-marker'; exit 1", "sign in", true),
            ("echo 'HTTP 429 private-marker' >&2; exit 1", "limiting requests", false),
            ("exec /bin/sleep 4", "timed out", false)
        ] {
            let executable = try fakeMuse(in: home, body: body)
            let probe = MuseProbe(timeoutSeconds: body.hasPrefix("exec") ? 0.15 : 2) { _ in executable.path }
            let reading = await probe.fetchUsage(for: profile)
            switch reading.state {
            case .authRequired: XCTAssertTrue(reconnect, body)
            case .error: XCTAssertFalse(reconnect, body)
            default: XCTFail("A failed CLI returned a usable reading")
            }
            XCTAssertTrue(reading.state.statusMessage?.contains(expected) == true, body)
            XCTAssertEqual(reading.retryAfter != nil, body.contains("429"))
            XCTAssertFalse(String(decoding: try JSONEncoder().encode(reading), as: UTF8.self).contains("private-marker"))
        }
        let failed = MuseProbe(timeoutSeconds: 2) { _ in home.appendingPathComponent("missing").path }
        let result = await failed.fetchUsage(for: profile)
        guard case .error(let message) = result.state else { return XCTFail("Launch failure requested sign-in") }
        XCTAssertTrue(message.contains("couldn’t start"))
    }
}

extension ProviderRetryTests {
    // ST-46. Recreate a pre-selector snapshot exactly as the ID-only Cockpit parser returned it.
    func testRestoringIDOnlyCockpitCacheRejectsOtherSelectorInBothFormatsAndHeadlineModes() throws {
        let fixture = Data(#"{"models":{"gemini":{"quotaInfo":{"remainingFraction":0.09}}}}"#.utf8)
        for legacy in [true, false] {
            for selector in ["B", "a", "A"] {
                let folder = try folder()
                let work = AccountProfile(provider: .antigravity, label: "Work", accountIdentifier: "A",
                                          authSource: .customDirectory(path: folder.path), isPinnedToMenuBar: true)
                try ProfileStore(baseDirectory: folder).saveProfiles([work])
                let reading = try XCTUnwrap(AntigravityProbe.parseFetchAvailableModelsResponse(
                    data: fixture, accountID: work.id, email: selector))
                let store = UsageHistoryStore(baseDirectory: folder)
                if legacy {
                    let encoder = JSONEncoder()
                    encoder.dateEncodingStrategy = .iso8601
                    try encoder.encode([reading]).write(to: folder.appendingPathComponent("snapshot_cache.json"))
                } else {
                    XCTAssertTrue(store.saveCachedSnapshots([work.id: reading]))
                }
                let sample = UsageSample(timestamp: .now, primaryUsedPercent: 91, paceZone: .warning)
                XCTAssertTrue(store.saveHistory([work.id: [sample]]))
                let probe = AntigravityProbe(defaultFile: folder.path) { _, _ in XCTFail("Unexpected secret read"); return nil }
                let engine = open(folder, probe: probe)
                let matches = selector == "A"
                XCTAssertEqual(engine.snapshots[work.id] != nil, matches)
                XCTAssertEqual(engine.history[work.id] != nil, matches)
                for mode in [MenuBarStyle.iconAndLowest, .iconAndPinned] {
                    engine.settings.menuBarStyle = mode
                    XCTAssertEqual(engine.menuBarProfile?.id, matches ? work.id : nil)
                    XCTAssertEqual(engine.menuBarSummary.label, matches ? "9%" : nil)
                }
            }
        }
    }

    func testCockpitExplicitIDRetainsEmailAndSelectorAcrossCacheRoundTrip() async throws {
        let folder = try folder()
        let file = folder.appendingPathComponent("credentials.json")
        let body = #"{"accounts":[{"id":"A","email":"work@example.org","access_token":"fixture"}]}"#
        try Data(body.utf8).write(to: file)
        let profile = AccountProfile(provider: .antigravity, label: "Work", accountIdentifier: "A",
                                     authSource: .multiAccountFile(path: file.path, accountKey: "A"))
        let probe = AntigravityProbe(defaultFile: file.path) { _, _ in XCTFail("Unexpected secret read"); return nil }
        let session = session()
        defer { session.invalidateAndCancel() }
        let result = await ProbeUtilities.$scopedSession.withValue(session) { await probe.fetchUsage(for: profile) }
        XCTAssertEqual(result.state, .ok)
        XCTAssertEqual(result.accountEmail, "work@example.org")
        XCTAssertEqual(result.accountSelector, "A")
        let store = UsageHistoryStore(baseDirectory: folder)
        XCTAssertTrue(store.saveCachedSnapshots([profile.id: result]))
        let cached = try XCTUnwrap(store.readCachedSnapshots()[profile.id])
        XCTAssertEqual(UsageRequest.checkingIdentity(cached, for: profile), cached)
        var other = profile
        other.accountIdentifier = nil
        other.authSource = .multiAccountFile(path: file.path, accountKey: "B")
        XCTAssertNil(UsageRequest.checkingIdentity(cached, for: other).primaryWindow)
        other.authSource = .multiAccountFile(path: file.path, accountKey: "personal@example.org")
        XCTAssertNil(UsageRequest.checkingIdentity(cached, for: other).primaryWindow)
        other.authSource = .multiAccountFile(path: file.path, accountKey: "WORK@example.org")
        XCTAssertEqual(UsageRequest.checkingIdentity(cached, for: other), cached)
    }
}
