import Foundation
import XCTest
@testable import ShadowTrackerCore

/// A provider that deliberately keeps working after cancellation. The values identify
/// the first and second readings of A and the independent reading of B on disk.
@MainActor
private final class OverlapProbe: ProviderProbe {
    nonisolated let kind = ProviderKind.grok
    enum Call: Int { case a1 = 11, a2 = 77, b = 42 }
    private var held: Set<Call>
    private var waiters: [Call: CheckedContinuation<Void, Never>] = [:]
    private(set) var calls: [Call] = []
    private(set) var active: [UUID: Int] = [:]
    private(set) var peakPerAccount = 0
    private(set) var cancelled: [Call] = []
    private(set) var drafts: [Call] = []

    init(holding calls: Set<Call>) { held = calls }

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        let call: Call = profile.label == "B" ? .b : (calls.contains(.a1) ? .a2 : .a1)
        XCTAssertFalse(calls.contains(call), "Unexpected duplicate request")
        calls.append(call)
        active[profile.id, default: 0] += 1
        peakPerAccount = max(peakPerAccount, active[profile.id]!)
        defer { active[profile.id, default: 0] -= 1 }
        if let draft = ProbeCredentials.draft {
            guard case .manualToken(profile.id, .grok, "synthetic") = draft else {
                XCTFail("The wrong draft reached this probe")
                return UsageSnapshot(accountID: profile.id, provider: kind)
            }
            drafts.append(call)
        }
        if held.remove(call) != nil {
            await withCheckedContinuation { continuation in
                waiters[call] = continuation
                DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
                    guard let waiter = self?.waiters.removeValue(forKey: call) else { return }
                    XCTFail("Timed out holding \(call)")
                    waiter.resume()
                }
            }
        }
        if Task.isCancelled { cancelled.append(call) }
        return UsageSnapshot(accountID: profile.id, provider: kind, windows: [
            QuotaWindow(id: "week", title: "Weekly", usedPercent: Double(call.rawValue))
        ])
    }

    func release(_ call: Call) { waiters.removeValue(forKey: call)?.resume() }

    func finish() {
        held.removeAll()
        for call in Array(waiters.keys) { release(call) }
    }
}

@MainActor
final class ProbeOverlapTests: XCTestCase {
    private let a = AccountProfile(provider: .grok, label: "A", authSource: .customDirectory(path: "fixture-A"))
    private let b = AccountProfile(provider: .grok, label: "B", sortOrder: 1)

    private func fixture(_ profiles: [AccountProfile], _ probe: OverlapProbe) throws -> (UsageMonitorEngine, UsageHistoryStore) {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("overlap-\(UUID())")
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        let store = ProfileStore(baseDirectory: root)
        try store.saveProfiles(profiles)
        let engine = UsageMonitorEngine(
            profileStore: store, historyStore: UsageHistoryStore(baseDirectory: root), probes: [.grok: probe],
            deleteToken: { _ in XCTFail("Unexpected credential removal"); return false }
        )
        return (engine, UsageHistoryStore(baseDirectory: root))
    }

    // The tests never await an unbounded task or queue continuation directly.
    private func waitUntil(_ message: String, _ ready: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(2)
        while !ready() {
            guard ContinuousClock.now < deadline else {
                XCTFail(message)
                throw CancellationError()
            }
            try await Task.sleep(for: .milliseconds(2))
        }
    }

    func testRapidResumeWaitsForCancelledProbeToActuallyExit() async throws {
        let probe = OverlapProbe(holding: [.a1, .a2])
        let (engine, disk) = try fixture([a], probe)
        defer { engine.stop(); probe.finish() }
        engine.refreshIfStale()
        try await waitUntil("Missing initial poll") { probe.calls == [.a1] }
        var paused = a
        paused.isEnabled = false
        XCTAssertTrue(engine.updateProfile(paused))
        var pausedBatchFinished = false
        let pausedBatch = Task {
            await engine.refreshAll(force: true)
            pausedBatchFinished = true
        }
        defer { pausedBatch.cancel() }
        try await waitUntil("Paused batch did not return") { pausedBatchFinished }
        XCTAssertEqual(probe.calls, [.a1])
        XCTAssertTrue(engine.updateProfile(a))
        try await Task.sleep(for: .milliseconds(20))
        XCTAssertTrue(engine.isRefreshing)
        XCTAssertEqual(probe.calls, [.a1])
        probe.release(.a1)
        try await waitUntil("Missing resumed poll") { probe.calls.contains(.a2) }
        XCTAssertEqual(probe.cancelled, [.a1])
        XCTAssertTrue(engine.snapshots.isEmpty)
        XCTAssertTrue(disk.loadCachedSnapshots().isEmpty)
        XCTAssertTrue(disk.loadHistory().isEmpty)
        probe.release(.a2)
        try await waitUntil("Resumed poll did not complete") { !engine.isRefreshing }
        XCTAssertEqual(probe.peakPerAccount, 1)
        XCTAssertEqual(disk.loadCachedSnapshots()[a.id]?.primaryWindow?.usedPercent, 77)
        XCTAssertEqual(disk.loadHistory()[a.id]?.map(\.primaryUsedPercent), [77])
    }

    func testReconnectSerializesDraftWithSavedAccountWithoutSharingCredentials() async throws {
        let probe = OverlapProbe(holding: [.a1, .a2])
        let (engine, disk) = try fixture([a], probe)
        var writes = 0
        let connection = AccountConnection(engine: engine, storage: .init(
            write: { value, _ in
                XCTAssertEqual(value, "synthetic")
                writes += 1
                return true
            }, remove: { _ in XCTFail("Unexpected rollback"); return false }
        ))
        engine.refreshIfStale()
        defer { engine.stop(); probe.finish() }
        try await waitUntil("Missing saved-account poll") { probe.calls == [.a1] }
        var started = false
        var saved: AccountProfile?
        let reconnect = Task {
            started = true
            do {
                saved = try await connection.save(a, replacing: a,
                    credential: .manualToken(id: a.id, provider: .grok, token: "synthetic"))
            } catch { XCTFail("Reconnect failed: \(error)") }
        }
        defer { reconnect.cancel() }
        try await waitUntil("Reconnect did not start") { started }
        try await Task.sleep(for: .milliseconds(20))
        XCTAssertEqual(probe.calls, [.a1])
        probe.release(.a1)
        try await waitUntil("Missing draft poll") { probe.calls.contains(.a2) }
        XCTAssertEqual(probe.peakPerAccount, 1)
        XCTAssertEqual(probe.drafts, [.a2])
        XCTAssertEqual(engine.profiles, [a])
        XCTAssertEqual(writes, 0)
        XCTAssertEqual(disk.loadCachedSnapshots()[a.id]?.primaryWindow?.usedPercent, 11)
        probe.release(.a2)
        try await waitUntil("Draft did not finish") { saved != nil }
        XCTAssertEqual(saved?.id, a.id)
        XCTAssertEqual(writes, 1)
        XCTAssertEqual(probe.calls, [.a1, .a2])
        XCTAssertEqual(disk.loadCachedSnapshots()[a.id]?.primaryWindow?.usedPercent, 77)
        XCTAssertEqual(disk.loadHistory()[a.id]?.map(\.primaryUsedPercent), [77])
    }

    func testCompletedBatchReachesDiskWhileNewerRefreshIsStillHeld() async throws {
        let probe = OverlapProbe(holding: [.b, .a2])
        let (engine, disk) = try fixture([a, b], probe)
        var firstDone = false, secondDone = false
        let first = Task {
            await engine.refreshAll(force: true)
            firstDone = true
        }
        defer { first.cancel(); engine.stop(); probe.finish() }
        try await waitUntil("A1 must publish while B waits") {
            engine.snapshots[self.a.id] != nil && probe.calls.contains(.b)
        }
        XCTAssertTrue(disk.loadHistory().isEmpty)
        let second = Task {
            await engine.refreshAccount(a)
            secondDone = true
        }
        defer { second.cancel() }
        try await waitUntil("A2 should run in parallel with B") { probe.calls.contains(.a2) }
        XCTAssertEqual(probe.active[a.id], 1)
        XCTAssertEqual(probe.active[b.id], 1)
        probe.release(.b)
        try await waitUntil("The completed batch was blocked by A2") { firstDone }
        XCTAssertFalse(secondDone)
        XCTAssertTrue(engine.isRefreshing)
        let cached = try disk.readCachedSnapshots()
        let history = try disk.readHistory()
        XCTAssertEqual(cached[a.id]?.primaryWindow?.usedPercent, 11)
        XCTAssertEqual(cached[b.id]?.primaryWindow?.usedPercent, 42)
        XCTAssertEqual(history[a.id]?.last?.primaryUsedPercent, 11)
        XCTAssertEqual(history[b.id]?.last?.primaryUsedPercent, 42)
        probe.release(.a2)
        try await waitUntil("A2 did not return") { secondDone }
        XCTAssertFalse(engine.isRefreshing)
        XCTAssertEqual(disk.loadCachedSnapshots()[a.id]?.primaryWindow?.usedPercent, 77)
        XCTAssertEqual(disk.loadHistory()[a.id]?.last?.primaryUsedPercent, 77)
        XCTAssertEqual(disk.loadHistory()[b.id]?.last?.primaryUsedPercent, 42)
    }
}

extension ProbeOverlapTests {
    func testRemovingOrPausingQueuedReconnectPreventsDispatch() async throws {
        for remove in [true, false] {
            let probe = OverlapProbe(holding: [.a1])
            let (engine, _) = try fixture([a], probe)
            let connection = AccountConnection(engine: engine, storage: .init(
                write: { _, _ in XCTFail("Stale credential write"); return false },
                remove: { _ in XCTFail("Unexpected rollback"); return false }
            ))
            engine.refreshIfStale()
            defer { engine.stop(); probe.finish() }
            try await waitUntil("First poll did not start") { probe.calls == [.a1] }
            var started = false
            var rejected = false
            let reconnect = Task {
                started = true
                do {
                    _ = try await connection.save(a, replacing: a,
                        credential: .manualToken(id: a.id, provider: .grok, token: "synthetic"))
                    XCTFail("Stale draft saved")
                } catch { rejected = true }
            }
            defer { reconnect.cancel() }
            try await waitUntil("Draft did not start") { started }
            try await Task.sleep(for: .milliseconds(20))
            if remove {
                XCTAssertTrue(engine.deleteProfile(id: a.id))
            } else {
                var paused = a
                paused.isEnabled = false
                XCTAssertTrue(engine.updateProfile(paused))
            }
            probe.release(.a1)
            try await waitUntil("Invalidated draft did not return") { rejected }
            XCTAssertTrue(probe.drafts.isEmpty)
            XCTAssertEqual(probe.calls, [.a1])
        }
    }

    func testStartupMenuAndImportPersistWithoutWaitingForAnUnrelatedLaterRefresh() async throws {
        for source in ["startup", "menu", "import"] {
            let probe = OverlapProbe(holding: [.b, .a2])
            let (engine, disk) = try fixture(source == "import" ? [] : [a,b], probe)
            defer { engine.stop(); probe.finish() }
            switch source {
            case "startup": engine.start()
            case "menu": engine.refreshIfStale()
            default: XCTAssertEqual(engine.importProfiles([a,b]), 2)
            }
            try await waitUntil("Expected first response before releasing B") {
                engine.snapshots[self.a.id] != nil && probe.calls.contains(.b)
            }
            XCTAssertTrue(disk.loadHistory().isEmpty)
            let later = Task { await engine.refreshAccount(a) }
            defer { later.cancel() }
            try await waitUntil("A2 did not start") { probe.calls.contains(.a2) }
            probe.release(.b)
            try await waitUntil("Missing completed batch for \(source)") { disk.loadHistory().count == 2 }
            XCTAssertTrue(engine.isRefreshing)
            XCTAssertEqual(disk.loadCachedSnapshots()[a.id]?.primaryWindow?.usedPercent, 11)
            XCTAssertEqual(disk.loadCachedSnapshots()[b.id]?.primaryWindow?.usedPercent, 42)
            probe.release(.a2)
            try await waitUntil("A2 did not finish") { !engine.isRefreshing }
            XCTAssertEqual(disk.loadHistory()[a.id]?.last?.primaryUsedPercent, 77)
        }
    }
}
