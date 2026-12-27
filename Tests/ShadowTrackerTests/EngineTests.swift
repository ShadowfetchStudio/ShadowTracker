import Foundation
import XCTest
@testable import ShadowTrackerCore

/// Deterministic provider with no Keychain, network, or user account access.
private actor MeterProbe: ProviderProbe {
    let kind = ProviderKind.codex
    private var responses: [AccountHealthState]
    private var blocked: Set<UUID>
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private(set) var calls = [UUID]()
    private(set) var cancelled = [UUID]()

    init(_ responses: [AccountHealthState] = [], blocked: Set<UUID> = []) {
        self.responses = responses
        self.blocked = blocked
    }

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        calls.append(profile.id)
        let state: AccountHealthState = responses.isEmpty ? .ok : responses.removeFirst()
        if blocked.contains(profile.id) {
            await withCheckedContinuation { waiters.append($0) }
        }
        // Deliberately deliver a result even if the engine cancelled the request.
        if Task.isCancelled { cancelled.append(profile.id) }
        return UsageSnapshot(
            accountID: profile.id, provider: profile.provider,
            accountEmail: "active@example.invalid",
            windows: state == .ok ? [QuotaWindow(id: "day", title: "Day", usedPercent: 47)] : [],
            state: state, sourceLabel: "Fixture"
        )
    }

    func release() {
        blocked.removeAll()
        for waiter in waiters { waiter.resume() }
        waiters.removeAll()
    }
}

@MainActor
final class EngineTests: XCTestCase {
    private struct Fixture {
        let store: ProfileStore
        let history: UsageHistoryStore
        let folder: URL
        let engine: UsageMonitorEngine
    }

    private func fixture(
        profiles: [AccountProfile] = [],
        probe: MeterProbe = MeterProbe(),
        delete: @escaping (String) -> Bool = { _ in XCTFail("Unexpected Keychain operation"); return false }
    ) throws -> Fixture {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("meter-\(UUID())", isDirectory: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        let store = ProfileStore(baseDirectory: folder)
        if !profiles.isEmpty { try store.saveProfiles(profiles) }
        let history = UsageHistoryStore(baseDirectory: folder)
        let engine = UsageMonitorEngine(
            profileStore: store, historyStore: history, probes: [.codex: probe], deleteToken: delete
        )
        return Fixture(store: store, history: history, folder: folder, engine: engine)
    }

    private func reading(_ profile: AccountProfile, _ used: Double) -> UsageSnapshot {
        UsageSnapshot(accountID: profile.id, provider: profile.provider,
                      windows: [QuotaWindow(id: "w", title: "Window", usedPercent: used)])
    }

    /// Bound synchronization so a missing request is a failure rather than a hung test.
    private func waitFor(_ predicate: () async -> Bool) async throws {
        for _ in 0..<500 {
            if await predicate() { return }
            try await Task.sleep(nanoseconds: 2_000_000)
        }
        XCTFail("Expected engine state was not reached.")
    }

    func testFirstRunAndDraftLeaveNoAccountOrCache() async throws {
        let probe = MeterProbe()
        let f = try fixture(probe: probe)
        f.engine.start()
        await f.engine.refreshAll(force: true)
        XCTAssertFalse(f.engine.isDemoMode)
        XCTAssertTrue(f.engine.profiles.isEmpty)
        XCTAssertNil(f.engine.lastRefreshAt)
        let draft = AccountProfile(provider: .codex, label: "Draft")
        let result = await f.engine.verifyDraft(draft)
        XCTAssertTrue(result.isVerified)
        XCTAssertEqual(result.email, "active@example.invalid")
        XCTAssertTrue(f.engine.snapshots.isEmpty)
        XCTAssertTrue(f.engine.history.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: f.folder.path))
        f.engine.stop()
    }

    func testVerifyChangedDraftDoesNotOverwriteSavedAccountOrTriggerSecondFetchOnSave() async throws {
        let probe = MeterProbe()
        let f = try fixture(probe: probe)
        var profile = AccountProfile(provider: .codex, label: "Previous")
        let original = reading(profile, 32)
        XCTAssertTrue(f.engine.addProfile(profile, verifiedSnapshot: original))
        profile.authSource = .customDirectory(path: "/test/other")
        let result = await f.engine.verifyDraft(profile)
        XCTAssertEqual(f.engine.snapshots[profile.id], original)
        XCTAssertEqual(f.engine.profiles.first?.authSource, .autoDetect)
        XCTAssertTrue(f.engine.updateProfile(profile, verifiedSnapshot: result.snapshot))
        XCTAssertEqual(f.engine.snapshots[profile.id]?.primaryWindow?.usedPercent, 47)
        XCTAssertEqual(f.history.loadHistory()[profile.id]?.map(\.primaryUsedPercent), [47])
        let calls = await probe.calls
        XCTAssertEqual(calls, [profile.id])
    }

    func testLocalDataAndErrorsNeverVerifyAndOnlyTransientErrorsRetainReadings() async throws {
        let profile = AccountProfile(provider: .codex, label: "Work")
        let probe = MeterProbe([.ok, .error(message: "Offline"), .error(message: "Still offline"),
                                .authRequired(message: "Sign in"), .localOnly(reason: "No live data"), .ok])
        let f = try fixture(profiles: [profile], probe: probe)
        await f.engine.refreshAll()
        let good = try XCTUnwrap(f.engine.snapshots[profile.id])
        // A successful local reading establishes its reported identity before
        // the cache can disappear. No subsequent failure may change it.
        XCTAssertEqual(f.engine.profiles.first?.accountIdentifier, "active@example.invalid")
        for _ in 0..<2 {
            await f.engine.refreshAll(force: true)
            let unavailable = try XCTUnwrap(f.engine.snapshots[profile.id])
            XCTAssertEqual(unavailable.fetchedAt, good.fetchedAt)
            XCTAssertEqual(unavailable.windows, good.windows)
            XCTAssertEqual(unavailable.sourceLabel, "Last known")
            XCTAssertNil(f.engine.menuBarSummary.label)
            XCTAssertNil(f.engine.menuBarProfile)
            XCTAssertEqual(f.history.loadCachedSnapshots()[profile.id]?.state, unavailable.state)
        }
        await f.engine.refreshAll()
        XCTAssertTrue(f.engine.snapshots[profile.id]?.windows.isEmpty == true)
        let local = await f.engine.verifyAccount(profile)
        XCTAssertFalse(local.isVerified)
        XCTAssertEqual(f.engine.profiles.first?.accountIdentifier, "active@example.invalid")
        XCTAssertNil(f.engine.menuBarSummary.label)
        await f.engine.refreshAll()
        XCTAssertEqual(f.engine.menuBarSummary.label, "53%")
    }

    func testUnverifiedFirstResponseNeverBindsAnAccountIdentifier() async throws {
        for state in [AccountHealthState.localOnly(reason: "No live data"),
                      .error(message: "Offline"), .authRequired(message: "Sign in")] {
            let profile = AccountProfile(provider: .codex, label: "Work")
            let f = try fixture(profiles: [profile], probe: MeterProbe([state]))
            let result = await f.engine.verifyAccount(profile)
            XCTAssertFalse(result.isVerified)
            XCTAssertNil(f.engine.profiles.first?.accountIdentifier)
            XCTAssertNil(try f.store.readProfiles().first?.accountIdentifier)
            XCTAssertNil(f.engine.menuBarSummary.label)
        }
    }

    func testChangedCLIEmailNeverReplacesAnExistingAccountHistory() async throws {
        let a = AccountProfile(provider: .codex, label: "Imported")
        let f = try fixture()
        var first = reading(a, 15)
        first.accountEmail = "original@example.invalid"
        XCTAssertTrue(f.engine.addProfile(a, verifiedSnapshot: first))
        await f.engine.refreshAll()
        guard case .authRequired = f.engine.snapshots[a.id]?.state else {
            return XCTFail("An account switch must ask for reconnection.")
        }
        XCTAssertNil(f.engine.menuBarProfile)
        XCTAssertTrue(f.engine.snapshots[a.id]?.windows.isEmpty == true)
        let reopened = UsageMonitorEngine(profileStore: f.store, historyStore: f.history, probes: [.codex: MeterProbe()])
        await reopened.refreshAll()
        XCTAssertNil(reopened.menuBarProfile)
        XCTAssertEqual(reopened.snapshots[a.id]?.accountEmail, first.accountEmail)
        XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [15])
    }

    func testOpeningAfterFailedRefreshDoesNotHammerProvider() async throws {
        let a = AccountProfile(provider: .codex, label: "A")
        let probe = MeterProbe([.error(message: "Slow down")])
        let f = try fixture(probe: probe)
        var old = reading(a, 55)
        old.fetchedAt = Date().addingTimeInterval(-600)
        XCTAssertTrue(f.engine.addProfile(a, verifiedSnapshot: old))
        await f.engine.refreshAll()
        for _ in 0..<10 { f.engine.refreshIfStale() }
        XCTAssertFalse(f.engine.isRefreshing)
        let calls = await probe.calls
        XCTAssertEqual(calls, [a.id])
        XCTAssertNil(f.engine.menuBarSummary.label)
    }

    func testOverlappingRefreshesShareOneRequestAndBatchHistoryWrites() async throws {
        let a = AccountProfile(provider: .codex, label: "A")
        let b = AccountProfile(provider: .codex, label: "B", sortOrder: 1)
        let probe = MeterProbe(blocked: [b.id])
        let f = try fixture(profiles: [a, b], probe: probe)
        let refresh = Task { await f.engine.refreshAll(force: true) }
        try await waitFor { f.engine.snapshots[a.id] != nil }
        XCTAssertTrue(f.engine.isRefreshing)
        XCTAssertNotNil(f.engine.history[a.id])
        XCTAssertTrue(f.history.loadHistory().isEmpty, "Wait for the batch before writing the history file")
        f.engine.refreshIfStale()
        var started = 0
        let manual = Task {
            started += 1
            await f.engine.refreshAccount(b)
        }
        let verify = Task {
            started += 1
            return await f.engine.verifyAccount(b)
        }
        try await waitFor { started == 2 }
        await probe.release()
        await refresh.value
        await manual.value
        let verified = await verify.value
        XCTAssertTrue(verified.isVerified)
        let calls = await probe.calls
        XCTAssertEqual(calls.count, 2)
        XCTAssertFalse(f.engine.isRefreshing)
        XCTAssertEqual(f.history.loadHistory().count, 2)
        XCTAssertEqual(f.history.loadCachedSnapshots().count, 2)
    }

    func testDeletionCancelsLateProbeWithoutRestoringAccountOrReadings() async throws {
        let a = AccountProfile(provider: .codex, label: "A")
        let probe = MeterProbe(blocked: [a.id])
        let f = try fixture(profiles: [a], probe: probe)
        let refresh = Task { await f.engine.refreshAll() }
        try await waitFor { await probe.calls.count == 1 }
        XCTAssertTrue(f.engine.deleteProfile(id: a.id))
        await probe.release()
        await refresh.value
        let cancelled = await probe.cancelled
        XCTAssertEqual(cancelled, [a.id])
        XCTAssertFalse(f.engine.isRefreshing)
        XCTAssertTrue(f.engine.snapshots.isEmpty)
        XCTAssertTrue(f.history.loadCachedSnapshots().isEmpty)
        XCTAssertTrue(f.history.loadHistory().isEmpty)
        let reopened = UsageMonitorEngine(profileStore: f.store, historyStore: f.history, probes: [:])
        XCTAssertTrue(reopened.profiles.isEmpty)
        XCTAssertTrue(reopened.snapshots.isEmpty)
    }

    func testReplacementRejectsLateResponseForSameID() async throws {
        var a = AccountProfile(provider: .codex, label: "A")
        let probe = MeterProbe(blocked: [a.id])
        let f = try fixture(profiles: [a], probe: probe)
        let refresh = Task { await f.engine.refreshAll() }
        try await waitFor { await probe.calls.count == 1 }
        a.authSource = .customDirectory(path: "/fixture/new")
        XCTAssertTrue(f.engine.updateProfile(a, verifiedSnapshot: reading(a, 81)))
        await probe.release()
        await refresh.value
        let cancelled = await probe.cancelled
        XCTAssertEqual(cancelled, [a.id])
        XCTAssertEqual(f.engine.menuBarSummary.label, "19%")
        XCTAssertEqual(f.history.loadHistory()[a.id]?.map(\.primaryUsedPercent), [81])
        XCTAssertEqual(f.history.loadCachedSnapshots()[a.id]?.primaryWindow?.usedPercent, 81)
    }

    func testDemoIsReadOnlyAndDoesNotPollOrReplaceLiveState() async throws {
        let a = AccountProfile(provider: .codex, label: "A")
        let probe = MeterProbe()
        let f = try fixture(probe: probe)
        XCTAssertTrue(f.engine.addProfile(a, verifiedSnapshot: reading(a, 12)))
        let saved = f.engine.snapshots
        let history = f.engine.history
        f.engine.settings.forceDemoMode = true
        XCTAssertTrue(f.engine.isDemoMode)
        XCTAssertNil(f.engine.snapshots[a.id])
        let demo = try XCTUnwrap(f.engine.displayedProfiles.first)
        XCTAssertFalse(f.engine.deleteProfile(id: a.id))
        XCTAssertFalse(f.engine.addProfile(demo))
        XCTAssertEqual(f.engine.importProfiles([demo]), 0)
        f.engine.togglePin(for: demo.id)
        let result = await f.engine.verifyDraft(demo)
        XCTAssertFalse(result.isVerified)
        await f.engine.refreshAll(force: true)
        await f.engine.refreshAccount(demo)
        f.engine.refreshIfStale()
        let calls = await probe.calls
        XCTAssertTrue(calls.isEmpty)
        XCTAssertEqual(Set(f.history.loadHistory().keys), [a.id])
        XCTAssertEqual(Set(f.history.loadCachedSnapshots().keys), [a.id])
        f.engine.settings.forceDemoMode = false
        XCTAssertEqual(f.engine.snapshots, saved)
        XCTAssertEqual(f.engine.history, history)
        XCTAssertEqual(f.engine.profiles, [a])
    }

    func testPreviewDuringRefreshDiscardsLateLiveResult() async throws {
        let a = AccountProfile(provider: .codex, label: "A")
        let probe = MeterProbe(blocked: [a.id])
        let f = try fixture(profiles: [a], probe: probe)
        let refresh = Task { await f.engine.refreshAll() }
        try await waitFor { await probe.calls.count == 1 }
        f.engine.settings.forceDemoMode = true
        await probe.release()
        await refresh.value
        XCTAssertNil(f.engine.snapshots[a.id])
        f.engine.settings.forceDemoMode = false
        XCTAssertTrue(f.engine.snapshots.isEmpty)
        XCTAssertTrue(f.history.loadCachedSnapshots().isEmpty)
    }

    func testLegacyAutoPreviewAfterRemovingFinalPinDoesNotRestoreOldData() throws {
        let a = AccountProfile(provider: .codex, label: "A", isPinnedToMenuBar: true)
        let f = try fixture()
        XCTAssertTrue(f.engine.addProfile(a, verifiedSnapshot: reading(a, 85)))
        f.engine.settings.showDemoDataWhenEmpty = true
        XCTAssertTrue(f.engine.deleteProfile(id: a.id))
        XCTAssertTrue(f.engine.isDemoMode)
        f.engine.settings.showDemoDataWhenEmpty = false
        XCTAssertTrue(f.engine.snapshots.isEmpty)
        XCTAssertTrue(f.history.loadHistory().isEmpty)
        XCTAssertNil(f.engine.lastRefreshAt)
    }

    func testPinIsUniqueAndNeverShowsAnotherAccountsReadingWhileUnavailable() throws {
        var a = AccountProfile(provider: .codex, label: "A", isPinnedToMenuBar: true)
        var b = AccountProfile(provider: .codex, label: "B", isPinnedToMenuBar: true)
        let f = try fixture()
        XCTAssertTrue(f.engine.addProfile(a, verifiedSnapshot: reading(a, 99.7)))
        XCTAssertEqual(f.engine.menuBarSummary.label, "<1%")
        XCTAssertTrue(f.engine.addProfile(b, verifiedSnapshot: reading(b, 15)))
        XCTAssertEqual(f.store.loadProfiles().filter(\.isPinnedToMenuBar).map(\.id), [b.id])
        XCTAssertEqual(f.engine.menuBarProfile?.id, b.id)
        XCTAssertEqual(f.engine.menuBarSummary.label, "85%")
        f.engine.togglePin(for: a.id)
        XCTAssertEqual(f.engine.menuBarProfile?.id, a.id)
        a.isEnabled = false
        XCTAssertTrue(f.engine.updateProfile(a))
        XCTAssertEqual(f.engine.settings.menuBarStyle, .iconAndLowest)
        b.isPinnedToMenuBar = true
        XCTAssertTrue(f.engine.updateProfile(b))
        XCTAssertEqual(f.engine.settings.menuBarStyle, .iconAndPinned)
        a.isEnabled = true
        a.isPinnedToMenuBar = false
        XCTAssertTrue(f.engine.updateProfile(a, verifiedSnapshot: reading(a, 60)))
        var expired = reading(b, 70)
        expired.fetchedAt = Date().addingTimeInterval(-3_600)
        XCTAssertTrue(f.engine.updateProfile(b, verifiedSnapshot: expired))
        XCTAssertNil(f.engine.menuBarSummary.label)
        XCTAssertNil(f.engine.menuBarProfile)
        XCTAssertEqual(f.store.loadProfiles().filter(\.isPinnedToMenuBar).map(\.id), [b.id])
    }

    func testImportAddsOnlyNewSourcesAndRespectsPausedProfiles() async throws {
        let a = AccountProfile(provider: .codex, label: "A")
        let b = AccountProfile(provider: .codex, label: "B", authSource: .customDirectory(path: "/fixture/B"))
        let c = AccountProfile(provider: .codex, label: "C", authSource: .customDirectory(path: "/fixture/C"), isEnabled: false)
        let probe = MeterProbe()
        let f = try fixture(profiles: [a], probe: probe)
        XCTAssertEqual(f.engine.importProfiles([a, b, b, c]), 2)
        try await waitFor { !f.engine.isRefreshing }
        XCTAssertEqual(f.engine.importProfiles([a, b, c]), 0)
        await f.engine.refreshAccount(c)
        let calls = await probe.calls
        XCTAssertEqual(calls, [b.id])
        XCTAssertEqual(f.engine.displayedProfiles.map(\.id), [a.id, b.id])
        f.engine.moveProfiles(from: IndexSet([1, 2]), to: 0)
        XCTAssertEqual(f.store.loadProfiles().map(\.id), [b.id, c.id, a.id])
        f.engine.moveProfiles(from: IndexSet(integer: 10), to: 1)
        XCTAssertEqual(f.engine.profiles.map(\.id), [b.id, c.id, a.id])
    }

    func testCorruptAccountFileNeverOverwrittenAndNoSecretRemovedOnFailure() throws {
        let a = AccountProfile(provider: .codex, label: "A", authSource: .webSession(keychainAccount: "fake"))
        let f = try fixture(profiles: [a])
        let url = f.folder.appendingPathComponent("accounts.json")
        let damaged = Data("[".utf8)
        try damaged.write(to: url)
        XCTAssertFalse(f.engine.deleteProfile(id: a.id))
        XCTAssertEqual(f.engine.profiles, [a])
        XCTAssertNotNil(f.engine.persistenceError)
        f.engine.dismissPersistenceError()
        XCTAssertNil(f.engine.persistenceError)
        let reopened = UsageMonitorEngine(profileStore: f.store, historyStore: f.history, probes: [:])
        XCTAssertTrue(reopened.profiles.isEmpty)
        XCTAssertNotNil(reopened.persistenceError)
        XCTAssertFalse(reopened.addProfile(a))
        XCTAssertEqual(try Data(contentsOf: url), damaged)
        XCTAssertThrowsError(try f.store.saveProfiles([]))
    }

    func testSharedSecretRemovedOnlyAfterLastReferenceAndFailuresReported() throws {
        let a = AccountProfile(provider: .codex, label: "A", authSource: .webSession(keychainAccount: "fixture"))
        let b = AccountProfile(provider: .codex, label: "B", authSource: a.authSource)
        var deleted = [String]()
        let f = try fixture(profiles: [a, b], delete: { deleted.append($0); return false })
        XCTAssertTrue(f.engine.deleteProfile(id: a.id))
        XCTAssertTrue(deleted.isEmpty)
        XCTAssertTrue(f.engine.deleteProfile(id: b.id))
        XCTAssertEqual(deleted, ["fixture"])
        XCTAssertTrue(f.engine.persistenceError?.contains("Keychain") == true)
    }

    func testBadSettingsAndCacheWriteFailuresAreVisible() async throws {
        let a = AccountProfile(provider: .codex, label: "A")
        let f = try fixture(profiles: [a])
        let url = f.folder.appendingPathComponent("settings.json")
        let damaged = Data("{".utf8)
        try damaged.write(to: url)
        f.engine.settings.percentageMode = .used
        XCTAssertNotNil(f.engine.persistenceError)
        XCTAssertEqual(try Data(contentsOf: url), damaged)
        f.engine.dismissPersistenceError()
        try FileManager.default.createDirectory(at: f.folder.appendingPathComponent("snapshot_cache.json"), withIntermediateDirectories: true)
        await f.engine.refreshAll()
        XCTAssertNotNil(f.engine.persistenceError)
        XCTAssertEqual(f.engine.menuBarSummary.label, "47%")
    }

    func testDuplicateCacheEntriesAndOrphanReadingsOnRelaunch() throws {
        let a = AccountProfile(provider: .codex, label: "A")
        let b = AccountProfile(provider: .codex, label: "B")
        let f = try fixture(profiles: [a])
        let codec = JSONEncoder()
        codec.dateEncodingStrategy = .iso8601
        var old = reading(a, 10)
        old.fetchedAt = old.fetchedAt.addingTimeInterval(-60)
        var cached = [reading(a, 80), old, reading(b, 95)]
        for i in cached.indices { cached[i].sourceFingerprint = AuthSource.autoDetect.readingFingerprint }
        try codec.encode(cached)
            .write(to: f.folder.appendingPathComponent("snapshot_cache.json"))
        f.history.saveHistory([b.id: [UsageSample(timestamp: Date(), primaryUsedPercent: 95, paceZone: .critical)]])
        let reopened = UsageMonitorEngine(profileStore: f.store, historyStore: f.history, probes: [:])
        XCTAssertEqual(reopened.snapshots.count, 1)
        XCTAssertTrue(reopened.history.isEmpty)
        XCTAssertEqual(reopened.menuBarSummary.label, "20%")
    }

    func testSteadyReadingsSpanFortyEightHoursWithoutMinuteByMinuteWrites() throws {
        let f = try fixture()
        var history = [UUID: [UsageSample]]()
        let id = UUID()
        let now = Date()
        for minute in 0...3_000 {
            f.history.recordSample(accountID: id, usedPercent: 20, paceZone: .healthy,
                                   now: now.addingTimeInterval(Double(minute - 3_000) * 60),
                                   into: &history, persist: false)
        }
        XCTAssertEqual(history[id]?.count, 144)
        XCTAssertGreaterThan(now.timeIntervalSince(try XCTUnwrap(history[id]?.first?.timestamp)), 47 * 3600)
        XCTAssertTrue(f.history.loadHistory().isEmpty)
        XCTAssertTrue(f.history.saveHistory(history))
        XCTAssertEqual(f.history.loadHistory()[id]?.count, 144)
    }
}
