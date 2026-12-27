import Foundation
import XCTest
@testable import ShadowTrackerCore

final class ProviderSafetyStatusLineTests: XCTestCase {
    func testStatusLinePreservesObservationTimeAcrossPollsAndExpires() throws {
        let data = Data(#"""
        {"captured_at":1700000000, "rate_limits":{
            "five_hour":{"used_percentage":56.5,"resets_at":1700000100},
            "seven_day":{"used_percentage":7,"resets_at":1700300000}
        }}
        """#.utf8)
        let id = UUID()
        let capture = Date(timeIntervalSince1970: 1_700_000_000)
        func read(after seconds: TimeInterval) throws -> UsageSnapshot {
            try XCTUnwrap(ClaudeProbe.parseStatusLine(data: data, accountID: id, now: capture.addingTimeInterval(seconds)))
        }
        let first = try read(after: 10)
        XCTAssertEqual(first.accountID, id)
        XCTAssertEqual(first.fetchedAt, capture)
        XCTAssertEqual(first.sourceLabel, "Claude Code status line")
        XCTAssertEqual(first.currentWindow(now: capture.addingTimeInterval(10))?.usedPercent, 56.5)
        let later = try read(after: 120)
        XCTAssertEqual(later.fetchedAt, capture)
        XCTAssertEqual(later.currentWindow(now: capture.addingTimeInterval(120))?.usedPercent, 7)
        let stale = try read(after: 3600)
        XCTAssertEqual(stale.fetchedAt, capture)
        XCTAssertNil(stale.currentWindow(now: capture.addingTimeInterval(3600)))
        guard case .localOnly = stale.state else { return XCTFail("Stale data marked as current") }
    }

    func testClaudeIgnoresMalformedOrMissingWindows() throws {
        let id = UUID()
        let now = Date(timeIntervalSince1970: 1_700_000_010)
        func parse(_ json: String) -> UsageSnapshot? {
            ClaudeProbe.parseStatusLine(data: Data(json.utf8), accountID: id, now: now)
        }
        XCTAssertNil(parse(#"{"rate_limits":{}}"#))
        XCTAssertNil(parse(#"{"captured_at":1700000200,"rate_limits":{"five_hour":{"used_percentage":5,"resets_at":1700000300}}}"#))
        for value in ["null", "true", "101", "-1", #""56""#] {
            XCTAssertNil(parse(#"{"captured_at":1700000000,"rate_limits":{"five_hour":{"used_percentage":\#(value),"resets_at":1700000300}}}"#))
        }
        let single = try XCTUnwrap(parse(#"{"captured_at":1700000000,"rate_limits":{"five_hour":null,"seven_day":{"used_percentage":0,"resets_at":1700300000}}}"#))
        XCTAssertEqual(single.windows.map(\.id), ["claude-7d"])
        XCTAssertEqual(single.state, .ok)
    }

    func testClaudeRejectsBrowserAndAllLegacyCredentialSources() async throws {
        let probe = ClaudeProbe()
        let sources: [AuthSource] = [
            .keychain(service: "fixture", account: nil), .manualToken(keychainAccount: "fixture"),
            .webSession(keychainAccount: "fixture"), .multiAccountFile(path: "/missing", accountKey: "fixture"),
            .cliProfile(executablePath: "/missing", environment: [:])
        ]
        for source in sources {
            let profile = AccountProfile(provider: .claude, label: "Legacy", authSource: source)
            let result = await probe.fetchUsage(for: profile)
            XCTAssertTrue(result.windows.isEmpty)
            guard case .authRequired(let message) = result.state else { return XCTFail("Accepted a credential") }
            XCTAssertTrue(message.contains("Edit"))
        }

        do {
            _ = try await OAuthManager.signIn(provider: .claude) { _ in XCTFail("Started login") }
            XCTFail("Claude sign-in should be unavailable")
        } catch OAuthFlowError.unsupported { }
        let old = WebSessionPayload(refreshToken: "fixture", expiresAt: .distantPast, provider: .claude)
        let unchanged = await OAuthManager.refreshIfNeeded(provider: .claude, payload: old, profileID: UUID())
        XCTAssertEqual(unchanged, old)
    }

    func testHelperPersistsOnlyQuotaFieldsAndPreservesExistingFormatterOutput() async throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent("shadowtracker-status-\(UUID())")
        defer { try? fm.removeItem(at: folder) }
        let file = folder.appendingPathComponent(ClaudeProbe.usageFileName)
        let helper = URL(fileURLWithPath: #filePath).resolvingSymlinksInPath()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Scripts/claude-statusline.py")

        func run(_ json: String, formatter: [String] = []) throws -> String {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = ["python3", "-B", helper.path, "--directory", folder.path] + formatter
            let input = Pipe(), output = Pipe()
            process.standardInput = input
            process.standardOutput = output
            try process.run()
            try input.fileHandleForWriting.write(contentsOf: Data(json.utf8))
            try input.fileHandleForWriting.close()
            let result = try output.fileHandleForReading.readToEnd() ?? Data()
            process.waitUntilExit()
            XCTAssertEqual(process.terminationStatus, 0)
            return String(decoding: result, as: UTF8.self)
        }

        let now = Int(Date().timeIntervalSince1970)
        let raw = #"""
        {"transcript_path":"sensitive","session_id":"private","cost":{"total_cost_usd":23},"rate_limits":{
          "five_hour":{"used_percentage":27.5,"resets_at":\#(now+3600),"other":"secret"},
          "seven_day":{"used_percentage":0,"resets_at":\#(now+36000)},
          "spend_limit":{"used_usd":200}
        }}
        """#
        XCTAssertEqual(try run(raw), "5h 27.5% used · 7d 0% used\n")
        XCTAssertEqual(try run(raw, formatter: ["--", "/bin/cat"]), raw)

        let saved = try Data(contentsOf: file)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: saved) as? [String: Any])
        XCTAssertEqual(Set(object.keys), ["captured_at", "rate_limits"])
        let limits = try XCTUnwrap(object["rate_limits"] as? [String: [String: Double]])
        XCTAssertEqual(Set(limits.keys), ["five_hour", "seven_day"])
        XCTAssertEqual(limits["five_hour"], ["used_percentage": 27.5, "resets_at": Double(now + 3600)])
        let attrs = try fm.attributesOfItem(atPath: file.path)
        XCTAssertEqual(attrs[.posixPermissions] as? Int, 0o600)
        let profile = AccountProfile(provider: .claude, label: "Usage", authSource: .customDirectory(path: folder.path))
        let reading = await ClaudeProbe().fetchUsage(for: profile)
        XCTAssertEqual(reading.currentWindow()?.usedPercent, 27.5)
        XCTAssertEqual(reading.fetchedAt.timeIntervalSince1970, object["captured_at"] as? Double)
        XCTAssertNil(reading.accountEmail)

        _ = try run(#"{"rate_limits":{"five_hour":{"used_percentage":true,"resets_at":3000000000}}}"#)
        XCTAssertEqual(try Data(contentsOf: file), saved)
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: folder.path), [ClaudeProbe.usageFileName])
        let link = folder.appendingPathComponent("linked")
        try fm.createDirectory(at: link, withIntermediateDirectories: false)
        try fm.createSymbolicLink(at: link.appendingPathComponent(ClaudeProbe.usageFileName), withDestinationURL: file)
        let linked = AccountProfile(provider: .claude, label: "Invalid", authSource: .customDirectory(path: link.path))
        let rejected = await ClaudeProbe().fetchUsage(for: linked)
        XCTAssertTrue(rejected.windows.isEmpty)
    }
}
