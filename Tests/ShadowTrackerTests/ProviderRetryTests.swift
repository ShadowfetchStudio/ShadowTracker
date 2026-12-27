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
        case "wait.invalid", "unavailable.invalid":
            status = 503
            body = #"{"error":"private-marker"}"#
        default:
            status = 429
            body = #"{"error":"private-marker"}"#
        }
        let headers = request.url?.host == "unavailable.invalid" ? nil : ["retry-after": "120"]
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil,
                                       headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

private actor LimitedProbe: ProviderProbe {
    let kind = ProviderKind.muse
    let host: String
    private(set) var calls = [UUID]()
    init(host: String = "fixture.invalid") { self.host = host }

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        calls.append(profile.id)
        let request = URLRequest(url: URL(string: "https://\(host)/")!)
        return await UsageRequest.fetch(request, profile: profile, source: "Fixture") { _ in
            XCTFail("Parsed a rate-limited response")
            return nil
        }
    }
}

@MainActor
private final class GatedDraftProbe: ProviderProbe {
    let kind = ProviderKind.grok
    let started = XCTestExpectation(description: "Draft owns the account's probe queue")
    let deadline = Date().addingTimeInterval(120)
    private(set) var calls = 0
    private(set) var gate: CheckedContinuation<Void, Never>?

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        calls += 1
        if calls == 1 {
            await withCheckedContinuation {
                gate = $0
                started.fulfill()
            }
        }
        return UsageRequest.rateLimited(profile: profile, source: "Fixture", until: deadline)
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
        XCTAssertEqual(deadline("67", status: 503), now.addingTimeInterval(67))
        XCTAssertEqual(deadline("Mon, 01 Jan 2024 00:10:00 GMT", status: 503), now.addingTimeInterval(600))
        XCTAssertNil(deadline(nil, status: 503))
        XCTAssertNil(deadline("   ", status: 503))
    }

    func testServiceUnavailableDefersRefreshOnlyWithExplicitRetryAfter() async throws {
        let session = session()
        defer { session.invalidateAndCancel() }
        for wait in [true, false] {
            let folder = try folder()
            let profile = AccountProfile(provider: .muse, label: "Work")
            try ProfileStore(baseDirectory: folder).saveProfiles([profile])
            let probe = LimitedProbe(host: wait ? "wait.invalid" : "unavailable.invalid")
            let engine = open(folder, probe: probe)
            let start = Date()
            await ProbeUtilities.$scopedSession.withValue(session) {
                await engine.refreshAll()
                await engine.refreshAll(force: true)
            }
            let calls = await probe.calls
            XCTAssertEqual(calls.count, wait ? 1 : 2)
            let result = try XCTUnwrap(engine.snapshots[profile.id])
            guard case .error(let message) = result.state else { return XCTFail("503 reported success") }
            XCTAssertFalse(message.contains("private-marker"))
            if wait {
                let deadline = try XCTUnwrap(result.retryAfter)
                XCTAssertGreaterThanOrEqual(deadline, start.addingTimeInterval(120))
                XCTAssertLessThanOrEqual(deadline, Date().addingTimeInterval(121))
            } else {
                XCTAssertNil(result.retryAfter)
            }
        }
    }

    func testRateLimitKeepsLastReadingAndBlocksAllRefreshesThroughReopenUntilExpiry() async throws {
        let folder = try folder()
        let saved = AccountProfile(provider: .muse, label: "Work")
        try ProfileStore(baseDirectory: folder).saveProfiles([saved])
        let store = UsageHistoryStore(baseDirectory: folder)
        var old = UsageSnapshot(accountID: saved.id, provider: saved.provider,
                                windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 37)])
        old.sourceFingerprint = saved.authSource.readingFingerprint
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
            XCTAssertEqual(engine.dashboardReadings[first.id]?.retryAfter, one.snapshot.retryAfter)
            XCTAssertNil(engine.dashboardReadings[first.id]?.currentWindow())
            XCTAssertFalse(engine.isRefreshing)
        }
        let calls = await probe.calls
        XCTAssertEqual(calls, [first.id, sibling.id])
        XCTAssertNil(engine.snapshots[first.id])
        XCTAssertNil(try UsageHistoryStore(baseDirectory: folder).readCachedSnapshots()[first.id])
        XCTAssertNotNil(engine.snapshots[sibling.id]?.retryAfter)
        XCTAssertNil(open(folder, probe: probe).dashboardReadings[first.id])
    }

    func testRefreshQueuedDuringRateLimitedEditPreservesSavedQuota() async throws {
        try await checkRejectedEdit(queueBeforeRejection: true)
    }

    func testRefreshAfterRateLimitedEditPreservesSavedQuota() async throws {
        try await checkRejectedEdit(queueBeforeRejection: false)
    }

    private func checkRejectedEdit(queueBeforeRejection: Bool) async throws {
        let folder = try folder()
        let saved = AccountProfile(provider: .grok, label: "Work", accountIdentifier: "work@example.org",
                                   authSource: .manualToken(keychainAccount: "account-grok-\(UUID())"))
        try ProfileStore(baseDirectory: folder).saveProfiles([saved])
        let store = UsageHistoryStore(baseDirectory: folder)
        let old = UsageSnapshot(accountID: saved.id, provider: saved.provider, accountEmail: saved.accountIdentifier,
                                windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 18)],
                                fetchedAt: Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970)))
        XCTAssertTrue(store.saveCachedSnapshots([saved.id: old]))
        let cache = folder.appendingPathComponent("snapshot_cache.json")
        let before = try Data(contentsOf: cache)
        let probe = GatedDraftProbe()
        let engine = open(folder, probe: probe)
        let connection = AccountConnection(engine: engine, storage: .init(
            write: { _, _ in XCTFail("Rejected draft wrote credentials"); return false },
            remove: { _ in XCTFail("Rejected draft removed credentials"); return false }))
        let edit = Task {
            try await connection.save(saved, replacing: saved,
                                      credential: .manualToken(id: saved.id, provider: saved.provider, token: "fixture"))
        }
        await fulfillment(of: [probe.started], timeout: 3)
        let gate = try XCTUnwrap(probe.gate)
        var refresh: Task<Void, Never>?
        if queueBeforeRejection {
            refresh = Task { await engine.refreshAll() }
            let timeout = ContinuousClock.now + .seconds(3)
            while !engine.isRefreshing && ContinuousClock.now < timeout { await Task.yield() }
            XCTAssertTrue(engine.isRefreshing, "Refresh never queued behind the draft")
        }
        gate.resume()
        do {
            _ = try await edit.value
            XCTFail("Rate-limited draft was saved")
        } catch let error as AccountConnection.Failure {
            XCTAssertTrue(error.message.contains("limiting requests"))
        }
        if let refresh { await refresh.value } else { await engine.refreshAll() }
        XCTAssertFalse(engine.isRefreshing)
        XCTAssertEqual(probe.calls, 1)
        XCTAssertEqual(engine.snapshots[saved.id], old)
        var visible = old
        visible.retryAfter = probe.deadline
        XCTAssertEqual(engine.dashboardReadings[saved.id], visible)
        XCTAssertEqual(engine.menuBarSummary.usedPercent, 18)
        engine.stop()
        XCTAssertEqual(try Data(contentsOf: cache), before)
        let reopened = open(folder, probe: probe)
        XCTAssertEqual(reopened.profiles, [saved])
        XCTAssertEqual(reopened.dashboardReadings[saved.id], old)
        XCTAssertEqual(reopened.menuBarSummary.usedPercent, 18)
        XCTAssertNil(reopened.history[saved.id])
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
            for (selector, bound) in [("B", true), ("a", true), ("A", true), ("B", false), ("a", false), ("A", false)] {
                let folder = try folder()
                let work = AccountProfile(provider: .antigravity, label: "Work", accountIdentifier: "A",
                                          authSource: .customDirectory(path: folder.path), isPinnedToMenuBar: true)
                try ProfileStore(baseDirectory: folder).saveProfiles([work])
                var reading = try XCTUnwrap(AntigravityProbe.parseFetchAvailableModelsResponse(
                    data: fixture, accountID: work.id, email: selector))
                if bound { reading.sourceFingerprint = work.authSource.readingFingerprint }
                let store = UsageHistoryStore(baseDirectory: folder)
                if legacy {
                    let encoder = JSONEncoder()
                    encoder.dateEncodingStrategy = .iso8601
                    try encoder.encode([reading]).write(to: folder.appendingPathComponent("snapshot_cache.json"))
                } else {
                    XCTAssertTrue(store.saveCachedSnapshots([work.id: reading]))
                }
                var sample = UsageSample(timestamp: .now, primaryUsedPercent: 91, paceZone: .warning)
                if bound {
                    sample.seriesSource = work.authSource.readingFingerprint
                    sample.seriesIdentity = work.readingIdentity
                }
                XCTAssertTrue(store.saveHistory([work.id: [sample]]))
                let probe = AntigravityProbe(defaultFile: folder.path) { _, _ in XCTFail("Unexpected secret read"); return nil }
                let engine = open(folder, probe: probe)
                let matches = bound && selector == "A"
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

extension ProviderRetryTests {
    func testSecondDraftWaitKeepsFirstExpiredCardActionableUntilRealRefresh() async throws {
        struct BriefPause: ProviderProbe {
            let kind = ProviderKind.codex
            func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
                UsageRequest.rateLimited(profile: profile, source: "Fixture", until: Date().addingTimeInterval(0.1))
            }
        }
        let folder = try folder()
        let one = AccountProfile(provider: .codex, label: "First")
        let two = AccountProfile(provider: .codex, label: "Second", sortOrder: 1)
        try ProfileStore(baseDirectory: folder).saveProfiles([one, two])
        let engine = open(folder, probe: BriefPause())
        let first = await engine.verifyDraft(one)
        let deadline = try XCTUnwrap(first.snapshot.retryAfter)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertLessThanOrEqual(deadline, Date())
        let second = await engine.verifyDraft(two)
        XCTAssertEqual(engine.dashboardReadings[one.id]?.retryAfter, deadline)
        XCTAssertEqual(engine.dashboardReadings[two.id]?.retryAfter, second.snapshot.retryAfter)
        XCTAssertTrue(engine.snapshots.isEmpty)
        XCTAssertFalse(engine.isRefreshing)
        await engine.refreshAccount(one)
        XCTAssertEqual(engine.dashboardReadings[one.id]?.retryAfter, engine.snapshots[one.id]?.retryAfter)
        XCTAssertNotEqual(engine.snapshots[one.id]?.retryAfter, deadline)
    }

    func testRecheckingAServiceOutageDoesNotInventRateLimiting() async throws {
        let folder = try folder()
        let account = AccountProfile(provider: .muse, label: "Work")
        try ProfileStore(baseDirectory: folder).saveProfiles([account])
        let probe = LimitedProbe(host: "wait.invalid")
        let engine = open(folder, probe: probe)
        let transport = session()
        defer { transport.invalidateAndCancel() }
        await ProbeUtilities.$scopedSession.withValue(transport) {
            let first = await engine.verifyDraft(account)
            XCTAssertTrue(first.summary.contains("temporarily unavailable"))
            let second = await engine.verifyAccount(account)
            let again = await engine.verifyDraft(account)
            for result in [second, again] {
                XCTAssertFalse(result.summary.contains("limiting requests"))
                XCTAssertTrue(result.summary.contains("Try again after"))
                XCTAssertEqual(result.snapshot.retryAfter, first.snapshot.retryAfter)
            }
        }
        let calls = await probe.calls
        XCTAssertEqual(calls, [account.id])
    }
}
