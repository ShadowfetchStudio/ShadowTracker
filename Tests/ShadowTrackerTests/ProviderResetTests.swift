import Foundation
import XCTest
@testable import ShadowTrackerCore

final class ProviderResetTests: XCTestCase {
    private let id = UUID()
    private let now = Date(timeIntervalSince1970: 1_704_067_200)
    private let invalid = ["null", "-1", #""bad""#, "true", "1e100", "{}", #""2027-02-30T00:00:00Z""#,
                           #""2027-01-01T00:00:00Zjunk""#]

    private func grok(_ json: String) -> UsageSnapshot? {
        GrokProbe.parseBillingResponse(data: Data(json.utf8), accountID: id, now: now)
    }

    func testGrokDoesNotLoseExpiredMonthlyOrWeeklyResetBehindInvalidFirstField() throws {
        for value in invalid {
            let monthly = #"{"monthly_used_cents":250,"monthly_limit_cents":1000,"billing_cycle_end":\#(value),"reset_at":100}"#
            let weekly = #"{"weekly":{"used_percent":25,"reset_at":\#(value),"resets_at":100}}"#
            for json in [monthly, weekly] {
                let snapshot = try XCTUnwrap(grok(json), json)
                XCTAssertEqual(snapshot.primaryWindow?.resetsAt?.timeIntervalSince1970, 100, json)
                XCTAssertFalse(snapshot.hasCurrentUsage(now: now), json)
                XCTAssertNil(snapshot.visibleCredits(privateMode: false, now: now), json)
            }
        }
    }

    func testGrokDropsOnlyMalformedWindowAndAllowsOmittedDates() throws {
        for value in invalid {
            let cap = #""monthly_used_cents":250,"monthly_limit_cents":1000,"billing_cycle_end":\#(value)"#
            let weekly = #""weekly":{"used_percent":80,"reset_at":\#(value),"resets_at":null}"#
            XCTAssertNil(grok(#"{\#(cap),\#(weekly)}"#))
            let validWeek = try XCTUnwrap(grok(#"{\#(cap),"weekly":{"used_percent":10}}"#))
            XCTAssertEqual(validWeek.windows.map(\.id), ["grok-weekly"])
            XCTAssertNil(validWeek.credits)
            let validMonth = try XCTUnwrap(grok(#"{\#(weekly),"monthly":{"used_cents":200,"limit_cents":800}}"#))
            XCTAssertEqual(validMonth.windows.map(\.id), ["grok-monthly"])
            XCTAssertEqual(validMonth.visibleCredits(privateMode: false, now: now)?.remainingUSD, 6)
        }
        let future = try XCTUnwrap(grok(#"""
        {"monthly":{"used_cents":250,"limit_cents":1000,"billing_cycle_end":null,"reset_at":1704067260000},
         "weekly":{"used_percent":20,"reset_at":"bad","resets_at":"2024-01-01T01:01:00.000+01:00"}}
        """#))
        XCTAssertEqual(future.windows.map(\.resetsAt), [now.addingTimeInterval(60), now.addingTimeInterval(60)])
    }

    func testMuseCLIAndHTTPValidateAllAliasesAndKeepAnUndatedSibling() throws {
        let healthy = #"{"used_percent":23}"#
        let invalid = ["resetsAt", "resets_at", "resetAt", "reset_at"].map { #"{"used_percent":80,"\#($0)":null}"# }
        let expired = #"{"used_percent":90,"resetsAt":null,"resets_at":"bad","resetAt":-1,"reset_at":100}"#
        for window in invalid + [expired] {
            let cli = #"{"fiveHour":\#(window),"weekly":\#(healthy)}"#
            let web = #"{"subs_usage":{"window":\#(window),"weekly":\#(healthy)}}"#
            let snapshots = [
                MuseProbe.parseMuseUsageJSON(data: Data(cli.utf8), accountID: id, now: now),
                MuseProbe.parseMuseKeyResponse(data: Data(web.utf8), accountID: id, now: now)
            ]
            for reading in snapshots {
                let snapshot = try XCTUnwrap(reading)
                XCTAssertEqual(snapshot.windows.count, window == expired ? 2 : 1, window)
                XCTAssertEqual(snapshot.currentWindow(now: now)?.id, "muse-weekly", window)
            }
        }
    }

    func testCodexAbsoluteAndRelativeResetsIncludeAdditionalLimits() throws {
        for value in invalid {
            let broken = #"{"used_percent":80,"reset_at":null,"reset_after_seconds":\#(value)}"#
            let limits = #"{"primary_window":\#(broken),"secondary_window":\#(broken)}"#
            let bad = #"{"rate_limit":\#(limits),"additional_rate_limits":[{"rate_limit":\#(limits)}]}"#
            XCTAssertNil(CodexProbe.parseWhamUsageResponse(data: Data(bad.utf8), accountID: id, now: now), bad)
        }
        let fixture = Data(#"""
        {"rate_limit":{"primary_window":{"used_percent":80,"reset_at":100,"reset_after_seconds":60},
                       "secondary_window":{"used_percent":95,"reset_at":"bad"}},
         "additional_rate_limits":[{"rate_limit":{"primary_window":{"used_percent":9,"reset_at":null,"reset_after_seconds":60}}}]}
        """#.utf8)
        let result = try XCTUnwrap(CodexProbe.parseWhamUsageResponse(data: fixture, accountID: id, now: now))
        XCTAssertEqual(result.windows.map(\.id), ["codex-session", "codex-extra-0"])
        XCTAssertEqual(result.currentWindow(now: now)?.resetsAt, now.addingTimeInterval(60))
    }

    func testISOOnlyReadersDropMalformedWindowsBeforePooling() {
        let models = Data(#"""
        {"models":{"gemini-bad":{"quotaInfo":{"remainingFraction":0.01,"resetTime":"bad"}},
                   "gemini-valid":{"quotaInfo":{"remainingFraction":0.75}},
                   "claude":{"quotaInfo":{"remainingFraction":0.05,"resetTime":null}}}}
        """#.utf8)
        let snapshot = AntigravityProbe.parseFetchAvailableModelsResponse(data: models, accountID: id)
        XCTAssertEqual(snapshot?.windows.map(\.usedPercent), [25])
        let legacy = Data(#"""
        {"five_hour":{"utilization":91,"resets_at":null},"seven_day":{"utilization":23},
         "seven_day_sonnet":{"utilization":77,"resets_at":"2027-01-01T12:00:00Zjunk"}}
        """#.utf8)
        XCTAssertEqual(ClaudeProbe.parseOAuthUsageResponse(data: legacy, accountID: id)?.windows.map(\.usedPercent), [23])
    }

    @MainActor
    func testExpiredGrokFallbackBlocksVerificationHeadlineAndHistory() async throws {
        struct Fixture: ProviderProbe {
            let kind = ProviderKind.grok
            let reading: UsageSnapshot
            func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot { reading }
        }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("reset-\(UUID())")
        let profiles = ProfileStore(baseDirectory: folder)
        let history = UsageHistoryStore(baseDirectory: folder)
        let profile = AccountProfile(provider: .grok, label: "Test")
        try profiles.saveProfiles([profile])
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = #"{"monthly_used_cents":250,"monthly_limit_cents":1000,"billing_cycle_end":null,"reset_at":100}"#
        let reading = try XCTUnwrap(GrokProbe.parseBillingResponse(data: Data(source.utf8), accountID: profile.id))
        XCTAssertFalse(reading.isStale())
        let engine = UsageMonitorEngine(profileStore: profiles, historyStore: history, probes: [.grok: Fixture(reading: reading)],
                                        deleteToken: { _ in XCTFail("Unexpected credential removal"); return false })
        let result = await engine.verifyAccount(profile)
        XCTAssertFalse(result.isVerified)
        XCTAssertNil(engine.menuBarProfile)
        XCTAssertNil(engine.menuBarSummary.label)
        XCTAssertNil(engine.history[profile.id])
        XCTAssertNil(try history.readHistory()[profile.id])
    }
}
