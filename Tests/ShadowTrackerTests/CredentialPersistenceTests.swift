import Foundation
import Security
import XCTest
@testable import ShadowTrackerCore

/// Exercises the real save and renewal decisions with in-memory Security statuses and token replies.
final class CredentialPersistenceTests: XCTestCase {
    private static let key = "fixture-account"
    private static let previous = WebSessionPayload(
        accessToken: "original", refreshToken: "fixture-refresh", expiresAt: .distantPast,
        email: "fixture@example.invalid", provider: .codex
    )
    private static let reply = Data(#"{"access_token":"renewed","refresh_token":"rotated","expires_in":3600}"#.utf8)

    private final class Store: @unchecked Sendable {
        private let lock = NSLock()
        private var events: [String] = []
        private var saved: Data?
        private var current: WebSessionPayload? = previous

        var calls: [String] { lock.withLock { events } }
        var committed: Data? { lock.withLock { saved } }
        var session: WebSessionPayload? {
            get { lock.withLock { current } }
            set { lock.withLock { current = newValue } }
        }

        func writes(update: OSStatus = errSecSuccess, add: OSStatus = errSecSuccess,
                    cancelDuringRead: Bool = false) -> KeychainHelper.Writes {
            KeychainHelper.Writes(
                update: { query, attributes in
                    self.record("update", query, attributes, status: update)
                },
                add: { query in
                    self.record("add", query, query, status: add)
                },
                loadSession: { account in
                    XCTAssertEqual(account, key)
                    self.lock.withLock { self.events.append("load") }
                    if cancelDuringRead { withUnsafeCurrentTask { $0?.cancel() } }
                    return self.session
                }
            )
        }

        private func record(_ event: String, _ query: [String: Any], _ values: [String: Any], status: OSStatus) -> OSStatus {
            XCTAssertEqual(query[kSecClass as String] as? String, kSecClassGenericPassword as String)
            XCTAssertEqual(query[kSecAttrService as String] as? String, KeychainHelper.shadowTrackerService)
            XCTAssertEqual(query[kSecAttrAccount as String] as? String, key)
            let data = values[kSecValueData as String] as? Data
            XCTAssertNotNil(data)
            lock.withLock {
                events.append(event)
                if status == errSecSuccess { saved = data }
            }
            return status
        }
    }

    func testSaveAddsOnlyOnMissingItemAndPropagatesRejection() {
        let cases: [(OSStatus, OSStatus, Bool, [String])] = [
            (errSecSuccess, errSecSuccess, true, ["update"]),
            (errSecItemNotFound, errSecSuccess, true, ["update", "add"]),
            (errSecItemNotFound, errSecAuthFailed, false, ["update", "add"]),
            (errSecItemNotFound, errSecDuplicateItem, false, ["update", "add"]),
            (errSecAuthFailed, errSecSuccess, false, ["update"]),
            (errSecInteractionNotAllowed, errSecSuccess, false, ["update"]),
        ]
        for (update, add, expected, calls) in cases {
            let store = Store()
            let result = KeychainHelper.saveToken("fixture", forAccountKey: Self.key,
                                                  using: store.writes(update: update, add: add))
            XCTAssertEqual(result, expected)
            XCTAssertEqual(store.calls, calls)
            XCTAssertEqual(store.committed, expected ? Data("fixture".utf8) : nil)
        }
    }

    private static func renew(_ writes: KeychainHelper.Writes, duringExchange: () -> Void = {}) async -> WebSessionPayload? {
        await OAuthManager.refreshIfNeeded(provider: .codex, payload: previous, keychainAccount: key, writes: writes) {
            _, _ in
            duringExchange()
            return reply
        }
    }

    func testRenewalReturnsOnlyTheCommittedRotation() async throws {
        let store = Store()
        let result = await Self.renew(store.writes())
        XCTAssertEqual(store.calls, ["load", "update"])
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let stored = try decoder.decode(WebSessionPayload.self, from: XCTUnwrap(store.committed))
        XCTAssertEqual(stored.accessToken, "renewed")
        XCTAssertEqual(stored.refreshToken, "rotated")
        XCTAssertEqual(stored.email, Self.previous.email)
        XCTAssertEqual(stored.provider, .codex)
        XCTAssertEqual(result?.accessToken, stored.accessToken)
        XCTAssertEqual(result?.refreshToken, stored.refreshToken)
    }

    func testDeniedOrMissingUpdateDuringRenewalNeverAddsOrActivates() async {
        for status in [errSecAuthFailed, errSecInteractionNotAllowed, errSecItemNotFound] {
            let store = Store()
            let result = await Self.renew(store.writes(update: status))
            XCTAssertNil(result)
            XCTAssertEqual(store.calls, ["load", "update"])
            XCTAssertNil(store.committed)
        }
    }

    func testRemovalOrReplacementBeforeLateReplyPreventsAnyWrite() async {
        let replacement = WebSessionPayload(accessToken: "replacement", provider: .codex)
        for next in [nil, replacement] {
            let store = Store()
            let result = await Self.renew(store.writes()) { store.session = next }
            XCTAssertNil(result)
            XCTAssertEqual(store.session, next)
            XCTAssertEqual(store.calls, ["load"])
            XCTAssertNil(store.committed)
        }
    }

    func testCancellationDuringExchangeOrStorageReadPreventsCommit() async {
        for duringRead in [false, true] {
            let store = Store()
            let attempt = Task {
                await Self.renew(store.writes(cancelDuringRead: duringRead)) {
                    if !duringRead { withUnsafeCurrentTask { $0?.cancel() } }
                }
            }
            let result = await attempt.value
            XCTAssertTrue(attempt.isCancelled)
            XCTAssertNil(result)
            XCTAssertEqual(store.calls, duringRead ? ["load"] : [])
            XCTAssertNil(store.committed)
        }
    }

    func testTransportFailureDoesNotCommitANewCredential() async {
        let store = Store()
        let result = await OAuthManager.refreshIfNeeded(provider: .codex, payload: Self.previous,
                                                        keychainAccount: Self.key, writes: store.writes()) { _, _ in
            throw URLError(.timedOut)
        }
        XCTAssertEqual(result, Self.previous)
        XCTAssertTrue(store.calls.isEmpty)
        XCTAssertNil(store.committed)
    }
}
