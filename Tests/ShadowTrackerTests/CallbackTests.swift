import Foundation
import XCTest
@testable import ShadowTrackerCore

final class CallbackTests: XCTestCase {
    func testUnrelatedTabDoesNotEndSignInAndEarlyCallbackIsRetained() async throws {
        let server = try await LoopbackCallbackServer.start(expectedState: "correct")
        defer { server.cancel() }
        let callback = "http://127.0.0.1:\(server.port)/callback?"
        for query in ["state=other&error=denied", "state=correct&state=other&code=x",
                      "state=correct&code=a&code=b", "state=correct&code=x&error=denied",
                      "state=correct&code=", "state=correct&error=", "state=correct&error",
                      "state=correct&error=%20", "state=correct&code=%20"] {
            let url = try XCTUnwrap(URL(string: callback + query))
            let (_, response) = try await URLSession.shared.data(from: url)
            XCTAssertEqual((response as? HTTPURLResponse)?.statusCode, 400)
        }
        let url = try XCTUnwrap(URL(string: callback + "code=early&state=correct"))
        let (_, response) = try await URLSession.shared.data(from: url)
        XCTAssertEqual((response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Cache-Control"), "no-store")
        let code = try await server.waitForCode(timeout: 2)
        XCTAssertEqual(code, "early")
    }

    func testDenialDoesNotEchoProviderText() async throws {
        let server = try await LoopbackCallbackServer.start(expectedState: "expected")
        let url = try XCTUnwrap(URL(string: "http://127.0.0.1:\(server.port)/callback?state=expected&error=denied&error_description=private-text"))
        let (data, _) = try await URLSession.shared.data(from: url)
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("private-text"))
        do {
            _ = try await server.waitForCode(timeout: 1)
            XCTFail("Expected a denial")
        } catch LoopbackCallbackServer.CallbackError.authorizationDenied(let message) {
            XCTAssertFalse(message.contains("private-text"))
        }
    }

    func testTimeoutAndExplicitCancellation() async throws {
        let first = try await LoopbackCallbackServer.start(expectedState: "first")
        do {
            _ = try await first.waitForCode(timeout: 0.02)
            XCTFail("Expected timeout")
        } catch LoopbackCallbackServer.CallbackError.timedOut {}
        let second = try await LoopbackCallbackServer.start(expectedState: "second")
        second.cancel()
        do {
            _ = try await second.waitForCode(timeout: 1)
            XCTFail("Expected cancellation")
        } catch LoopbackCallbackServer.CallbackError.cancelled {}
    }
}
