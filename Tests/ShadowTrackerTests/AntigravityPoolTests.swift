import Foundation
import XCTest
@testable import ShadowTrackerCore

final class AntigravityPoolTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_704_067_200)
    private let formatter = ISO8601DateFormatter()
    private typealias Entry = (String, Double, TimeInterval?)

    private func parse(_ entries: [Entry], at offset: TimeInterval = 0) throws -> UsageSnapshot {
        var models: [String: Any] = [:]
        for (model, remaining, delay) in entries {
            var quota: [String: Any] = ["remainingFraction": remaining]
            if let delay { quota["resetTime"] = formatter.string(from: now.addingTimeInterval(delay)) }
            models[model] = ["quotaInfo": quota]
        }
        let data = try JSONSerialization.data(withJSONObject: ["models": models])
        return try XCTUnwrap(AntigravityProbe.parseFetchAvailableModelsResponse(
            data: data, accountID: UUID(), now: now.addingTimeInterval(offset)))
    }

    func testExpiredModelsCannotHideActiveBalancesInEitherPool() throws {
        let snapshot = try parse([("gemini-old", 0.05, -60), ("gemini-new", 0.80, 300),
                                  ("claude", 0, 0), ("gpt", 0.25, 600)])
        XCTAssertEqual(snapshot.windows.map(\.id), ["agy-gemini", "agy-claude-gpt"])
        XCTAssertEqual(snapshot.windows.first?.remainingPercent ?? -1, 80, accuracy: 0.001)
        XCTAssertEqual(snapshot.currentWindow(now: now)?.remainingPercent, 25)
    }

    func testReparseAtResetUsesNextCurrentMember() throws {
        let entries: [Entry] = [("gemini-a", 0, 60), ("gemini-b", 0.75, 120)]
        for (time, balance) in [(59.0, 0.0), (60.0, 75.0), (61.0, 75.0)] {
            let result = try parse(entries, at: time)
            XCTAssertEqual(result.currentWindow(now: now.addingTimeInterval(time))?.remainingPercent, balance)
        }
    }

    func testEqualBalancesChooseEarliestKnownCurrentReset() throws {
        for i in 0..<16 {
            let result = try parse([("gemini-a-\(i)", 0.5, nil), ("gemini-b-\(i)", 0.5, 90),
                                    ("gemini-c-\(i)", 0.5, 30), ("opus-\(i)", 0.5, 30),
                                    ("sonnet-\(i)", 0.5, 60)])
            XCTAssertEqual(result.windows.map(\.resetsAt), Array(repeating: now.addingTimeInterval(30), count: 2))
        }
    }

    func testOmittedResetOutranksExpiredButNotTighterCurrentQuota() throws {
        let result = try parse([("gemini-a", 0.25, nil), ("gemini-b", 0, 0),
                                ("gpt", 0.5, nil), ("claude", 0.25, 20)])
        XCTAssertEqual(result.windows.map(\.remainingPercent), [25, 25])
        XCTAssertEqual(result.windows.map(\.resetsAt), [nil, now.addingTimeInterval(20)])
    }

    func testAllExpiredRetainLastReadingWithoutAnnouncingCurrentUsage() throws {
        let result = try parse([("gemini", 0.5, -1), ("gemini-2", 0.25, -60), ("opus", 0.75, 0)])
        XCTAssertNil(result.currentWindow(now: now))
        XCTAssertEqual(result.windows.map(\.remainingPercent), [25, 75])
    }

    func testSharedResetDoesNotMixPoolsOrIncludeExcludedModels() throws {
        let result = try parse([("gemini", 0.25, 180), ("opus", 0.75, 180), ("chat_gemini", 0, 180),
                                ("tab_gpt", 0, 180), ("other", 0, 180)])
        XCTAssertEqual(result.windows.map(\.remainingPercent), [25, 75])
        XCTAssertEqual(result.windows.map(\.resetsAt), Array(repeating: now.addingTimeInterval(180), count: 2))
    }
}
