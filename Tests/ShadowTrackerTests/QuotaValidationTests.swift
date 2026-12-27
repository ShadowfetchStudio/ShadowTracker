import Foundation
import XCTest
@testable import ShadowTrackerCore

private final class QuotaFixtureTransport: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        let data: Data
        if request.value(forHTTPHeaderField: "Authorization") == "Bearer invalid-usage" {
            data = Data(#"""
            {"rate_limit":{"primary_window":{"used_percent":-1}},
             "weekly":{"used_percent":-1},
             "models":{"gemini":{"quotaInfo":{"remainingFraction":1.5}}},
             "subs_usage":{"window":{"used_percent":500}}}
            """#.utf8)
        } else {
            data = Data(#"{"models":{"gemini":{"quotaInfo":{"remainingFraction":0.75}}}}"#.utf8)
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

final class QuotaValidationTests: XCTestCase {
    private let id = UUID()
    private let invalid = ["-1", "100.01", "500", "true", "null", #""bad""#, #""NaN""#, #""Infinity""#]

    private func data(_ json: String) -> Data { Data(json.utf8) }

    func testOnlyNonnegativeBalancesAndExplicitUnlimitedFlagsCanVerifyCredits() throws {
        for payload in [#"{"balance":-1}"#, #"{"balance":false}"#, #"{"unlimited":1}"#, #"{"unlimited":"true"}"#] {
            let json = #"{"credits":\#(payload)}"#
            XCTAssertNil(CodexProbe.parseWhamUsageResponse(data: data(json), accountID: id))
        }
        let zero = data(#"{"credits":{"balance":0,"unlimited":false}}"#)
        let balance = try XCTUnwrap(CodexProbe.parseWhamUsageResponse(data: zero, accountID: id))
        XCTAssertEqual(balance.credits?.remainingUSD, 0)
        XCTAssertEqual(balance.credits?.unlimited, false)
        XCTAssertTrue(balance.hasCurrentUsage())
        let flag = data(#"{"credits":{"unlimited":true}}"#)
        let unlimited = try XCTUnwrap(CodexProbe.parseWhamUsageResponse(data: flag, accountID: id))
        XCTAssertEqual(unlimited.credits?.unlimited, true)
        XCTAssertTrue(unlimited.hasCurrentUsage())
        let legacy = data(#"{"extra_usage":{"is_enabled":true,"used_credits":-1,"monthly_limit":500}}"#)
        XCTAssertNotEqual(ClaudeProbe.parseOAuthUsageResponse(data: legacy, accountID: id)?.hasCurrentUsage(), true)
    }

    @MainActor
    func testInvalidProviderWindowsNeverVerifyDrafts() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("verify-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [QuotaFixtureTransport.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                                        historyStore: UsageHistoryStore(baseDirectory: folder),
                                        deleteToken: { _ in XCTFail("Unexpected credential removal"); return false })
        let now = Int(Date().timeIntervalSince1970)
        let status = #"{"captured_at":\#(now),"rate_limits":{"five_hour":{"used_percentage":-1,"resets_at":\#(now + 3600)}}}"#
        try data(status).write(to: folder.appendingPathComponent(ClaudeProbe.usageFileName))
        await ProbeUtilities.$scopedSession.withValue(session) {
            for kind in ProviderKind.allCases {
                let source: AuthSource = kind == .claude ? .customDirectory(path: folder.path) : .manualToken(keychainAccount: "")
                let profile = AccountProfile(provider: kind, label: "Invalid", authSource: source)
                let draft = ProbeCredentials.manualToken(id: profile.id, provider: kind, token: "invalid-usage")
                let result = await ProbeCredentials.$draft.withValue(kind == .claude ? nil : draft) {
                    await engine.verifyDraft(profile)
                }
                XCTAssertFalse(result.isVerified, "\(kind)")
                XCTAssertTrue(result.snapshot.windows.isEmpty, "\(kind)")
                if kind != .claude {
                    guard case .error = result.snapshot.state else { return XCTFail("Unexpected parser result for \(kind)") }
                }
            }
        }
        XCTAssertTrue(engine.profiles.isEmpty)
        XCTAssertTrue(engine.snapshots.isEmpty)
    }

    func testCodexValidatesPrimarySecondaryAndAdditionalBeforeClamping() {
        for value in invalid {
            let limits = #"{"primary_window":{"used_percent":\#(value)},"secondary_window":{"used_percent":\#(value)}}"#
            let json = #"{"rate_limit":\#(limits),"additional_rate_limits":[{"rate_limit":\#(limits)}]}"#
            XCTAssertNil(CodexProbe.parseWhamUsageResponse(data: data(json), accountID: id), value)
        }
        let mixed = #"{"rate_limit":{"primary_window":{"used_percent":-1},"secondary_window":{"used_percent":0}}}"#
        let snapshot = CodexProbe.parseWhamUsageResponse(data: data(mixed), accountID: id)
        XCTAssertEqual(snapshot?.windows.map(\.usedPercent), [0])
        XCTAssertEqual(snapshot?.primaryWindow?.id, "codex-weekly")
    }

    func testClaudeBothFormatsRejectImpossibleUsage() {
        for value in invalid {
            let legacy = #"{"five_hour":{"utilization":\#(value)}}"#
            XCTAssertNil(ClaudeProbe.parseOAuthUsageResponse(data: data(legacy), accountID: id), value)
            let status = #"{"captured_at":1700000000,"rate_limits":{"seven_day":{"used_percentage":\#(value),"resets_at":1700000100}}}"#
            XCTAssertNil(ClaudeProbe.parseStatusLine(data: data(status), accountID: id,
                                                    now: Date(timeIntervalSince1970: 1_700_000_010)), value)
        }
    }

    func testAntigravityBoundsFractionsBeforeChoosingTheMinimumForEachPool() {
        for value in invalid + ["1.5", "1.0001"] {
            let item = #"{"quotaInfo":{"remainingFraction":\#(value)}}"#
            let json = #"{"models":{"gemini":\#(item),"claude":\#(item)}}"#
            XCTAssertNil(AntigravityProbe.parseFetchAvailableModelsResponse(data: data(json), accountID: id), value)
        }
        let mixed = #"""
        {"models":{"gemini-a":{"quotaInfo":{"remainingFraction":-0.1}},
                   "gemini-b":{"quotaInfo":{"remainingFraction":1}},
                   "claude":{"quotaInfo":{"remainingFraction":0}}}}
        """#
        let snapshot = AntigravityProbe.parseFetchAvailableModelsResponse(data: data(mixed), accountID: id)
        XCTAssertEqual(snapshot?.windows.map(\.usedPercent), [0, 100])
    }

    func testGrokAndMuseRejectMalformedPercentEvenWithFallbackCounts() {
        for value in invalid {
            let grok = #"{"weekly":{"used_percent":\#(value),"used":1,"limit":5}}"#
            XCTAssertNil(GrokProbe.parseBillingResponse(data: data(grok), accountID: id), value)
            let web = #"{"subs_usage":{"window":{"used_percent":\#(value)},"weekly":{"used_percent":\#(value)}}}"#
            XCTAssertNil(MuseProbe.parseMuseKeyResponse(data: data(web), accountID: id), value)
            for key in ["usedPercent", "used_percent", "utilization", "remainingPercent", "remaining_percent"] {
                let cli = #"{"fiveHour":{"\#(key)":\#(value),"used":1,"limit":5},"contributorMode":false}"#
                XCTAssertNil(MuseProbe.parseMuseUsageJSON(data: data(cli), accountID: id), "\(key) = \(value)")
            }
        }
    }

    func testGrokAndMuseValidateCountsBeforeComputingPercentageOrCredits() {
        for (used, limit) in [("-1","100"), ("101","100"), ("0","0"), ("0","-1"),
                              ("true","2"), ("1",#""bad""#), ("1e300","1e-200")] {
            let weekly = #"{"weekly":{"used":\#(used),"limit":\#(limit)}}"#
            let monthly = #"{"monthly_used_cents":{"val":\#(used)},"monthly_limit_cents":{"val":\#(limit)}}"#
            XCTAssertNil(GrokProbe.parseBillingResponse(data: data(weekly), accountID: id), weekly)
            XCTAssertNil(GrokProbe.parseBillingResponse(data: data(monthly), accountID: id), monthly)
            XCTAssertNil(MuseProbe.parseMuseUsageJSON(data: data(weekly), accountID: id), weekly)
        }
        let valid = data(#"{"weekly":{"used":200,"limit":200},"monthly_used_cents":0,"monthly_limit_cents":500}"#)
        XCTAssertEqual(GrokProbe.parseBillingResponse(data: valid, accountID: id)?.windows.map(\.usedPercent), [100, 0])
        XCTAssertEqual(MuseProbe.parseMuseUsageJSON(data: valid, accountID: id)?.primaryWindow?.usedPercent, 100)
        let remaining = data(#"{"weekly":{"remainingPercent":100}}"#)
        XCTAssertEqual(MuseProbe.parseMuseUsageJSON(data: remaining, accountID: id)?.primaryWindow?.usedPercent, 0)
    }

    @MainActor
    func testAntigravityIDOnlyArrayRemainsBoundAfterRestartAndAccountReplacement() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("quota-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("credentials.json")
        let probe = AntigravityProbe(defaultFile: file.path) { _, _ in XCTFail("Unexpected Keychain read"); return nil }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [QuotaFixtureTransport.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        func open() -> UsageMonitorEngine {
            UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                               historyStore: UsageHistoryStore(baseDirectory: folder), probes: [.antigravity: probe],
                               deleteToken: { _ in XCTFail("Unexpected credential removal"); return false })
        }
        try data(#"{"accounts":[{"id":"A","access_token":"fixture"}]}"#).write(to: file)
        try await ProbeUtilities.$scopedSession.withValue(session) {
            let engine = open()
            let connection = AccountConnection(engine: engine, storage: .init(
                write: { _, _ in XCTFail("Unexpected credential write"); return false },
                remove: { _ in XCTFail("Unexpected credential removal"); return false }))
            let draft = AccountProfile(provider: .antigravity, label: "Fixture", authSource: .customDirectory(path: folder.path))
            let saved = try await connection.save(draft, replacing: nil)
            XCTAssertEqual(saved.accountIdentifier, "A")
            let reopened = open()
            XCTAssertEqual(reopened.profiles.first?.accountIdentifier, "A")
            try data(#"{"accounts":[{"id":"B","access_token":"replacement"}]}"#).write(to: file)
            await reopened.refreshAll()
            guard case .authRequired = reopened.snapshots[saved.id]?.state else {
                return XCTFail("The replacement account was accepted")
            }
            XCTAssertNil(reopened.menuBarProfile)
        }
    }
}
