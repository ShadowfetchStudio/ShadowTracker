import Foundation
import XCTest
@testable import ShadowTrackerCore

final class ProviderSafetyDeviceTests: XCTestCase {
    private final class FakeClock: @unchecked Sendable {
        private let lock = NSLock()
        private var delays: [TimeInterval] = []
        private var polls = 0
        var waits: [TimeInterval] { lock.withLock { delays } }
        var calls: Int { lock.withLock { polls } }
        var now: Date { Date(timeIntervalSince1970: waits.reduce(0, +)) }
        func advance(_ seconds: TimeInterval) { lock.withLock { delays.append(seconds) } }

        func poll() -> (Data, Int) {
            lock.withLock {
                polls += 1
                switch polls {
                case 1: return (Data(#"{"error":"authorization_pending"}"#.utf8), 400)
                case 2, 3: return (Data(#"{"error":"slow_down"}"#.utf8), 400)
                default: return (Data("approved".utf8), 200)
                }
            }
        }
    }

    func testCumulativeDeviceSlowDownAndExpiry() async throws {
        let clock = FakeClock()
        let data = try await OAuthManager.pollDeviceApproval(
            interval: 5, deadline: clock.now.addingTimeInterval(60), now: { clock.now },
            wait: { clock.advance($0) }, request: { clock.poll() }
        )
        XCTAssertEqual(data, Data("approved".utf8))
        XCTAssertEqual(clock.waits, [5, 5, 10, 15])
        XCTAssertEqual(clock.calls, 4)

        let expired = FakeClock()
        do {
            _ = try await OAuthManager.pollDeviceApproval(
                interval: 5, deadline: expired.now.addingTimeInterval(30), now: { expired.now },
                wait: { expired.advance($0) }, request: { expired.poll() }
            )
            XCTFail("An expired approval was accepted")
        } catch OAuthFlowError.expired {}
        XCTAssertEqual(expired.waits, [5, 5, 10])
        XCTAssertEqual(expired.calls, 3)
    }

    func testCancellationDuringDeviceWaitPreventsNextPoll() async throws {
        let clock = FakeClock()
        let attempt = Task {
            try await OAuthManager.pollDeviceApproval(
                interval: 5, deadline: clock.now.addingTimeInterval(60), now: { clock.now },
                wait: { seconds in
                    clock.advance(seconds)
                    withUnsafeCurrentTask { $0?.cancel() }
                },
                request: { clock.poll() }
            )
        }
        do {
            _ = try await attempt.value
            XCTFail("Cancellation did not stop device sign-in")
        } catch is CancellationError {}
        XCTAssertEqual(clock.calls, 0)
    }
}
