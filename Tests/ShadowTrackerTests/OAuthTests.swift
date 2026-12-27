import Foundation
import XCTest
@testable import ShadowTrackerCore

final class OAuthTests: XCTestCase {
    func testPKCEGeneratesValidS256Challenge() {
        let pkce = PKCE.generate()
        XCTAssertGreaterThanOrEqual(pkce.verifier.count, 43)
        XCTAssertEqual(pkce.challenge.count, 43)
        XCTAssertFalse(pkce.verifier.contains("+"))
        XCTAssertFalse(pkce.verifier.contains("/"))
        XCTAssertFalse(pkce.verifier.contains("="))
        XCTAssertFalse(pkce.challenge.contains("="))
    }

    func testProofPreparationFailureStopsBeforeSignInStarts() async throws {
        enum FixtureFailure: Error { case unavailable }
        do {
            _ = try await OAuthManager.signInCodex(makeProof: { throw FixtureFailure.unavailable }) { _ in
                XCTFail("No authorization step should start without a proof")
            }
            XCTFail("A failed proof cannot start login")
        } catch FixtureFailure.unavailable {}
    }

    func testLoopbackCallbackServerCapturesAuthorizationCode() async throws {
        let state = UUID().uuidString
        let server = try await LoopbackCallbackServer.start(expectedState: state, preferredPort: nil, path: "/callback")
        XCTAssertGreaterThan(server.port, 0)

        let waitTask = Task {
            try await server.waitForCode()
        }

        let callbackURL = URL(string: "http://127.0.0.1:\(server.port)/callback?code=test_oauth_code_123&state=\(state)")!
        let (_, response) = try await URLSession.shared.data(from: callbackURL)
        let http = try XCTUnwrap(response as? HTTPURLResponse)
        XCTAssertEqual(http.statusCode, 200)

        let capturedCode = try await waitTask.value
        XCTAssertEqual(capturedCode, "test_oauth_code_123")
    }

    func testMuseKeyHTTPResponseParsing() {
        let json = """
        {
          "is_subs_active": true,
          "subs_tier_name": "Power",
          "user_email": "dev@meta.example",
          "subs_usage": {
            "window": { "used_percent": 35.5, "resets_at": 1798140000 },
            "weekly": { "used_percent": 61.0, "resets_at": 1798600000 }
          }
        }
        """
        let id = UUID()
        let snap = MuseProbe.parseMuseKeyResponse(data: Data(json.utf8), accountID: id)
        XCTAssertNotNil(snap)
        XCTAssertEqual(snap?.planName, "Power")
        XCTAssertEqual(snap?.accountEmail, "dev@meta.example")
        XCTAssertEqual(snap?.windows.count, 2)
        XCTAssertEqual(snap?.windows[0].usedPercent, 35.5)
        XCTAssertEqual(snap?.windows[1].usedPercent, 61.0)
    }
}
