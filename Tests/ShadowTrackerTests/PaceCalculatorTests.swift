import Foundation
import XCTest
@testable import ShadowTrackerCore

final class PaceCalculatorTests: XCTestCase {
    func testEvenPaceHealthyWarningCritical() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        // Halfway through a 5-hour (18,000s) window -> expectedUsedPercent = 50%
        let resetsAt = now.addingTimeInterval(9_000)

        let healthyWindow = QuotaWindow(
            id: "w1", title: "5-Hour", usedPercent: 45, windowDurationSeconds: 18_000, resetsAt: resetsAt
        )
        let healthy = PaceCalculator.assess(window: healthyWindow, now: now)
        XCTAssertEqual(healthy.expectedUsedPercent ?? -1, 50.0, accuracy: 0.1)
        XCTAssertEqual(healthy.zone, .healthy)

        let warningWindow = QuotaWindow(
            id: "w2", title: "5-Hour", usedPercent: 58, windowDurationSeconds: 18_000, resetsAt: resetsAt
        )
        XCTAssertEqual(PaceCalculator.assess(window: warningWindow, now: now).zone, .warning)

        let criticalWindow = QuotaWindow(
            id: "w3", title: "5-Hour", usedPercent: 72, windowDurationSeconds: 18_000, resetsAt: resetsAt
        )
        XCTAssertEqual(PaceCalculator.assess(window: criticalWindow, now: now).zone, .critical)
    }

    func testCountdownFormatting() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertEqual(PaceCalculator.formatResetCountdown(to: now.addingTimeInterval(3 * 86_400 + 7 * 3600), now: now), "3d 7h")
        XCTAssertEqual(PaceCalculator.formatResetCountdown(to: now.addingTimeInterval(2 * 3600 + 15 * 60), now: now), "2h 15m")
        XCTAssertEqual(PaceCalculator.formatResetCountdown(to: now.addingTimeInterval(18 * 60), now: now), "18m")
        XCTAssertEqual(PaceCalculator.formatResetCountdown(to: now.addingTimeInterval(-10), now: now), "Awaiting update")
    }
}
