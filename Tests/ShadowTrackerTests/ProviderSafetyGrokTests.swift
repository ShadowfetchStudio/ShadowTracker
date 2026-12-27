import Foundation
import XCTest
@testable import ShadowTrackerCore

final class ProviderSafetyGrokTests: XCTestCase {
    @MainActor
    func testResetsWaitForSuccessfulBillingAndNeverFollowRejectedOrCancelledPolls() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [OrderedBillingProtocol.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        let profile = AccountProfile(provider: .grok, label: "Test", accountIdentifier: "first@example.org",
                                     authSource: .manualToken(keychainAccount: ""))
        @Sendable func fetch(_ token: String) async -> UsageSnapshot {
            let credential = ProbeCredentials.manualToken(id: profile.id, provider: .grok, token: token)
            return await ProbeUtilities.$scopedSession.withValue(session) {
                await ProbeCredentials.$draft.withValue(credential) {
                    await GrokProbe().fetchUsage(for: profile)
                }
            }
        }
        let trace = OrderedBillingProtocol.trace
        trace.reset()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("grok-\(UUID())")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = ProfileStore(baseDirectory: folder)
        let accounts = ["held-one", "held-two"].map { AccountProfile(provider: .grok, label: $0) }
        try store.saveProfiles(accounts)
        let engine = UsageMonitorEngine(profileStore: store, historyStore: UsageHistoryStore(baseDirectory: folder),
                                        probes: [.grok: FixtureBillingProbe(session: session)])
        engine.start()
        for _ in 0..<200 where trace.steps.count < 2 { try await Task.sleep(nanoseconds: 5_000_000) }
        XCTAssertEqual(trace.steps, ["billing", "billing"])
        engine.refreshIfStale(maxAge: 0)
        let forced = Task { await engine.refreshAll(force: true) }
        let manual = Task { await engine.refreshAccount(accounts[0]) }
        // Keep billing suspended while the competing triggers reach the engine.
        try await Task.sleep(nanoseconds: 20_000_000)
        trace.release()
        await forced.value
        await manual.value
        engine.stop()
        XCTAssertEqual(trace.maxPerAccount, 1)
        XCTAssertEqual(trace.maxTotal, 2)
        XCTAssertEqual(trace.steps.filter { $0 == "billing" }.count, 2)
        XCTAssertEqual(trace.steps.filter { $0 == "resets" }.count, 2)
        for account in accounts {
            XCTAssertEqual(engine.snapshots[account.id]?.credits?.bankedResets, 2)
            XCTAssertEqual(engine.snapshots[account.id]?.primaryWindow?.usedPercent, 15)
        }

        trace.reset()
        let result = await fetch("authorized")
        XCTAssertEqual(result.credits?.bankedResets, 2)
        XCTAssertEqual(trace.steps, ["billing", "response", "resets"])
        for token in ["denied", "denied", "limited", "invalid", "wrong-email"] {
            trace.reset()
            let failed = await fetch(token)
            XCTAssertNotEqual(failed.state, .ok)
            XCTAssertEqual(trace.steps, ["billing", "response"])
        }

        trace.reset()
        let task = Task { await fetch("cancel") }
        for _ in 0..<100 where trace.steps.isEmpty { try await Task.sleep(nanoseconds: 5_000_000) }
        task.cancel()
        _ = await task.value
        XCTAssertEqual(trace.steps, ["billing"])
    }
}

private struct FixtureBillingProbe: ProviderProbe {
    let kind = ProviderKind.grok
    let session: URLSession

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        var draft = profile
        draft.authSource = .manualToken(keychainAccount: "")
        let token = ProbeCredentials.manualToken(id: profile.id, provider: kind, token: profile.label)
        return await ProbeUtilities.$scopedSession.withValue(session) {
            await ProbeCredentials.$draft.withValue(token) {
                await GrokProbe().fetchUsage(for: draft)
            }
        }
    }
}

/// The synthetic bill deliberately remains in flight to expose accidental parallel requests.
private final class OrderedBillingProtocol: URLProtocol, @unchecked Sendable {
    final class Trace: @unchecked Sendable {
        private let lock = NSLock()
        private var storage: [String] = []
        private var active = [String: Int]()
        private var peak = 0
        private var totalPeak = 0
        private var pending: [() -> Void] = []
        private var released = false
        var steps: [String] { lock.withLock { storage } }
        var maxPerAccount: Int { lock.withLock { peak } }
        var maxTotal: Int { lock.withLock { totalPeak } }
        func reset() {
            lock.withLock {
                storage.removeAll()
                active.removeAll()
                peak = 0
                totalPeak = 0
                released = false
            }
        }
        func begin(_ account: String) {
            lock.withLock {
                active[account, default: 0] += 1
                peak = max(peak, active[account, default: 0])
                totalPeak = max(totalPeak, active.values.reduce(0, +))
            }
        }
        func end(_ account: String) { lock.withLock { active[account, default: 0] -= 1 } }
        func hold(_ completion: @escaping () -> Void) -> Bool {
            lock.withLock {
                if released { return false }
                pending.append(completion)
                return true
            }
        }
        func release() {
            let completions = lock.withLock {
                released = true
                defer { pending.removeAll() }
                return pending
            }
            completions.forEach { $0() }
        }
        func record(_ step: String) { lock.withLock { storage.append(step) } }
    }

    static let trace = Trace()
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let auth = request.value(forHTTPHeaderField: "Authorization") ?? ""
        Self.trace.begin(auth)
        guard request.url?.host == "cli-chat-proxy.grok.com" else {
            Self.trace.record("resets")
            finish(status: 200, body: #"{"remaining_resets":2}"#)
            return
        }
        if auth.hasPrefix("Bearer held-"), Self.trace.hold({ [self] in
            Self.trace.record("response")
            finish(status: 200, body: #"{"weekly":{"used_percent":15}}"#)
        }) {
            Self.trace.record("billing")
            return
        }
        Self.trace.record("billing")
        if auth == "Bearer cancel" { return }
        DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(30)) { [self] in
            Self.trace.record("response")
            switch auth {
            case "Bearer denied": finish(status: 401, body: "{}")
            case "Bearer limited": finish(status: 429, body: "{}")
            case "Bearer invalid": finish(status: 200, body: "{}")
            case "Bearer wrong-email":
                finish(status: 200, body: #"{"email":"other@example.org","weekly":{"used_percent":15}}"#)
            default: finish(status: 200, body: #"{"weekly":{"used_percent":15}}"#)
            }
        }
    }

    private func finish(status: Int, body: String) {
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        Self.trace.end(request.value(forHTTPHeaderField: "Authorization") ?? "")
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
