import Combine
import Foundation
import XCTest
@testable import ShadowTrackerCore

@MainActor
final class ReadingRecoveryTests: XCTestCase {
    private actor Probe: ProviderProbe {
        let kind = ProviderKind.codex
        private(set) var calls = [UUID]()
        private let offline: Bool
        private let observedEmail: String?
        private var hold: Bool
        private let heldID: UUID?
        private var resume: CheckedContinuation<Void, Never>?

        init(held: Bool = false, offline: Bool = false, observedEmail: String? = nil, heldID: UUID? = nil) {
            self.heldID = heldID
            self.observedEmail = observedEmail
            hold = held
            self.offline = offline
        }

        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            calls.append(profile.id)
            if hold, heldID == nil || heldID == profile.id { await withCheckedContinuation { resume = $0 } }
            if offline {
                return UsageSnapshot(accountID: profile.id, provider: profile.provider, state: .error(message: "Offline"))
            }
            var reading = UsageSnapshot(accountID: profile.id, provider: profile.provider,
                                        accountEmail: observedEmail ?? profile.accountIdentifier,
                                        windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 42)])
            if case .multiAccountFile(_, let key) = profile.authSource { reading.accountSelector = key }
            return reading
        }

        func release() {
            hold = false
            resume?.resume()
            resume = nil
        }
    }

    private let a = AccountProfile(provider: .codex, label: "Work", accountIdentifier: "work@example.test")
    private let b = AccountProfile(provider: .codex, label: "Paused", accountIdentifier: "b@example.test",
                                   authSource: .customDirectory(path: "/fixture/b"), isEnabled: false, sortOrder: 1)
    private let c = AccountProfile(provider: .codex, label: "Third", accountIdentifier: "c@example.test",
                                   authSource: .customDirectory(path: "/fixture/c"), isEnabled: false, sortOrder: 2)

    private func seed(_ profiles: [AccountProfile]) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("recovery-\(UUID())")
        try ProfileStore(baseDirectory: folder).saveProfiles(profiles)
        addTeardownBlock { try FileManager.default.removeItem(at: folder) }
        let store = UsageHistoryStore(baseDirectory: folder)
        let old = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970) - 3600)
        var snapshots = [UUID: UsageSnapshot]()
        var history = [UUID: [UsageSample]]()
        for (profile, value) in zip(profiles, [11.0, 73.0, 88.0]) {
            snapshots[profile.id] = UsageSnapshot(accountID: profile.id, provider: profile.provider,
                                                  accountEmail: profile.accountIdentifier,
                                                  windows: [QuotaWindow(id: "day", title: "Day", usedPercent: value)],
                                                  fetchedAt: old)
            snapshots[profile.id]?.sourceFingerprint = profile.authSource.readingFingerprint
            history[profile.id] = [UsageSample(timestamp: old, primaryUsedPercent: value, paceZone: .healthy)]
        }
        for profile in profiles {
            if let source = profile.authSource.readingFingerprint {
                history[profile.id]?[0].seriesSource = source
                history[profile.id]?[0].seriesIdentity = profile.readingIdentity
            }
        }
        XCTAssertTrue(store.saveCachedSnapshots(snapshots))
        XCTAssertTrue(store.saveHistory(history))
        return folder
    }

    private func open(_ folder: URL, probe: Probe = Probe()) -> UsageMonitorEngine {
        UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                           historyStore: UsageHistoryStore(baseDirectory: folder),
                           probes: [.codex: probe], deleteToken: { _ in XCTFail("Unexpected token removal"); return false })
    }

    private func checkPaused(_ snapshots: [UUID: UsageSnapshot], _ history: [UUID: [UsageSample]],
                             _ step: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(snapshots[b.id]?.accountEmail, b.accountIdentifier, step, file: file, line: line)
        XCTAssertEqual(snapshots[b.id]?.primaryWindow?.usedPercent, 73, step, file: file, line: line)
        XCTAssertEqual(history[b.id]?.map(\.primaryUsedPercent), [73], step, file: file, line: line)
    }

    // QA-R2-01. A directory at the file path deterministically rejects reads even
    // under privileged test runners. No real permissions or user files change.
    private func retryAfterInterruptedRemoval(_ file: String) async throws {
        let folder = try seed([a, b, c])
        let store = UsageHistoryStore(baseDirectory: folder)
        try ProfileStore(baseDirectory: folder).saveProfiles([a, b], retiring: c)
        let url = folder.appendingPathComponent(file)
        let original = folder.appendingPathComponent("readable-copy")
        let manager = FileManager.default
        try manager.moveItem(at: url, to: original)
        try manager.createDirectory(at: url, withIntermediateDirectories: false)
        let probe = Probe()
        let engine = open(folder, probe: probe)
        XCTAssertTrue(engine.hasPendingCleanup)
        XCTAssertNotNil(engine.persistenceError)
        try manager.removeItem(at: url)
        try manager.moveItem(at: original, to: url)
        engine.retryCleanup()
        XCTAssertFalse(engine.hasPendingCleanup)
        XCTAssertNil(engine.persistenceError)
        checkPaused(try store.readCachedSnapshots(), try store.readHistory(), "disk after retry")
        checkPaused(engine.snapshots, engine.history, "memory after retry")
        XCTAssertNil(try store.readCachedSnapshots()[c.id])
        XCTAssertNil(try store.readHistory()[c.id])

        await engine.refreshAll(force: true)
        let calls = await probe.calls
        XCTAssertEqual(calls, [a.id])
        checkPaused(engine.snapshots, engine.history, "memory after polling A")
        checkPaused(try store.readCachedSnapshots(), try store.readHistory(), "disk after polling A")
        engine.stop()
        for pass in 1...2 {
            let reopened = open(folder)
            XCTAssertFalse(reopened.hasPendingCleanup)
            XCTAssertEqual(reopened.profiles.map(\.id), [a.id, b.id])
            checkPaused(reopened.snapshots, reopened.history, "reopen \(pass)")
            XCTAssertEqual(reopened.snapshots[a.id]?.primaryWindow?.usedPercent, 42)
            XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [11, 42])
            XCTAssertNil(reopened.history[c.id])
            XCTAssertNil(reopened.snapshots[c.id])
            reopened.stop()
        }
    }

    func testRestoredHistoryRetainsPausedAccountThroughCleanupPollAndTwoReopens() async throws {
        try await retryAfterInterruptedRemoval("history_48h.json")
    }

    func testRestoredCacheRetainsPausedAccountThroughCleanupPollAndTwoReopens() async throws {
        try await retryAfterInterruptedRemoval("snapshot_cache.json")
    }

    // CB16 and REL-12. Exercise the ordinary refresh path with no cleanup journal.
    private func checkMalformedHistory(damageThirdSeries: Bool) async throws {
        let folder = try seed(damageThirdSeries ? [a, b, c] : [a, b])
        let file = folder.appendingPathComponent("history_48h.json")
        let original = try Data(contentsOf: file)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: original) as? [String: Any])
        if damageThirdSeries {
            json[c.id.uuidString] = "invalid series"
        } else {
            var samples = try XCTUnwrap(json[b.id.uuidString] as? [Any])
            samples.append(["timestamp": "invalid date"])
            json[b.id.uuidString] = samples
        }
        let damaged = try JSONSerialization.data(withJSONObject: json, options: .sortedKeys)
        try damaged.write(to: file)
        let probe = Probe()
        let engine = open(folder, probe: probe)
        XCTAssertNotNil(engine.persistenceError)
        XCTAssertFalse(engine.hasPendingCleanup)
        await engine.refreshAll()
        let calls = await probe.calls
        XCTAssertEqual(calls, [a.id])
        XCTAssertEqual(try Data(contentsOf: file), damaged)
        XCTAssertEqual(engine.history[a.id]?.map(\.primaryUsedPercent), [42])
        XCTAssertEqual(try UsageHistoryStore(baseDirectory: folder).readCachedSnapshots()[a.id]?.primaryWindow?.usedPercent, 42)
        let stillDamaged = open(folder)
        XCTAssertNotNil(stillDamaged.persistenceError)
        stillDamaged.stop()
        XCTAssertEqual(try Data(contentsOf: file), damaged)

        try original.write(to: file, options: .atomic)
        engine.stop()
        let reopened = open(folder)
        checkPaused(reopened.snapshots, reopened.history, "after restoring damaged history")
        XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [11, 42])
        if damageThirdSeries { XCTAssertEqual(reopened.history[c.id]?.map(\.primaryUsedPercent), [88]) }
    }

    func testMalformedSamplePreservesOriginalBytesAndRecoversPausedSeries() async throws {
        try await checkMalformedHistory(damageThirdSeries: false)
    }

    func testMalformedThirdSeriesDoesNotOverwriteValidHistoryDuringPoll() async throws {
        try await checkMalformedHistory(damageThirdSeries: true)
    }

    private func mismatchedRestore() throws -> URL {
        let folder = try seed([a, b])
        let store = UsageHistoryStore(baseDirectory: folder)
        var cache = try store.readCachedSnapshots()
        cache[a.id] = UsageSnapshot(accountID: a.id, provider: a.provider, accountEmail: "personal@example.test",
                                    windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 91)])
        cache[a.id]?.sourceFingerprint = a.authSource.readingFingerprint
        XCTAssertTrue(store.saveCachedSnapshots(cache))
        return folder
    }

    func testFailedFirstCheckCannotReattachMismatchedHistoryOnNextLaunch() async throws {
        let folder = try mismatchedRestore()
        let engine = open(folder, probe: Probe(offline: true))
        XCTAssertNil(engine.history[a.id])
        await engine.refreshAll()
        engine.stop()
        let reopened = open(folder)
        XCTAssertNil(reopened.menuBarProfile)
        XCTAssertNil(reopened.snapshots[a.id]?.primaryWindow)
        XCTAssertNil(reopened.history[a.id], "A failed check must not restore the other identity’s history")
        checkPaused(reopened.snapshots, reopened.history, "after failed account recovery")
    }

    func testRestoringUnreadableHistoryAfterFailedFirstCheckDoesNotReattachAnotherIdentity() async throws {
        let folder = try mismatchedRestore()
        let file = folder.appendingPathComponent("history_48h.json")
        let original = try Data(contentsOf: file)
        let damaged = Data("[".utf8)
        try damaged.write(to: file)
        let engine = open(folder, probe: Probe(offline: true))
        await engine.refreshAll()
        engine.stop()
        XCTAssertEqual(try Data(contentsOf: file), damaged)
        try original.write(to: file, options: .atomic)
        let reopened = open(folder)
        XCTAssertNil(reopened.history[a.id])
        XCTAssertNil(reopened.snapshots[a.id]?.primaryWindow)
        XCTAssertNil(reopened.menuBarProfile)
        checkPaused(reopened.snapshots, reopened.history, "after delayed restoration")
    }

    // CB17. A current quota from another identity must never appear under Work,
    // including the interval between presentation and the first successful poll.
    func testSameUUIDRestoredWithMismatchedEmailNeverShowsWrongHeadlineOrHistory() async throws {
        let folder = try mismatchedRestore()
        let probe = Probe(held: true)
        let engine = open(folder, probe: probe)
        func assertHidden() {
            XCTAssertEqual(engine.displayedProfiles.map(\.id), [a.id])
            XCTAssertNil(engine.snapshots[a.id])
            XCTAssertNil(engine.history[a.id])
            XCTAssertNil(engine.menuBarProfile)
            XCTAssertNil(engine.menuBarSummary.label)
            checkPaused(engine.snapshots, engine.history, "unrelated account")
        }
        assertHidden()
        let first = Task { await engine.refreshAll() }
        let deadline = ContinuousClock.now + .seconds(2)
        while await probe.calls.isEmpty, ContinuousClock.now < deadline { await Task.yield() }
        XCTAssertTrue(engine.isRefreshing)
        assertHidden()
        await probe.release()
        await first.value
        let calls = await probe.calls
        XCTAssertEqual(calls, [a.id])
        engine.stop()
        for current in [engine, open(folder), open(folder)] {
            XCTAssertEqual(current.menuBarProfile?.id, a.id)
            XCTAssertEqual(current.menuBarSummary.label, "58%")
            XCTAssertEqual(current.snapshots[a.id]?.accountEmail, a.accountIdentifier)
            XCTAssertEqual(current.history[a.id]?.map(\.primaryUsedPercent), [42])
            checkPaused(current.snapshots, current.history, "after the first authorized reading")
        }
    }
}

extension ReadingRecoveryTests {
    func testLegacyPausedHistorySurvivesSiblingAndReopensUntilMatchingReconnect() async throws {
        for web in [true, false] {
            var legacy = b
            let key = (web ? "websession-" : "account-") + legacy.id.uuidString
            legacy.authSource = web ? .webSession(keychainAccount: key) : .manualToken(keychainAccount: key)
            let folder = try seed([a, legacy])
            let store = UsageHistoryStore(baseDirectory: folder)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            try encoder.encode(Array(store.readCachedSnapshots().values))
                .write(to: folder.appendingPathComponent("snapshot_cache.json"))
            for _ in 0..<2 {
                let engine = open(folder)
                XCTAssertNil(engine.history[legacy.id])
                XCTAssertNil(engine.snapshots[legacy.id])
                await engine.refreshAll()
                engine.stop()
                XCTAssertEqual(try store.readHistory()[legacy.id]?.map(\.primaryUsedPercent), [73])
                XCTAssertEqual(try store.readCachedSnapshots()[legacy.id]?.accountEmail, legacy.accountIdentifier)
            }
            let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                                            historyStore: store, probes: [:], deleteToken: { $0 == key })
            var bound = legacy
            bound.authSource = .manualToken(keychainAccount: "account-codex-\(UUID())")
            bound.isEnabled = true
            let verified = UsageSnapshot(accountID: bound.id, provider: .codex, accountEmail: bound.accountIdentifier,
                                         windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 80)])
            XCTAssertTrue(engine.updateProfile(bound, verifiedSnapshot: verified))
            engine.stop()
            XCTAssertEqual(open(folder).history[bound.id]?.map(\.primaryUsedPercent), [73, 80])
        }
    }

    func testUnboundHistoryOnlyNeverAppearsAndExpiresOrIsRemoved() async throws {
        for shouldRemove in [false, true] {
            var legacy = a
            legacy.authSource = .webSession(keychainAccount: "websession-\(UUID())")
            let folder = try seed([legacy, b])
            try FileManager.default.removeItem(at: folder.appendingPathComponent("snapshot_cache.json"))
            let store = UsageHistoryStore(baseDirectory: folder)
            let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder), historyStore: store,
                                            probes: [.codex: Probe()], deleteToken: { _ in true })
            XCTAssertNil(engine.history[a.id])
            await engine.refreshAll()
            XCTAssertNil(engine.history[a.id])
            XCTAssertNil(engine.snapshots[a.id]?.primaryWindow)
            XCTAssertEqual(try store.readHistory()[a.id]?.count, 1)
            XCTAssertNil(open(folder).history[a.id])
            if shouldRemove {
                XCTAssertTrue(engine.deleteProfile(id: a.id))
                XCTAssertEqual(try store.readHistory()[b.id]?.count, 1)
            } else {
                engine.expireHistory(now: Date().addingTimeInterval(172_801))
            }
            engine.stop()
            XCTAssertNil(try store.readHistory()[a.id])
        }
    }

    func testUnreadableThenConflictingCacheKeepsOnlyVerifiedWorkAfterTwoRestarts() async throws {
        for restoreBeforeStop in [true, false] {
            let folder = try mismatchedRestore()
            let url = folder.appendingPathComponent("snapshot_cache.json")
            let cache = try Data(contentsOf: url)
            try Data("broken".utf8).write(to: url)
            let engine = open(folder)
            XCTAssertNil(engine.history[a.id])
            await engine.refreshAll()
            XCTAssertEqual(engine.history[a.id]?.map(\.primaryUsedPercent), [42])
            XCTAssertTrue(engine.persistenceError?.contains("snapshot_cache.json") == true)
            if restoreBeforeStop { try cache.write(to: url) }
            engine.stop()
            if !restoreBeforeStop { try cache.write(to: url) }
            for _ in 0..<2 {
                let reopened = open(folder)
                XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [42])
                checkPaused(reopened.snapshots, reopened.history, "restored paused series")
                reopened.stop()
            }
        }
    }

    func testRecoveryClearsOnlyResolvedFileAdvice() async throws {
        let folder = try seed([a])
        let history = folder.appendingPathComponent("history_48h.json")
        let original = try Data(contentsOf: history)
        try Data("bad".utf8).write(to: history)
        try Data("bad".utf8).write(to: folder.appendingPathComponent("settings.json"))
        let engine = open(folder)
        await engine.refreshAll()
        XCTAssertTrue(engine.persistenceError?.contains("history_48h.json") == true)
        XCTAssertTrue(engine.persistenceError?.contains("settings.json") == true)
        try original.write(to: history)
        engine.retryCleanup()
        await engine.refreshAll()
        XCTAssertFalse(engine.persistenceError?.contains("history_48h.json") == true)
        XCTAssertTrue(engine.persistenceError?.contains("settings.json") == true)
        XCTAssertEqual(try UsageHistoryStore(baseDirectory: folder).readHistory()[a.id]?.map(\.primaryUsedPercent), [11, 42])
    }
}

extension ReadingRecoveryTests {
    func testImportedFolderBindsReportedEmailBeforeConflictingCacheReturns() async throws {
        for restoreBeforeStop in [true, false] {
            var imported = a
            imported.accountIdentifier = nil
            imported.authSource = .customDirectory(path: "/fixture/imported")
            let folder = try mismatchedRestore()
            try ProfileStore(baseDirectory: folder).saveProfiles([imported, b])
            let file = folder.appendingPathComponent("snapshot_cache.json")
            let original = try Data(contentsOf: file)
            try Data("bad".utf8).write(to: file)
            let engine = open(folder, probe: Probe(observedEmail: a.accountIdentifier))
            await engine.refreshAll()
            XCTAssertEqual(engine.profiles.first?.accountIdentifier, a.accountIdentifier)
            XCTAssertEqual(engine.history[a.id]?.map(\.primaryUsedPercent), [42])
            if restoreBeforeStop { try original.write(to: file) }
            engine.stop()
            if !restoreBeforeStop { try original.write(to: file) }
            for _ in 0..<2 {
                let reopened = open(folder)
                XCTAssertEqual(reopened.profiles.first?.accountIdentifier, a.accountIdentifier)
                XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [42])
                XCTAssertNotEqual(reopened.snapshots[a.id]?.accountEmail, "personal@example.test")
                XCTAssertNotEqual(reopened.snapshots[a.id]?.primaryWindow?.usedPercent, 91)
                checkPaused(reopened.snapshots, reopened.history, "after restoring an imported folder")
                reopened.stop()
            }
        }
    }

    func testCleanupNamesOnlyFilesStillUnreadableInEitherRepairOrder() async throws {
        for files in [["snapshot_cache.json", "history_48h.json"], ["history_48h.json", "snapshot_cache.json"]] {
            let folder = try seed([a, b, c])
            try ProfileStore(baseDirectory: folder).saveProfiles([a, b], retiring: c)
            let urls = files.map { folder.appendingPathComponent($0) }
            let originals = try urls.map { try Data(contentsOf: $0) }
            for url in urls { try Data("bad".utf8).write(to: url) }
            let engine = open(folder)
            XCTAssertTrue(engine.hasPendingCleanup)
            for file in files { XCTAssertTrue(engine.persistenceError?.contains(file) == true) }
            try originals[0].write(to: urls[0])
            engine.retryCleanup()
            XCTAssertTrue(engine.hasPendingCleanup)
            XCTAssertFalse(engine.persistenceError?.contains(files[0]) == true)
            XCTAssertTrue(engine.persistenceError?.contains(files[1]) == true)
            XCTAssertEqual(try Data(contentsOf: urls[1]), Data("bad".utf8))
            try originals[1].write(to: urls[1])
            engine.retryCleanup()
            XCTAssertFalse(engine.hasPendingCleanup)
            XCTAssertNil(engine.persistenceError)
            engine.stop()
            let reopened = open(folder)
            checkPaused(reopened.snapshots, reopened.history, "after both repairs")
            XCTAssertNil(reopened.history[c.id])
            XCTAssertNil(reopened.snapshots[c.id])
        }
    }

    func testReconnectRejectsConflictingTaggedSamplesBeforeDisplayAndOnDisk() async throws {
        for provider in [ProviderKind.codex, .grok] {
            for email in ["b@example.test", "someone@example.test"] {
                var legacy = b
                legacy.authSource = .manualToken(keychainAccount: "account-\(b.id.uuidString)")
                let folder = try seed([a, legacy])
                let store = UsageHistoryStore(baseDirectory: folder)
                var samples = try store.readHistory()
                samples[b.id]?[0].recoveryOwner = .init(provider: provider, identifier: email)
                XCTAssertTrue(store.saveHistory(samples))
                let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder), historyStore: store,
                                                probes: [:], deleteToken: { _ in true })
                XCTAssertNil(engine.history[b.id])
                var bound = legacy
                bound.authSource = .manualToken(keychainAccount: "account-codex-\(UUID())")
                bound.isEnabled = true
                let verified = UsageSnapshot(accountID: b.id, provider: .codex, accountEmail: b.accountIdentifier,
                                             windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 80)])
                XCTAssertTrue(engine.updateProfile(bound, verifiedSnapshot: verified))
                let expected: [Double] = provider == .codex && email == b.accountIdentifier ? [73, 80] : [80]
                XCTAssertEqual(engine.history[b.id]?.map(\.primaryUsedPercent), expected)
                engine.stop()
                XCTAssertEqual(try store.readHistory()[b.id]?.map(\.primaryUsedPercent), expected)
                XCTAssertEqual(open(folder).history[b.id]?.map(\.primaryUsedPercent), expected)
            }
        }
    }

    func testCockpitRecoveryRequiresExactOrganizationEvenWithSharedEmail() async throws {
        for (selector, stripTag) in [("A", false), ("B", false), ("A", true)] {
            var pinned = a
            pinned.provider = .antigravity
            pinned.authSource = .multiAccountFile(path: "/fixture/accounts", accountKey: "A")
            let folder = try seed([pinned, b])
            let store = UsageHistoryStore(baseDirectory: folder)
            let file = folder.appendingPathComponent("snapshot_cache.json")
            var cache = try store.readCachedSnapshots()
            cache[a.id]?.accountSelector = "A"
            try Data("bad".utf8).write(to: file)
            let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder), historyStore: store,
                                            probes: [.antigravity: Probe()], deleteToken: { _ in false })
            await engine.refreshAll()
            engine.stop()
            var samples = try store.readHistory()
            let lastIndex = try XCTUnwrap(samples[a.id]?.indices.last)
            XCTAssertEqual(samples[a.id]?[lastIndex].recoveryOwner?.selector, "A")
            if stripTag {
                samples[a.id]?[lastIndex].recoveryOwner?.selector = nil
                XCTAssertTrue(store.saveHistory(samples))
            }
            pinned.authSource = .multiAccountFile(path: "/fixture/accounts", accountKey: selector)
            try ProfileStore(baseDirectory: folder).saveProfiles([pinned, b])
            XCTAssertTrue(store.saveCachedSnapshots(cache))
            for _ in 0..<2 {
                let reopened = open(folder)
                let expected: [Double] = selector == "B" ? [] : (stripTag ? [11] : [11, 42])
                XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent) ?? [], expected)
                if selector == "B" { XCTAssertNil(reopened.snapshots[a.id]) }
                checkPaused(reopened.snapshots, reopened.history, "Cockpit recovery")
                reopened.stop()
            }
        }
    }

    func testFileBasedMuseCannotDisplayCachedUsageOrPollAnUnselectedHome() async throws {
        for legacyFormat in [true, false] {
            var unsupported = a
            unsupported.provider = .muse
            unsupported.authSource = .multiAccountFile(path: "/fixture/muse", accountKey: "B")
            let folder = try seed([unsupported, b])
            let store = UsageHistoryStore(baseDirectory: folder)
            if legacyFormat {
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .iso8601
                try encoder.encode(Array(store.readCachedSnapshots().values))
                    .write(to: folder.appendingPathComponent("snapshot_cache.json"))
            }
            for _ in 0..<2 {
                let probe = Probe()
                let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder), historyStore: store,
                                                probes: [.muse: probe], deleteToken: { _ in false })
                XCTAssertNil(engine.snapshots[a.id])
                XCTAssertNil(engine.menuBarProfile)
                XCTAssertNil(engine.history[a.id])
                await engine.refreshAll()
                let calls = await probe.calls
                XCTAssertTrue(calls.isEmpty)
                XCTAssertNil(engine.snapshots[a.id]?.primaryWindow)
                guard case .authRequired(let advice) = engine.snapshots[a.id]?.state else {
                    return XCTFail("Explain the required Muse profile folder")
                }
                XCTAssertTrue(advice.contains("folder"))
                checkPaused(engine.snapshots, engine.history, "unrelated Muse source")
                engine.stop()
            }
        }
    }
}

extension ReadingRecoveryTests {
    func testEmailCaseChangeKeepsTaggedHistoryOnLegacyReconnectAndReload() async throws {
        for browser in [true, false] {
            var original = a
            let prefix = browser ? "websession-" : "account-"
            let key = prefix + a.id.uuidString
            original.authSource = browser ? .webSession(keychainAccount: key) : .manualToken(keychainAccount: key)
            let folder = try seed([original, b])
            let store = UsageHistoryStore(baseDirectory: folder)
            var samples = try store.readHistory()
            samples[a.id]?[0].recoveryOwner = .init(provider: a.provider, identifier: "work@example.test")
            XCTAssertTrue(store.saveHistory(samples))
            let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder), historyStore: store,
                                            probes: [:], deleteToken: { $0 == key })
            var updated = original
            let fresh = prefix + "codex-" + UUID().uuidString
            updated.authSource = browser ? .webSession(keychainAccount: fresh) : .manualToken(keychainAccount: fresh)
            updated.accountIdentifier = "work@EXAMPLE.test"
            let snapshot = UsageSnapshot(accountID: a.id, provider: a.provider, accountEmail: updated.accountIdentifier,
                                         windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 42)])
            XCTAssertTrue(engine.updateProfile(updated, verifiedSnapshot: snapshot))
            XCTAssertEqual(engine.history[a.id]?.map(\.primaryUsedPercent), [11, 42])
            engine.stop()
            XCTAssertEqual(try store.readHistory()[a.id]?.map(\.primaryUsedPercent), [11, 42])
            for _ in 0..<2 {
                let reopened = open(folder)
                XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [11, 42])
                checkPaused(reopened.snapshots, reopened.history, "email capitalization")
                reopened.stop()
            }
        }
    }

    func testOwnerMatchingPreservesEmailCaseVariantsButRequiresExactOpaqueIDAndSelector() async throws {
        for (observed, expected, selector, keep) in [
            ("work@example.test", "work@EXAMPLE.test", "Org", true),
            ("work@example.test", "other@example.test", "Org", false),
            ("work@example.test", "work@example.test", "ORG", false),
            ("Org", "org", "Org", false),
            ("Org", "Org", "Org", true)
        ] {
            var pinned = a
            pinned.provider = .antigravity
            pinned.accountIdentifier = expected
            pinned.authSource = .multiAccountFile(path: "/fixture/accounts", accountKey: "Org")
            let folder = try seed([pinned, b])
            let store = UsageHistoryStore(baseDirectory: folder)
            var cache = try store.readCachedSnapshots()
            cache[pinned.id]?.accountSelector = "Org"
            XCTAssertTrue(store.saveCachedSnapshots(cache))
            var samples = try store.readHistory()
            samples[pinned.id]?[0].recoveryOwner = .init(provider: .antigravity, identifier: observed, selector: selector,
                                                         sourceFingerprint: pinned.authSource.readingFingerprint)
            XCTAssertTrue(store.saveHistory(samples))
            let engine = open(folder)
            XCTAssertEqual(engine.history[a.id]?.map(\.primaryUsedPercent) ?? [], keep ? [11] : [])
            engine.stop()
        }
    }
}

extension ReadingRecoveryTests {
    private struct Balance: ProviderProbe {
        let kind = ProviderKind.codex
        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            UsageSnapshot(accountID: profile.id, provider: kind, accountEmail: "work@example.test",
                          credits: CreditsInfo(remainingUSD: 8))
        }
    }

    func testBalanceAndPercentageOwnershipSurviveDeniedSaveAndRepairAcrossShutdown() async throws {
        for creditsOnly in [false, true] {
            for failure in ["accounts.json", "pending_cleanup.json"] {
                for repairBeforeShutdown in [true, false] {
                    let folder = try mismatchedRestore()
                    var imported = a
                    imported.accountIdentifier = nil
                    imported.authSource = .customDirectory(path: "/fixture/work")
                    let store = ProfileStore(baseDirectory: folder)
                    try store.saveProfiles([imported, b])
                    let cache = folder.appendingPathComponent("snapshot_cache.json")
                    let conflicting = try Data(contentsOf: cache)
                    try Data("unreadable".utf8).write(to: cache)
                    let failedFile = folder.appendingPathComponent(failure)
                    let original = try? Data(contentsOf: failedFile)
                    let probe: any ProviderProbe = creditsOnly ? Balance() : Probe(observedEmail: a.accountIdentifier)
                    let engine = UsageMonitorEngine(profileStore: store, historyStore: UsageHistoryStore(baseDirectory: folder),
                                                    probes: [.codex: probe], deleteToken: { _ in false })
                    try Data("blocked".utf8).write(to: failedFile)
                    await engine.refreshAll()
                    XCTAssertTrue(engine.snapshots[a.id]?.hasCurrentUsage() == true)
                    XCTAssertEqual(try Data(contentsOf: failedFile), Data("blocked".utf8))
                    XCTAssertEqual(try store.readPendingOwners()[a.id]?.identifier, a.accountIdentifier)
                    if !repairBeforeShutdown { engine.stop() }
                    if let original { try original.write(to: failedFile) }
                    else { try FileManager.default.removeItem(at: failedFile) }
                    try conflicting.write(to: cache)
                    if repairBeforeShutdown { engine.stop() }
                    for _ in 0..<2 {
                        let reopened = open(folder, probe: Probe(observedEmail: a.accountIdentifier))
                        XCTAssertNil(reopened.persistenceError)
                        XCTAssertEqual(try store.readProfiles().first?.accountIdentifier, a.accountIdentifier)
                        XCTAssertTrue(try store.readPendingOwners().isEmpty)
                        XCTAssertNotEqual(reopened.snapshots[a.id]?.accountEmail, "personal@example.test")
                        XCTAssertNotEqual(reopened.menuBarSummary.label, "9%")
                        XCTAssertFalse(reopened.history[a.id]?.contains { $0.primaryUsedPercent == 11 } == true)
                        await reopened.refreshAll()
                        XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [42])
                        XCTAssertEqual(reopened.snapshots[a.id]?.accountEmail, a.accountIdentifier)
                        checkPaused(reopened.snapshots, reopened.history, "independent identity after retry")
                        reopened.stop()
                    }
                }
            }
        }
    }

    func testPreviewCleanupReconcilesBothStoresIndependentlyEvenWhenEveryAccountIsPaused() async throws {
        for order in [["snapshot_cache.json", "history_48h.json"], ["history_48h.json", "snapshot_cache.json"]] {
            let folder = try seed([a, b, c])
            var paused = a
            paused.isEnabled = false
            try ProfileStore(baseDirectory: folder).saveProfiles([paused, b], retiring: c)
            let urls = order.map { folder.appendingPathComponent($0) }
            let originals = try urls.map { try Data(contentsOf: $0) }
            for url in urls { try Data("bad".utf8).write(to: url) }
            let engine = open(folder)
            engine.settings.forceDemoMode = true
            let preview = engine.snapshots
            XCTAssertTrue(engine.hasPendingCleanup)
            for i in urls.indices {
                try originals[i].write(to: urls[i])
                engine.retryCleanup()
                XCTAssertFalse(engine.persistenceError?.contains(order[i]) == true)
                XCTAssertEqual(engine.snapshots, preview)
                XCTAssertNil(engine.history[b.id])
                XCTAssertEqual(engine.hasPendingCleanup, i == 0)
            }
            XCTAssertNil(engine.persistenceError)
            engine.settings.forceDemoMode = false
            await engine.refreshAll()
            checkPaused(engine.snapshots, engine.history, "after preview cleanup")
            XCTAssertNil(engine.snapshots[c.id])
            XCTAssertNil(engine.history[c.id])
            XCTAssertEqual(engine.snapshots.count, 2)
            engine.stop()
            XCTAssertNil(open(folder).persistenceError)
        }
    }

    func testRepairWhileSiblingIsHeldDoesNotReportUnsavedBatchAsFailed() async throws {
        let folder = try seed([a, b])
        var active = b
        active.isEnabled = true
        try ProfileStore(baseDirectory: folder).saveProfiles([a, active])
        let file = folder.appendingPathComponent("history_48h.json")
        let original = try Data(contentsOf: file)
        try Data("bad".utf8).write(to: file)
        let probe = Probe(held: true, heldID: b.id)
        let engine = open(folder, probe: probe)
        let work = Task { await engine.refreshAll() }
        let deadline = ContinuousClock.now + .seconds(2)
        while engine.snapshots[a.id]?.primaryWindow?.usedPercent != 42, ContinuousClock.now < deadline {
            await Task.yield()
        }
        XCTAssertTrue(engine.isRefreshing)
        XCTAssertEqual(engine.snapshots[a.id]?.primaryWindow?.usedPercent, 42)
        try original.write(to: file)
        engine.retryCleanup()
        XCTAssertNil(engine.persistenceError)
        XCTAssertEqual(try Data(contentsOf: file), original)
        await probe.release()
        await work.value
        XCTAssertNil(engine.persistenceError)
        XCTAssertEqual(try UsageHistoryStore(baseDirectory: folder).readHistory()[b.id]?.map(\.primaryUsedPercent), [73, 42])
    }
}

extension ReadingRecoveryTests {
    func testRecoveredOwnerDoesNotUndoAnIndependentRenameOrRetainFallbackAfterRemoval() async throws {
        let folder = try mismatchedRestore()
        var imported = a
        imported.accountIdentifier = nil
        let store = ProfileStore(baseDirectory: folder)
        try store.saveProfiles([imported, b])
        try Data("broken".utf8).write(to: folder.appendingPathComponent("snapshot_cache.json"))
        let engine = open(folder, probe: Probe(observedEmail: a.accountIdentifier))
        imported.label = "New name"
        try store.saveProfiles([imported, b])
        await engine.refreshAll()
        XCTAssertEqual(try store.readProfiles().first?.label, imported.label)
        XCTAssertEqual(try store.readProfiles().first?.accountIdentifier, a.accountIdentifier)
        XCTAssertTrue(try store.readPendingOwners().isEmpty)
        engine.stop()

        try store.saveProfiles([imported, b])
        let retry = open(folder, probe: Probe(observedEmail: a.accountIdentifier))
        let journal = folder.appendingPathComponent("pending_cleanup.json")
        try Data("unreadable".utf8).write(to: journal)
        await retry.refreshAll()
        XCTAssertEqual(try store.readPendingOwners().count, 1)
        try FileManager.default.removeItem(at: journal)
        XCTAssertTrue(retry.deleteProfile(id: a.id))
        XCTAssertTrue(try store.readPendingOwners().isEmpty)
        XCTAssertNil(try store.readProfiles().first { $0.id == a.id })
    }

    func testCorruptIdentityFallbackDoesNotOverwriteOrExposeRestoredReadings() async throws {
        let folder = try mismatchedRestore()
        let path = folder.appendingPathComponent("pending_owners.json")
        let corrupt = Data("{".utf8)
        try corrupt.write(to: path)
        let store = UsageHistoryStore(baseDirectory: folder)
        let previous = try store.readCachedSnapshots()
        let engine = open(folder, probe: Probe(observedEmail: a.accountIdentifier))
        XCTAssertTrue(engine.snapshots.isEmpty)
        XCTAssertTrue(engine.history.isEmpty)
        XCTAssertTrue(engine.persistenceError?.contains("pending_owners.json") == true)
        await engine.refreshAll()
        engine.stop()
        XCTAssertEqual(try Data(contentsOf: path), corrupt)
        XCTAssertEqual(try store.readCachedSnapshots(), previous)
        XCTAssertTrue(engine.persistenceError?.contains("pending_owners.json") == true)
    }
}

extension ReadingRecoveryTests {
    // The UUID belongs to a row, not necessarily to the original folder.
    func testPendingOwnerNeverFollowsAReplacementFolderOrItsFailedPoll() async throws {
        for credits in [true, false] {
            for changeWhileOpen in [true, false] {
                for named in [true, false] {
                    let folder = try mismatchedRestore()
                    let store = ProfileStore(baseDirectory: folder)
                    var row = a
                    row.accountIdentifier = nil
                    row.authSource = .customDirectory(path: "/fixture/work")
                    try store.saveProfiles([row, b])
                    let cache = folder.appendingPathComponent("snapshot_cache.json")
                    let personal = try Data(contentsOf: cache)
                    try Data("bad".utf8).write(to: cache)
                    let probe: any ProviderProbe = credits ? Balance() : Probe(observedEmail: a.accountIdentifier)
                    let engine = UsageMonitorEngine(profileStore: store, historyStore: UsageHistoryStore(baseDirectory: folder),
                                                    probes: [.codex: probe], deleteToken: { _ in false })
                    row.authSource = .customDirectory(path: "/fixture/personal")
                    row.accountIdentifier = named ? "personal@example.test" : nil
                    let journal = folder.appendingPathComponent("pending_cleanup.json")
                    if changeWhileOpen { try store.saveProfiles([row, b]) }
                    else { try Data("bad".utf8).write(to: journal) }
                    await engine.refreshAll()
                    engine.stop()
                    if !changeWhileOpen {
                        try FileManager.default.removeItem(at: journal)
                        try store.saveProfiles([row, b])
                    }
                    let owner = folder.appendingPathComponent("pending_owners.json")
                    let bytes = try Data(contentsOf: owner)
                    XCTAssertFalse(String(decoding: bytes, as: UTF8.self).contains("fixture"))
                    let permissions = try FileManager.default.attributesOfItem(atPath: owner.path)[.posixPermissions] as? NSNumber
                    XCTAssertEqual(permissions?.intValue, 0o600)
                    try personal.write(to: cache)
                    let offline = open(folder, probe: Probe(offline: true))
                    XCTAssertNil(offline.history[a.id])
                    XCTAssertNil(offline.snapshots[a.id])
                    await offline.refreshAll()
                    offline.stop()
                    XCTAssertEqual(try store.readProfiles().first?.accountIdentifier, row.accountIdentifier)
                    XCTAssertNotNil(try store.readPendingOwners()[a.id])
                    let fresh = open(folder, probe: Probe(observedEmail: "personal@example.test"))
                    XCTAssertNil(fresh.history[a.id])
                    await fresh.refreshAll()
                    fresh.stop()
                    XCTAssertTrue(try store.readPendingOwners().isEmpty)
                    for _ in 0..<2 {
                        let reopened = open(folder, probe: Probe(observedEmail: "personal@example.test"))
                        XCTAssertEqual(reopened.snapshots[a.id]?.accountEmail, "personal@example.test")
                        XCTAssertEqual(reopened.snapshots[a.id]?.state, .ok)
                        XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [42])
                        checkPaused(reopened.snapshots, reopened.history, "after changing the source")
                        await reopened.refreshAll()
                        XCTAssertEqual(reopened.snapshots[a.id]?.state, .ok)
                        reopened.stop()
                    }
                }
            }
        }
    }

    func testPendingOwnerSurvivesIntermediateLaunchWithoutAccounts() async throws {
        for credits in [true, false] {
            let folder = try mismatchedRestore()
            let store = ProfileStore(baseDirectory: folder)
            var row = a
            row.accountIdentifier = nil
            row.authSource = .customDirectory(path: "/fixture/work")
            try store.saveProfiles([row, b])
            let cache = folder.appendingPathComponent("snapshot_cache.json")
            let personal = try Data(contentsOf: cache)
            try Data("bad".utf8).write(to: cache)
            let probe: any ProviderProbe = credits ? Balance() : Probe(observedEmail: a.accountIdentifier)
            let engine = UsageMonitorEngine(profileStore: store, historyStore: UsageHistoryStore(baseDirectory: folder),
                                            probes: [.codex: probe], deleteToken: { _ in false })
            let accounts = folder.appendingPathComponent("accounts.json")
            let original = try Data(contentsOf: accounts)
            try FileManager.default.removeItem(at: accounts)
            await engine.refreshAll()
            engine.stop()
            for _ in 0..<2 {
                let missing = open(folder)
                XCTAssertTrue(missing.profiles.isEmpty)
                missing.stop()
                XCTAssertEqual(try store.readPendingOwners()[a.id]?.identifier, a.accountIdentifier)
            }
            try original.write(to: accounts)
            try personal.write(to: cache)
            for _ in 0..<2 {
                let restored = open(folder, probe: Probe(observedEmail: a.accountIdentifier))
                XCTAssertEqual(restored.profiles.first?.accountIdentifier, a.accountIdentifier)
                XCTAssertNotEqual(restored.snapshots[a.id]?.accountEmail, "personal@example.test")
                await restored.refreshAll()
                XCTAssertEqual(restored.snapshots[a.id]?.state, .ok)
                XCTAssertEqual(restored.history[a.id]?.map(\.primaryUsedPercent), [42])
                checkPaused(restored.snapshots, restored.history, "after restoring missing accounts")
                restored.stop()
            }
        }
    }
}

extension ReadingRecoveryTests {
    func testCommittedReadingCannotFollowRestoredProfileToDifferentSource() async throws {
        for provider in [ProviderKind.codex, .antigravity, .claude] {
            for named in [false, true] {
                var work = a
                work.provider = provider
                work.accountIdentifier = named ? a.accountIdentifier : nil
                work.authSource = provider == .antigravity
                    ? .multiAccountFile(path: "/fixture/work", accountKey: "Org") : .customDirectory(path: "/fixture/work")
                let folder = try seed([work, b])
                let store = ProfileStore(baseDirectory: folder)
                func load(_ probe: Probe) -> UsageMonitorEngine {
                    UsageMonitorEngine(profileStore: store, historyStore: UsageHistoryStore(baseDirectory: folder),
                                       probes: [provider: probe], deleteToken: { _ in false })
                }
                let engine = load(Probe(observedEmail: a.accountIdentifier))
                await engine.refreshAll()
                engine.stop()
                XCTAssertEqual(load(Probe()).snapshots[a.id]?.primaryWindow?.usedPercent, 42)
                work.authSource = provider == .antigravity
                    ? .multiAccountFile(path: "/fixture/personal", accountKey: "Org") : .customDirectory(path: "/fixture/personal")
                try store.saveProfiles([work, b])
                let offline = load(Probe(offline: true))
                XCTAssertNil(offline.snapshots[a.id])
                XCTAssertNil(offline.history[a.id])
                await offline.refreshAll()
                XCTAssertNil(offline.snapshots[a.id]?.primaryWindow)
                offline.stop()
                let personal = load(Probe(observedEmail: named ? a.accountIdentifier : "personal@example.test"))
                XCTAssertNil(personal.history[a.id])
                await personal.refreshAll()
                personal.stop()
                for _ in 0..<2 {
                    let reopened = load(Probe())
                    XCTAssertEqual(reopened.snapshots[a.id]?.state, .ok)
                    XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [42])
                    checkPaused(reopened.snapshots, reopened.history, "committed source")
                    reopened.stop()
                }
            }
        }
    }

    func testMissingSnapshotNeverVouchesForUntaggedSeriesAfterOfflinePoll() async throws {
        for partial in [true, false] {
            let folder = try seed([a, b])
            let store = UsageHistoryStore(baseDirectory: folder)
            var cache = try store.readCachedSnapshots()
            cache[a.id] = nil
            var legacy = try store.readHistory()
            legacy[a.id]?[0].seriesSource = nil
            legacy[a.id]?[0].seriesIdentity = nil
            XCTAssertTrue(store.saveHistory(legacy))
            if partial { XCTAssertTrue(store.saveCachedSnapshots(cache)) }
            else { try FileManager.default.removeItem(at: folder.appendingPathComponent("snapshot_cache.json")) }
            let stale = open(folder, probe: Probe(offline: true))
            XCTAssertNil(stale.history[a.id])
            await stale.refreshAll()
            stale.stop()
            let current = open(folder)
            XCTAssertNil(current.history[a.id])
            await current.refreshAll()
            current.stop()
            for _ in 0..<2 {
                let restored = open(folder)
                XCTAssertEqual(restored.history[a.id]?.map(\.primaryUsedPercent), [42])
                if partial { checkPaused(restored.snapshots, restored.history, "partial cache") }
                restored.stop()
            }
        }
    }

    func testLegacyPendingIdentityWithoutSourceCannotAuthorizeSharedEmail() async throws {
        let folder = try seed([a, b])
        let store = ProfileStore(baseDirectory: folder)
        var personal = a
        personal.authSource = .customDirectory(path: "/fixture/personal")
        try store.saveProfiles([personal, b])
        try store.savePendingOwners([a.id: .init(provider: a.provider, identifier: "work@example.test")])
        let restored = open(folder)
        XCTAssertNil(restored.snapshots[a.id])
        XCTAssertNil(restored.history[a.id])
        await restored.refreshAll()
        restored.stop()
        XCTAssertTrue(try store.readPendingOwners().isEmpty)
        XCTAssertEqual(open(folder).history[a.id]?.map(\.primaryUsedPercent), [42])
    }
}

extension ReadingRecoveryTests {
    func testLegacyCockpitKeyCannotAuthorizeEmailFromAnotherFile() async throws {
        for cacheExists in [true, false] {
            var row = a
            row.provider = .antigravity
            row.accountIdentifier = "Org"
            row.authSource = .multiAccountFile(path: "/fixture/personal", accountKey: "Org")
            let folder = try seed([row, b])
            let store = UsageHistoryStore(baseDirectory: folder)
            var snapshots = try store.readCachedSnapshots()
            snapshots[a.id]?.sourceFingerprint = nil
            snapshots[a.id]?.accountEmail = "work@example.test"
            snapshots[a.id]?.accountSelector = "Org"
            if !cacheExists { snapshots[a.id] = nil }
            XCTAssertTrue(store.saveCachedSnapshots(snapshots))
            var points = try store.readHistory()
            points[a.id]?[0].recoveryOwner = .init(provider: row.provider, identifier: "Org", selector: "Org")
            XCTAssertTrue(store.saveHistory(points))
            func load(offline: Bool) -> UsageMonitorEngine {
                UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder), historyStore: store,
                                   probes: [.antigravity: Probe(offline: offline, observedEmail: "personal@example.test")],
                                   deleteToken: { _ in false })
            }
            let first = load(offline: true)
            XCTAssertNil(first.snapshots[a.id])
            XCTAssertNil(first.history[a.id])
            await first.refreshAll()
            XCTAssertNil(first.snapshots[a.id]?.accountEmail)
            XCTAssertNil(first.snapshots[a.id]?.primaryWindow)
            first.stop()
            let current = load(offline: false)
            await current.refreshAll()
            current.stop()
            for _ in 0..<2 {
                let reopened = load(offline: false)
                XCTAssertEqual(reopened.snapshots[a.id]?.accountEmail, "personal@example.test")
                XCTAssertEqual(reopened.history[a.id]?.map(\.primaryUsedPercent), [42])
                checkPaused(reopened.snapshots, reopened.history, "legacy file selector")
                reopened.stop()
            }
        }
    }
}

extension ReadingRecoveryTests {
    func testMatchingSeriesSurvivesAbsentOrEmptyCacheAndOfflineRestart() async throws {
        for empty in [true, false] {
            for provider in [ProviderKind.codex, .antigravity, .claude] {
                var work = a
                work.provider = provider
                work.authSource = provider == .antigravity
                    ? .multiAccountFile(path: "/fixture/work", accountKey: "Org") : .customDirectory(path: "/fixture/work")
                let folder = try seed([work])
                let store = UsageHistoryStore(baseDirectory: folder)
                func load(offline: Bool) -> UsageMonitorEngine {
                    UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder), historyStore: store,
                                       probes: [provider: Probe(offline: offline)], deleteToken: { _ in false })
                }
                let first = load(offline: false)
                await first.refreshAll()
                first.stop()
                var series = try store.readHistory()
                let source = try XCTUnwrap(series[work.id]?.last?.seriesSource)
                var older = UsageSample(timestamp: .now.addingTimeInterval(-3600), primaryUsedPercent: 55, paceZone: .healthy)
                older.seriesSource = source
                older.seriesIdentity = series[work.id]?.last?.seriesIdentity
                series[work.id] = [older]
                XCTAssertTrue(store.saveHistory(series))
                if empty { XCTAssertTrue(store.saveCachedSnapshots([:])) }
                else { try FileManager.default.removeItem(at: folder.appendingPathComponent("snapshot_cache.json")) }
                for offline in [true, false] {
                    let engine = load(offline: offline)
                    await engine.refreshAll()
                    engine.stop()
                    XCTAssertEqual(try store.readHistory()[work.id]?.map(\.primaryUsedPercent), offline ? [55] : [55, 42])
                }
                for _ in 0..<2 {
                    let engine = load(offline: false)
                    XCTAssertEqual(engine.history[work.id]?.map(\.primaryUsedPercent), [55, 42])
                    engine.stop()
                }
            }
        }
    }

    func testPreFingerprintFolderCacheCannotSupplyAnotherAccountsQuotaOrTrend() async throws {
        for provider in [ProviderKind.codex, .antigravity, .claude, .muse] {
            for legacy in [true, false] {
                for named in [true, false] {
                    var personal = a
                    personal.provider = provider
                    personal.accountIdentifier = named ? a.accountIdentifier : nil
                    personal.authSource = provider == .antigravity
                        ? .multiAccountFile(path: "/fixture/personal", accountKey: "Org")
                        : .customDirectory(path: "/fixture/personal")
                    let folder = try seed([personal])
                    let store = UsageHistoryStore(baseDirectory: folder)
                    var work = try XCTUnwrap(store.readCachedSnapshots()[a.id])
                    work.sourceFingerprint = nil
                    var trend = try store.readHistory()
                    trend[a.id]?[0].seriesSource = nil
                    trend[a.id]?[0].seriesIdentity = nil
                    XCTAssertTrue(store.saveHistory(trend))
                    if provider == .antigravity { work.accountSelector = "Org" }
                    if legacy {
                        let encoder = JSONEncoder()
                        encoder.dateEncodingStrategy = .iso8601
                        try encoder.encode([work]).write(to: folder.appendingPathComponent("snapshot_cache.json"))
                    } else { XCTAssertTrue(store.saveCachedSnapshots([a.id: work])) }
                    for step in 0...3 {
                        let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                                                        historyStore: store, probes: [provider: Probe(offline: step == 0)],
                                                        deleteToken: { _ in false })
                        if step < 2 {
                            XCTAssertNil(engine.snapshots[a.id]?.primaryWindow)
                            XCTAssertNil(engine.menuBarProfile)
                            XCTAssertNil(engine.history[a.id])
                            await engine.refreshAll()
                        } else {
                            XCTAssertEqual(engine.snapshots[a.id]?.primaryWindow?.usedPercent, 42)
                            XCTAssertEqual(engine.history[a.id]?.map(\.primaryUsedPercent), [42])
                        }
                        engine.stop()
                        XCTAssertEqual(try store.readHistory()[a.id]?.map(\.primaryUsedPercent), [step == 0 ? 11 : 42])
                    }
                }
            }
        }
    }
}

extension ReadingRecoveryTests {
    func testHistoryOnlyRestoreCannotBorrowCurrentCacheIdentity() async throws {
        for pinned in [true, false] {
            for oldOwner in [true, false] {
                var personal = a
                personal.authSource = .customDirectory(path: "/fixture/personal")
                personal.isPinnedToMenuBar = pinned
                let folder = try seed([personal, b])
                let store = UsageHistoryStore(baseDirectory: folder)
                let engine = open(folder)
                await engine.refreshAll()
                engine.stop()
                var work = UsageSample(timestamp: .now.addingTimeInterval(-3600),
                                       primaryUsedPercent: 11, paceZone: .healthy)
                if oldOwner {
                    work.recoveryOwner = .init(provider: .codex, identifier: "work@example.test")
                }
                var trend = try store.readHistory()
                trend[a.id] = [work]
                XCTAssertTrue(store.saveHistory(trend))
                let restored = open(folder)
                XCTAssertEqual(restored.menuBarSummary.label, "58%")
                XCTAssertNil(restored.history[a.id])
                await restored.refreshAll()
                restored.stop()
                for _ in 0..<2 {
                    let next = open(folder)
                    XCTAssertEqual(next.history[a.id]?.map(\.primaryUsedPercent), [42])
                    XCTAssertEqual(try store.readHistory()[a.id]?.map(\.primaryUsedPercent), [42])
                    checkPaused(next.snapshots, next.history, "history-only restore")
                    next.stop()
                }
            }
        }
    }
}

extension ReadingRecoveryTests {
    func testMissingCacheCannotMixSwitchedProfileOrObservedOwnerAtSamePath() async throws {
        for change in ["email", "provider", "observed", "same"] {
            var work = a
            work.authSource = .customDirectory(path: "/fixture/work")
            if change == "observed" { work.accountIdentifier = nil }
            let folder = try seed([work, b])
            let store = UsageHistoryStore(baseDirectory: folder)
            let engine = open(folder, probe: Probe(observedEmail: a.accountIdentifier))
            await engine.refreshAll()
            engine.stop()
            var series = try store.readHistory()
            var old = try XCTUnwrap(series[a.id]?.last)
            old.timestamp = .now.addingTimeInterval(-3600)
            old.primaryUsedPercent = 55
            series[a.id] = [old]
            XCTAssertTrue(store.saveHistory(series))
            try FileManager.default.removeItem(at: folder.appendingPathComponent("snapshot_cache.json"))
            if change == "email" || change == "provider" {
                if change == "email" { work.accountIdentifier = "personal@example.test" }
                else { work.provider = .muse }
                try ProfileStore(baseDirectory: folder).saveProfiles([work, b])
            }
            let offline = open(folder, probe: Probe(offline: true))
            await offline.refreshAll()
            offline.stop()
            let reported = change == "observed" ? "personal@example.test" : work.accountIdentifier
            let current = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: folder),
                                             historyStore: store, probes: [work.provider: Probe(observedEmail: reported)])
            if change == "email" || change == "provider" { XCTAssertNil(current.history[a.id]) }
            await current.refreshAll()
            current.stop()
            let expected: [Double] = change == "same" ? [55, 42] : (change == "observed" ? [55] : [42])
            for _ in 0..<2 {
                let next = open(folder)
                XCTAssertEqual(next.history[a.id]?.map(\.primaryUsedPercent), expected, change)
                XCTAssertEqual(try store.readHistory()[a.id]?.map(\.primaryUsedPercent), expected, change)
                if change == "observed" { XCTAssertNil(next.snapshots[a.id]?.primaryWindow) }
                next.stop()
            }
        }
    }

    func testAbsentOrEmptyRepairAfterSuccessRetainsIndependentlyVerifiedPrefix() async throws {
        for empty in [true, false] {
            for stopBeforeRepair in [true, false] {
                let folder = try seed([a, b])
                let store = UsageHistoryStore(baseDirectory: folder)
                let first = open(folder)
                await first.refreshAll()
                first.stop()
                var samples = try store.readHistory()
                var earlier = try XCTUnwrap(samples[a.id]?.last)
                earlier.timestamp = .now.addingTimeInterval(-3600)
                earlier.primaryUsedPercent = 55
                samples[a.id] = [earlier]
                XCTAssertTrue(store.saveHistory(samples))
                let url = folder.appendingPathComponent("snapshot_cache.json")
                try Data("damaged".utf8).write(to: url)
                let during = open(folder)
                await during.refreshAll()
                if stopBeforeRepair { during.stop() }
                XCTAssertEqual(try store.readHistory()[a.id]?.map(\.primaryUsedPercent), [55, 42])
                if empty { XCTAssertTrue(store.saveCachedSnapshots([:])) }
                else { try FileManager.default.removeItem(at: url) }
                if !stopBeforeRepair { during.stop() }
                for _ in 0..<2 {
                    let next = open(folder)
                    XCTAssertEqual(next.history[a.id]?.map(\.primaryUsedPercent), [55, 42])
                    await next.refreshAll()
                    next.stop()
                    XCTAssertEqual(try store.readHistory()[a.id]?.map(\.primaryUsedPercent), [55, 42])
                    XCTAssertEqual(try store.readHistory()[b.id]?.map(\.primaryUsedPercent), [73])
                }
            }
        }
    }
}

extension ReadingRecoveryTests {
    func testFirstOwnerAfterUpgradeSurvivesMissingCacheAndReusedCockpitKey() async throws {
        for kind in [ProviderKind.codex, .muse, .antigravity] {
            for legacy in [true, false] {
                for missing in [true, false] {
                    var work = a
                    work.provider = kind
                    work.accountIdentifier = kind == .antigravity ? "Org" : nil
                    work.authSource = kind == .antigravity
                        ? .multiAccountFile(path: "/fixture/credentials", accountKey: "Org")
                        : .customDirectory(path: "/fixture/work")
                    let folder = try seed([work])
                    let profiles = ProfileStore(baseDirectory: folder)
                    let store = UsageHistoryStore(baseDirectory: folder)
                    let cache = folder.appendingPathComponent("snapshot_cache.json")
                    if legacy {
                        var item = try XCTUnwrap(store.readCachedSnapshots()[a.id])
                        item.sourceFingerprint = nil
                        let encoder = JSONEncoder()
                        encoder.dateEncodingStrategy = .iso8601
                        try encoder.encode([item]).write(to: cache)
                        let old = UsageSample(timestamp: .now.addingTimeInterval(-7200), primaryUsedPercent: 11, paceZone: .healthy)
                        XCTAssertTrue(store.saveHistory([a.id: [old]]))
                    } else {
                        XCTAssertTrue(store.saveCachedSnapshots([:]))
                        XCTAssertTrue(store.saveHistory([:]))
                    }
                    func load(_ email: String, offline: Bool = false) -> UsageMonitorEngine {
                        UsageMonitorEngine(profileStore: profiles, historyStore: store,
                                           probes: [kind: Probe(offline: offline, observedEmail: email)])
                    }
                    let first = load("work@example.test")
                    await first.refreshAll()
                    first.stop()
                    XCTAssertEqual(try profiles.readProfiles().first?.accountIdentifier, "work@example.test")
                    var samples = try store.readHistory()
                    XCTAssertEqual(samples[a.id]?.map(\.primaryUsedPercent), [42])
                    samples[a.id]?[0].timestamp = .now.addingTimeInterval(-3600)
                    samples[a.id]?[0].primaryUsedPercent = 73
                    XCTAssertTrue(store.saveHistory(samples))
                    if missing { try FileManager.default.removeItem(at: cache) }
                    let offline = load("personal@example.test", offline: true)
                    await offline.refreshAll()
                    offline.stop()
                    let changed = load("personal@example.test")
                    await changed.refreshAll()
                    changed.stop()
                    for _ in 0..<2 {
                        let next = load("work@example.test")
                        XCTAssertNil(next.menuBarSummary.label)
                        XCTAssertEqual(next.history[a.id]?.map(\.primaryUsedPercent), [73])
                        next.stop()
                    }
                    let original = load("Work@EXAMPLE.test")
                    await original.refreshAll()
                    original.stop()
                    XCTAssertEqual(try store.readHistory()[a.id]?.map(\.primaryUsedPercent), [73, 42])
                }
            }
        }
    }
}

extension ReadingRecoveryTests {
    // An unbound account with no prior readings has nothing to clear.
    // The first visible change should contain its verified observation.
    func testFirstEmailPublishesTheNewReadingWithoutClearingAbsentHistory() async throws {
        var profile = a
        profile.accountIdentifier = nil
        let root = try seed([profile])
        let disk = UsageHistoryStore(baseDirectory: root)
        XCTAssertTrue(disk.saveHistory([:]))
        XCTAssertTrue(disk.saveCachedSnapshots([:]))
        let engine = open(root, probe: Probe(observedEmail: "work@example.test"))
        var changes = [[Double]]()
        let observations = engine.$history.dropFirst().sink { map in
            changes.append(map[profile.id]?.map(\.primaryUsedPercent) ?? [])
        }
        await engine.refreshAll()
        engine.stop()
        observations.cancel()
        XCTAssertEqual(changes, [[42]])
        XCTAssertEqual(try ProfileStore(baseDirectory: root).readProfiles().first?.accountIdentifier, "work@example.test")
        XCTAssertEqual(open(root).history[profile.id]?.last?.primaryUsedPercent, 42)
    }
}
