import Foundation
import XCTest
@testable import ShadowTrackerCore

final class ProviderParsingTests: XCTestCase {
    func testCodexWhamUsageParsing() {
        let json = """
        {
          "plan_type": "pro",
          "email": "work@studio.dev",
          "rate_limit": {
            "primary_window": {
              "used_percent": 42,
              "limit_window_seconds": 18000,
              "reset_after_seconds": 7200
            },
            "secondary_window": {
              "used_percent": 27.5,
              "limit_window_seconds": 604800,
              "reset_after_seconds": 259200
            }
          },
          "credits": {
            "balance": 35.5,
            "unlimited": false
          }
        }
        """
        let id = UUID()
        let snapshot = CodexProbe.parseWhamUsageResponse(data: Data(json.utf8), accountID: id)
        XCTAssertNotNil(snapshot)
        XCTAssertEqual(snapshot?.planName, "Pro")
        XCTAssertEqual(snapshot?.accountEmail, "work@studio.dev")
        XCTAssertEqual(snapshot?.windows.count, 2)
        XCTAssertEqual(snapshot?.windows[0].usedPercent, 42)
        XCTAssertEqual(snapshot?.windows[1].usedPercent, 27.5)
        XCTAssertEqual(snapshot?.credits?.remainingUSD, 35.5)
    }

    func testClaudeOAuthUsageParsing() {
        let json = """
        {
          "five_hour": { "utilization": 68.0, "resets_at": "2026-12-24T18:00:00Z" },
          "seven_day": { "utilization": 51.2, "resets_at": "2026-12-28T00:00:00Z" },
          "extra_usage": { "is_enabled": true, "used_credits": 1250, "monthly_limit": 5000 }
        }
        """
        let id = UUID()
        let snapshot = ClaudeProbe.parseOAuthUsageResponse(data: Data(json.utf8), accountID: id, fallbackPlan: "Max")
        XCTAssertNotNil(snapshot)
        XCTAssertEqual(snapshot?.planName, "Max")
        XCTAssertEqual(snapshot?.windows.count, 2)
        XCTAssertEqual(snapshot?.windows[0].usedPercent, 68.0)
        XCTAssertEqual(snapshot?.credits?.usedUSD, 12.50)
        XCTAssertEqual(snapshot?.credits?.limitUSD, 50.00)
    }

    func testAntigravitySharedPoolsParsing() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let resetISO = ISO8601DateFormatter().string(from: now.addingTimeInterval(3 * 3600))
        let json = """
        {
          "models": {
            "gemini-2.5-pro": { "quotaInfo": { "remainingFraction": 0.72, "resetTime": "\(resetISO)" } },
            "gemini-2.5-flash": { "quotaInfo": { "remainingFraction": 0.72, "resetTime": "\(resetISO)" } },
            "claude-sonnet-4": { "quotaInfo": { "remainingFraction": 0.40, "resetTime": "\(resetISO)" } },
            "tab_autocomplete": { "quotaInfo": { "remainingFraction": 0.05, "resetTime": "\(resetISO)" } }
          }
        }
        """
        let id = UUID()
        let snapshot = AntigravityProbe.parseFetchAvailableModelsResponse(
            data: Data(json.utf8), accountID: id, email: "alex@gmail.com", now: now
        )
        XCTAssertNotNil(snapshot)
        XCTAssertEqual(snapshot?.windows.count, 2)
        let gemini = snapshot?.windows.first { $0.id == "agy-gemini" }
        let claudeGpt = snapshot?.windows.first { $0.id == "agy-claude-gpt" }
        XCTAssertEqual(gemini?.usedPercent ?? -1, 28.0, accuracy: 0.1)
        XCTAssertEqual(claudeGpt?.usedPercent ?? -1, 60.0, accuracy: 0.1)
    }

    func testGrokBillingParsing() {
        let json = """
        {
          "plan": "SuperGrok",
          "weekly": { "used_percent": 39.0, "reset_at": "2026-12-29T00:00:00Z" },
          "monthly_used_cents": { "val": 1800 },
          "monthly_limit_cents": { "val": 5000 }
        }
        """
        let id = UUID()
        let snapshot = GrokProbe.parseBillingResponse(data: Data(json.utf8), accountID: id)
        XCTAssertNotNil(snapshot)
        XCTAssertEqual(snapshot?.planName, "SuperGrok")
        XCTAssertEqual(snapshot?.windows.count, 2)
        XCTAssertEqual(snapshot?.windows[0].usedPercent, 39.0)
        XCTAssertEqual(snapshot?.credits?.usedUSD, 18.0)
        XCTAssertEqual(snapshot?.credits?.limitUSD, 50.0)
    }

    func testMuseCLISchemaV1Parsing() {
        let json = """
        {
          "schemaVersion": 1,
          "tier": "Power",
          "contributorMode": true,
          "fiveHour": { "usedPercent": 31.5, "resetsAt": "2026-12-24T17:30:00Z" },
          "weekly": { "usedPercent": 47.0, "resetsAt": "2026-12-30T00:00:00Z" }
        }
        """
        let id = UUID()
        let snapshot = MuseProbe.parseMuseUsageJSON(data: Data(json.utf8), accountID: id)
        XCTAssertNotNil(snapshot)
        XCTAssertEqual(snapshot?.planName, "Power")
        XCTAssertEqual(snapshot?.windows.count, 2)
        XCTAssertEqual(snapshot?.windows[0].usedPercent, 31.5)
        XCTAssertEqual(snapshot?.credits?.note, "Contributor Mode: On")
    }
}
