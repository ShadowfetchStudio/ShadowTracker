import Foundation
import XCTest
@testable import ShadowTrackerCore

final class ProviderSafetyTests: XCTestCase {
    func testCockpitRequiresExactUnambiguousIdentity() {
        let probe = AntigravityProbe()
        let array = Data(#"""
        {"accounts":[
          {"id":"first","email":"one@example.org","access_token":"one"},
          {"id":"second","email":"two@example.org","token":{"accessToken":"two"}}
        ]}
        """#.utf8)
        XCTAssertEqual(probe.parseCockpit(data: array, accountKey: "second")?.accessToken, "two")
        XCTAssertEqual(probe.parseCockpit(data: array, accountKey: "TWO@example.org")?.accessToken, "two")
        XCTAssertNil(probe.parseCockpit(data: array, accountKey: "removed"))
        XCTAssertNil(probe.parseCockpit(data: array, accountKey: nil))
        let duplicate = Data(#"{"accounts":[{"id":"x","access_token":"1"},{"id":"x","access_token":"2"}]}"#.utf8)
        XCTAssertNil(probe.parseCockpit(data: duplicate, accountKey: "x"))
        let dict = Data(#"{"one@example.org":{"access_token":"one"}}"#.utf8)
        XCTAssertNil(probe.parseCockpit(data: dict, accountKey: "deleted@example.org"))
        XCTAssertEqual(probe.parseCockpit(data: dict, accountKey: nil)?.accessToken, "one")
        let direct = Data(#"{"access_token":"direct","email":"one@example.org"}"#.utf8)
        XCTAssertNil(probe.parseCockpit(data: direct, accountKey: "another@example.org"))
        XCTAssertEqual(probe.parseCockpit(data: direct, accountKey: "one@example.org")?.accessToken, "direct")
    }

    func testGrokUsesOnlySelectedIssuerOrUniqueEmail() {
        let file = Data(#"""
        {"issuer::client1":{"access_token":"one","email":"one@example.org"},
         "issuer::client2":{"access_token":"two","email":"two@example.org"}}
        """#.utf8)
        let probe = GrokProbe()
        XCTAssertNil(probe.parseAuthData(file))
        XCTAssertNil(probe.parseAuthData(file, key: "missing"))
        XCTAssertEqual(probe.parseAuthData(file, key: "issuer::client2")?.accessToken, "two")
        XCTAssertEqual(probe.parseAuthData(file, email: "ONE@example.org")?.accessToken, "one")
    }

    func testMissingOrUnexpectedQuotaJSONCannotVerifyAnAccount() {
        let id = UUID()
        let empty = Data(#"{"error":"unexpected","models":{}}"#.utf8)
        XCTAssertNil(CodexProbe.parseWhamUsageResponse(data: empty, accountID: id))
        XCTAssertNil(ClaudeProbe.parseOAuthUsageResponse(data: empty, accountID: id))
        XCTAssertNil(GrokProbe.parseBillingResponse(data: empty, accountID: id))
        XCTAssertNil(AntigravityProbe.parseFetchAvailableModelsResponse(data: empty, accountID: id))
        XCTAssertNil(MuseProbe.parseMuseKeyResponse(data: empty, accountID: id))
        XCTAssertNil(MuseProbe.parseMuseUsageJSON(data: empty, accountID: id))
        let bad = Data(#"{"fiveHour":{"usedPercent":"NaN"},"weekly":{"usedPercent":true}}"#.utf8)
        XCTAssertNil(MuseProbe.parseMuseUsageJSON(data: bad, accountID: id))
        XCTAssertNil(ProbeUtilities.doubleValue("Infinity"))
        XCTAssertNil(ProbeUtilities.parseEpochOrISO(1e100))
    }

    func testResetTimeAloneCannotTellUsDuration() throws {
        let file = Data(#"{"models":{"gemini":{"quotaInfo":{"remainingFraction":0.2,"resetTime":"2030-12-23T23:01:00Z"}}}}"#.utf8)
        let snapshot = try XCTUnwrap(AntigravityProbe.parseFetchAvailableModelsResponse(data: file, accountID: UUID()))
        let window = try XCTUnwrap(snapshot.primaryWindow)
        XCTAssertNotNil(window.resetsAt)
        XCTAssertNil(window.windowDurationSeconds)
        XCTAssertNil(window.detail)
        XCTAssertNil(PaceCalculator.assess(window: window).expectedUsedPercent)
    }

    func testInactiveMuseCannotDisplayAnOldQuota() throws {
        let file = Data(#"{"is_subs_active":false,"subs_usage":{"window":{"used_percent":90}}}"#.utf8)
        let snapshot = try XCTUnwrap(MuseProbe.parseMuseKeyResponse(data: file, accountID: UUID()))
        XCTAssertTrue(snapshot.windows.isEmpty)
        guard case .localOnly = snapshot.state else { return XCTFail("Inactive plan counted as live") }
    }

    func testSessionErrorsNeverEchoCredentialsOrOpenExternalApps() {
        let malformed = Data(#"{"refresh_token":"private-value","error":"sensitive"}"#.utf8)
        XCTAssertThrowsError(try OAuthManager.decodeTokenPayload(data: malformed)) { error in
            XCTAssertFalse(error.localizedDescription.contains("private-value"))
            XCTAssertFalse(error.localizedDescription.contains("sensitive"))
        }
        XCTAssertNil(OAuthManager.browserURL("file:///private/tmp"))
        XCTAssertNil(OAuthManager.browserURL("custom://open"))
        XCTAssertNil(OAuthManager.browserURL("https://name@example.org"))
        XCTAssertNotNil(OAuthManager.browserURL("https://example.org/verification"))
        let configuration = ProbeUtilities.session.configuration
        XCTAssertNil(configuration.httpCookieStorage)
        XCTAssertNil(configuration.urlCredentialStorage)
        XCTAssertNil(configuration.urlCache)
    }

    func testDraftScopeIsBoundToProfileProviderAndCredentialType() async {
        var profile = AccountProfile(provider: .codex, label: "Work", authSource: .manualToken(keychainAccount: "unused"))
        ProbeCredentials.$draft.withValue(.manualToken(id: profile.id, provider: .codex, token: "only-this-profile")) {
            XCTAssertEqual(ProbeCredentials.manualToken(for: profile), "only-this-profile")
            var other = profile
            other.id = UUID()
            XCTAssertNil(ProbeCredentials.manualToken(for: other))
            other = profile
            other.provider = .grok
            XCTAssertNil(ProbeCredentials.manualToken(for: other))
        }
        profile.authSource = .webSession(keychainAccount: "unused")
        let payload = WebSessionPayload(accessToken: "fake", provider: .muse)
        let wrong = await ProbeCredentials.$draft.withValue(.webSession(id: profile.id, provider: .codex, payload: payload)) {
            await ProbeCredentials.webSession(for: profile)
        }
        XCTAssertNil(wrong)
        XCTAssertNil(ProbeCredentials.draft)
        XCTAssertNil(ProbeCredentials.bearer(#"{"access_token":"nested"}"#))
        XCTAssertNil(ProbeCredentials.bearer("cookie=value; second=x"))
        XCTAssertNil(ProbeCredentials.bearer("Bearer abc"))
    }

    func testDraftManualTokensReachAllFiveUsageParsersWithoutKeychainOrCLI() async {
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let probes: [any ProviderProbe] = [CodexProbe(), ClaudeProbe(), GrokProbe(), MuseProbe(), AntigravityProbe()]
        for probe in probes {
            let profile = AccountProfile(provider: probe.kind, label: "Test", authSource: .manualToken(keychainAccount: ""))
            let credential = ProbeCredentials.manualToken(id: profile.id, provider: profile.provider, token: "offline-fixture")
            let snapshot = await ProbeUtilities.$scopedSession.withValue(session) {
                await ProbeCredentials.$draft.withValue(credential) {
                    await probe.fetchUsage(for: profile)
                }
            }
            XCTAssertEqual(snapshot.accountID, profile.id)
            XCTAssertEqual(snapshot.state, .ok, "\(probe.kind)")
            XCTAssertEqual(snapshot.primaryWindow?.usedPercent ?? -1, 25, accuracy: 0.01, "\(probe.kind)")
        }
    }

    func testHTTPFailuresDoNotPresentGuessedQuotaOrPromptOnRateLimit() async {
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let profile = AccountProfile(provider: .codex, label: "Test", authSource: .webSession(keychainAccount: ""))
        for status in [401, 403, 429, 500] {
            let payload = WebSessionPayload(accessToken: "status-\(status)", provider: .codex)
            let snapshot = await ProbeUtilities.$scopedSession.withValue(session) {
                await ProbeCredentials.$draft.withValue(.webSession(id: profile.id, provider: .codex, payload: payload)) {
                    await CodexProbe().fetchUsage(for: profile)
                }
            }
            switch (status, snapshot.state) {
            case (401, .authRequired), (403, .authRequired), (429, .error), (500, .error): break
            default: XCTFail("Unexpected state for HTTP \(status)")
            }
            XCTAssertTrue(snapshot.windows.isEmpty)
            XCTAssertFalse(snapshot.state.statusMessage?.contains("private-error") ?? true)
        }
    }

    func testAntigravityAutoDetectRechecksTheSameKeychainIdentity() async {
        let probe = AntigravityProbe(defaultFile: "/nonexistent-\(UUID())") { service, account in
            guard service == "gemini", account == "antigravity" else { return nil }
            return #"{"email":"fixture@example.org","accessToken":"offline-fixture"}"#
        }
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        await ProbeUtilities.$scopedSession.withValue(session) {
            var profile = AccountProfile(provider: .antigravity, label: "Default")
            let first = await probe.fetchUsage(for: profile)
            XCTAssertEqual(first.accountEmail, "fixture@example.org")
            profile.accountIdentifier = first.accountEmail
            let refreshed = await probe.fetchUsage(for: profile)
            XCTAssertEqual(refreshed.state, .ok)
            profile.accountIdentifier = "other@example.org"
            let wrong = await probe.fetchUsage(for: profile)
            XCTAssertTrue(wrong.windows.isEmpty)
            guard case .authRequired = wrong.state else { return XCTFail("Different Keychain identity was reused") }
        }
    }

    func testLegacyCredentialFilesRequireSelectedIdentity() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("shadowtracker-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: file) }
        try Data(#"{"access_token":"offline-fixture","email":"one@example.org"}"#.utf8).write(to: file)
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let probes: [any ProviderProbe] = [CodexProbe(), ClaudeProbe(), GrokProbe(), AntigravityProbe()]
        await ProbeUtilities.$scopedSession.withValue(session) {
            for probe in probes {
                var profile = AccountProfile(provider: probe.kind, label: "Legacy")
                for key in ["", "one@example.org", "other@example.org"] {
                    profile.authSource = .multiAccountFile(path: file.path, accountKey: key)
                    let result = await probe.fetchUsage(for: profile)
                    XCTAssertEqual(result.state == .ok, key != "other@example.org", "\(probe.kind) key \(key)")
                }
            }
        }
    }

    func testLegacyClaudeUsesSelectedOrganizationAndGrokRequiresBearer() async {
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let probes: [any ProviderProbe] = [ClaudeProbe(), GrokProbe()]
        await ProbeUtilities.$scopedSession.withValue(session) {
            for probe in probes {
                let profile = AccountProfile(provider: probe.kind, label: "Legacy", authSource: .webSession(keychainAccount: ""))
                let payload = WebSessionPayload(cookieHeader: "session=offline-fixture", organizationID: UUID().uuidString)
                let result = await ProbeCredentials.$draft.withValue(.webSession(id: profile.id, provider: profile.provider, payload: payload)) {
                    await probe.fetchUsage(for: profile)
                }
                if probe.kind == .claude {
                    XCTAssertEqual(result.state, .ok)
                    XCTAssertEqual(result.sourceLabel, "Claude Web")
                } else {
                    guard case .authRequired = result.state else { return XCTFail("Cookie reused as bearer") }
                }
            }
        }
    }

    func testChangedEmailDoesNotMixTwoUsersQuota() {
        let profile = AccountProfile(provider: .codex, label: "Work", accountIdentifier: "first@example.org")
        let snapshot = UsageSnapshot(accountID: profile.id, provider: .codex, accountEmail: "second@example.org",
                                     windows: [.init(id: "test", title: "Test", usedPercent: 20)])
        let checked = UsageRequest.checkingIdentity(snapshot, for: profile)
        XCTAssertNil(checked.accountEmail)
        XCTAssertTrue(checked.windows.isEmpty)
        guard case .authRequired = checked.state else { return XCTFail("Mixed identities") }
    }

    func testCLIRespectsExplicitPathDrainsBothPipesAndCancels() async throws {
        XCTAssertNil(ProbeUtilities.findExecutable(named: "true", customPath: "/missing/\(UUID())"))
        let output = await ProbeUtilities.runProcess(
            executablePath: "/bin/sh",
            arguments: ["-c", "printf '%180000s' x; printf '%180000s' y >&2"],
            timeoutSeconds: 3
        )
        XCTAssertEqual(output?.exitCode, 0)
        XCTAssertEqual(output?.stdout.count, 180_000)
        XCTAssertEqual(output?.stderr.count, 180_000)
        let timeout = await ProbeUtilities.runProcess(executablePath: "/bin/sleep", arguments: ["5"], timeoutSeconds: 0.1)
        XCTAssertNil(timeout)
        let task = Task { await ProbeUtilities.runProcess(executablePath: "/bin/sleep", arguments: ["5"]) }
        try await Task.sleep(nanoseconds: 50_000_000)
        task.cancel()
        let result = await task.value
        XCTAssertNil(result)
    }

    private func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FixtureProtocol.self]
        return URLSession(configuration: configuration)
    }
}

/// Every request is intercepted before reaching a network. No shared global fixture state.
private final class FixtureProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let auth = request.value(forHTTPHeaderField: "Authorization") ?? ""
        let cookie = request.value(forHTTPHeaderField: "Cookie")
        let legacy = request.url?.host == "claude.ai" && request.url?.path.hasSuffix("/usage") == true
            && cookie == "session=offline-fixture" && auth.isEmpty
        let status = auth == "Bearer offline-fixture" || legacy ? 200 : Int(auth.split(separator: "-").last ?? "") ?? 401
        let data: String
        if status != 200 { data = #"{"error":"private-error"}"# }
        else {
            switch request.url?.host {
            case "chatgpt.com": data = #"{"rate_limit":{"primary_window":{"used_percent":25}}}"#
            case "api.anthropic.com", "claude.ai": data = #"{"five_hour":{"utilization":25}}"#
            case "daily-cloudcode-pa.googleapis.com": data = #"{"models":{"gemini":{"quotaInfo":{"remainingFraction":0.75}}}}"#
            case "api.meta.ai": data = #"{"subs_usage":{"weekly":{"used_percent":25}}}"#
            case "cli-chat-proxy.grok.com": data = #"{"weekly":{"used_percent":25}}"#
            case "grok.com": data = #"{"remaining_resets":2}"#
            default: data = "{}"
            }
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(data.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
